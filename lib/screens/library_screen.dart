import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/book.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _dbHelper = DatabaseHelper.instance;
  List<Book> _books = [];
  int _totalBooks = 0;
  int _readBooks = 0;

  String _authorSearch = '';
  String _statusFilter = 'all';
  bool _newestFirst = true;

  final List<String> _genres = [
    'Художня література',
    'Фантастика',
    'Програмування',
    'Історія',
    'Психологія',
  ];

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  Future<void> _refreshData() async {
    final books = await _dbHelper.getBooks(
      authorQuery: _authorSearch,
      statusFilter: _statusFilter,
      newestFirst: _newestFirst,
    );
    final stats = await _dbHelper.getStatistics();

    setState(() {
      _books = books;
      _totalBooks = stats['total'] ?? 0;
      _readBooks = stats['read'] ?? 0;
    });
  }

  void _showAddBookDialog() {
    final titleCtrl = TextEditingController();
    final authorCtrl = TextEditingController();
    final pagesCtrl = TextEditingController();
    String selectedGenre = _genres.first;
    bool isRead = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Додати книгу'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Назва книги'),
                ),
                TextField(
                  controller: authorCtrl,
                  decoration: const InputDecoration(labelText: 'Автор'),
                ),
                TextField(
                  controller: pagesCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Кількість сторінок'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedGenre,
                  decoration: const InputDecoration(labelText: 'Жанр'),
                  items: _genres
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedGenre = val);
                    }
                  },
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Вже прочитано'),
                  value: isRead,
                  onChanged: (val) {
                    setDialogState(() => isRead = val ?? false);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Скасувати'),
            ),
            ElevatedButton(
              onPressed: () async {
                final title = titleCtrl.text.trim();
                final author = authorCtrl.text.trim();
                final pages = int.tryParse(pagesCtrl.text.trim()) ?? 0;

                if (title.isEmpty || author.isEmpty || pages <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Заповніть усі поля коректно')),
                  );
                  return;
                }

                final book = Book(
                  title: title,
                  author: author,
                  pages: pages,
                  genre: selectedGenre,
                  isRead: isRead,
                  addedDate: DateTime.now(),
                );

                await _dbHelper.insertBook(book);
                if (!context.mounted) return;
                Navigator.pop(context);
                _refreshData();
              },
              child: const Text('Зберегти'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d.$m.${dt.year} $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Книжкова бібліотека'),
        actions: [
          IconButton(
            icon: Icon(_newestFirst ? Icons.arrow_downward : Icons.arrow_upward),
            tooltip: _newestFirst ? 'Спочатку нові' : 'Спочатку старі',
            onPressed: () {
              setState(() => _newestFirst = !_newestFirst);
              _refreshData();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            color: Colors.indigo.shade50,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text('$_totalBooks', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      const Text('Усього книг'),
                    ],
                  ),
                  Column(
                    children: [
                      Text('$_readBooks', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green)),
                      const Text('Прочитано'),
                    ],
                  ),
                  Column(
                    children: [
                      Text('${_totalBooks - _readBooks}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.orange)),
                      const Text('Не прочитано'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Пошук за автором...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (val) {
                _authorSearch = val;
                _refreshData();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'all', label: Text('Усі')),
                ButtonSegment(value: 'read', label: Text('Прочитані')),
                ButtonSegment(value: 'unread', label: Text('Непрочитані')),
              ],
              selected: {_statusFilter},
              onSelectionChanged: (selection) {
                setState(() => _statusFilter = selection.first);
                _refreshData();
              },
            ),
          ),
          const Divider(height: 8),
          Expanded(
            child: _books.isEmpty
                ? const Center(child: Text('Книг не знайдено. Натисніть + щоб додати.'))
                : ListView.builder(
                    itemCount: _books.length,
                    itemBuilder: (context, index) {
                      final book = _books[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        child: ListTile(
                          leading: IconButton(
                            icon: Icon(
                              book.isRead ? Icons.check_circle : Icons.radio_button_unchecked,
                              color: book.isRead ? Colors.green : Colors.grey,
                              size: 28,
                            ),
                            tooltip: 'Змінити статус прочитання',
                            onPressed: () async {
                              if (book.id != null) {
                                await _dbHelper.updateReadStatus(book.id!, !book.isRead);
                                _refreshData();
                              }
                            },
                          ),
                          title: Text(
                            book.title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              decoration: book.isRead ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          subtitle: Text(
                            'Автор: ${book.author} • ${book.genre}\n'
                            'Стор.: ${book.pages} • Додано: ${_formatDate(book.addedDate)}',
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            tooltip: 'Видалити книгу',
                            onPressed: () async {
                              if (book.id != null) {
                                await _dbHelper.deleteBook(book.id!);
                                _refreshData();
                              }
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddBookDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
