import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/book.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await initDB('library.db');
    return _database!;
  }

  Future<Database> initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: createDB,
    );
  }

  Future<void> createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE books (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        author TEXT NOT NULL,
        pages INTEGER NOT NULL,
        genre TEXT NOT NULL,
        isRead INTEGER NOT NULL,
        addedDate TEXT NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_author ON books (author)');
  }

  Future<int> insertBook(Book book) async {
    final db = await database;
    try {
      final data = book.toMap();
      data.remove('id');
      return await db.insert('books', data);
    } catch (e) {
      print('Помилка додавання книги: $e');
      rethrow;
    }
  }

  Future<List<Book>> getBooks({
    String authorQuery = '',
    String statusFilter = 'all',
    bool newestFirst = true,
  }) async {
    final db = await database;
    try {
      final List<String> whereClauses = [];
      final List<dynamic> whereArgs = [];

      if (authorQuery.trim().isNotEmpty) {
        whereClauses.add('author LIKE ?');
        whereArgs.add('%${authorQuery.trim()}%');
      }

      if (statusFilter == 'read') {
        whereClauses.add('isRead = ?');
        whereArgs.add(1);
      } else if (statusFilter == 'unread') {
        whereClauses.add('isRead = ?');
        whereArgs.add(0);
      }

      final maps = await db.query(
        'books',
        where: whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null,
        whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
        orderBy: newestFirst ? 'addedDate DESC' : 'addedDate ASC',
      );

      return List.generate(maps.length, (i) => Book.fromMap(maps[i]));
    } catch (e) {
      print('Помилка читання книг: $e');
      return [];
    }
  }

  Future<int> updateReadStatus(int id, bool isRead) async {
    final db = await database;
    try {
      return await db.update(
        'books',
        {'isRead': isRead ? 1 : 0},
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      print('Помилка оновлення статусу: $e');
      return 0;
    }
  }

  Future<int> deleteBook(int id) async {
    final db = await database;
    try {
      return await db.delete(
        'books',
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      print('Помилка видалення книги: $e');
      return 0;
    }
  }

  Future<Map<String, int>> getStatistics() async {
    final db = await database;
    try {
      final total = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM books'),
          ) ??
          0;
      final read = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM books WHERE isRead = 1'),
          ) ??
          0;
      return {'total': total, 'read': read};
    } catch (e) {
      print('Помилка статистики: $e');
      return {'total': 0, 'read': 0};
    }
  }
}
