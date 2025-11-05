import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Book Copies Updater',
      home: BookUpdaterScreen(),
    );
  }
}

class BookUpdaterScreen extends StatefulWidget {
  const BookUpdaterScreen({super.key});
  @override
  State<BookUpdaterScreen> createState() => _BookUpdaterScreenState();
}

class _BookUpdaterScreenState extends State<BookUpdaterScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _copiesController = TextEditingController();

  String? _docId;
  String? _foundTitle;
  String? _foundAuthor;
  int? _foundCopies;
  String _status = '';

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> _searchByTitle() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() {
        _status = 'Please enter a title to search.';
        _clearFound();
      });
      return;
    }

    setState(() {
      _status = 'Searching...';
      _clearFound();
    });

    try {
      final query = await _db
          .collection('books')
          .where('title', isEqualTo: title)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        setState(() {
          _status = 'No book found with that title.';
        });
        return;
      }

      final doc = query.docs.first;
      final data = doc.data();
      setState(() {
        _docId = doc.id;
        _foundTitle = (data['title'] ?? '').toString();
        _foundAuthor = (data['author'] ?? '').toString();
        _foundCopies = (data['copies'] is num) ? (data['copies'] as num).toInt() : int.tryParse('${data['copies']}') ?? 0;
        _copiesController.text = _foundCopies.toString();
        _status = 'Book found.';
      });
    } catch (e) {
      setState(() {
        _status = 'Search failed: $e';
      });
    }
  }

  Future<void> _updateCopies() async {
    if (_docId == null) {
      setState(() {
        _status = 'No book selected to update. Search first.';
      });
      return;
    }

    final newCopiesText = _copiesController.text.trim();
    final newCopies = int.tryParse(newCopiesText);
    if (newCopies == null) {
      setState(() {
        _status = 'Please enter a valid integer for copies.';
      });
      return;
    }

    setState(() {
      _status = 'Updating...';
    });

    try {
      final docRef = _db.collection('books').doc(_docId);
      await docRef.update({'copies': newCopies});

      // fetch updated doc to display immediately
      final updatedDoc = await docRef.get();
      final data = updatedDoc.data() ?? {};
      setState(() {
        _foundCopies = (data['copies'] is num) ? (data['copies'] as num).toInt() : int.tryParse('${data['copies']}') ?? newCopies;
        _copiesController.text = _foundCopies.toString();
        _status = 'Updated successfully.';
      });
    } catch (e) {
      setState(() {
        _status = 'Update failed: $e';
      });
    }
  }

  void _clearFound() {
    _docId = null;
    _foundTitle = null;
    _foundAuthor = null;
    _foundCopies = null;
    _copiesController.text = '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _copiesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool hasFound = _docId != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Update Book Copies')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                labelText: 'Book Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _copiesController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Copies (update)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _searchByTitle,
                  child: const Text('Search'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: hasFound ? _updateCopies : null,
                  child: const Text('Update'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (_status.isNotEmpty) Text(_status),
            const SizedBox(height: 12),
            if (hasFound)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Title: ${_foundTitle ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text('Author: ${_foundAuthor ?? ''}'),
                      const SizedBox(height: 6),
                      Text('Copies Available: ${_foundCopies ?? ''}'),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
