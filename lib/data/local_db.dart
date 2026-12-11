import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Local SQLite database on the phone (sqflite).
///
/// * `notifications`: history of the alerts received (in-app and FCM push),
///   kept between launches.
/// * `cache`: last data downloaded from Supabase (places, lines, the user's
///   tickets), so the app opens instantly and still works without internet.
class LocalDb {
  LocalDb._(this._db);

  final Database _db;

  static const _version = 1;

  static Future<LocalDb> open() async {
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      '$dir/dalti.db',
      version: _version,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notifications (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kind TEXT NOT NULL,
            at INTEGER NOT NULL,
            ticket_id TEXT,
            ticket_code TEXT,
            place TEXT,
            ahead INTEGER,
            title TEXT,
            body TEXT,
            is_read INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute(
            'CREATE INDEX notifications_at_idx ON notifications(at DESC)');
        await db.execute('''
          CREATE TABLE cache (
            key TEXT PRIMARY KEY,
            payload TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
      },
    );
    return LocalDb._(db);
  }

  // ------------------------------------------------------------ notifications

  Future<List<AppNotification>> notifications({int limit = 100}) async {
    final rows =
        await _db.query('notifications', orderBy: 'at DESC', limit: limit);
    return rows.map(AppNotification.fromRow).toList();
  }

  Future<int> insertNotification(AppNotification n) =>
      _db.insert('notifications', n.toRow());

  Future<void> markAllRead() =>
      _db.update('notifications', {'is_read': 1}, where: 'is_read = 0');

  Future<void> clearNotifications() => _db.delete('notifications');

  // -------------------------------------------------------------------- cache

  Future<void> saveCache(String key, Object json) => _db.insert(
        'cache',
        {
          'key': key,
          'payload': jsonEncode(json),
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<Object?> readCache(String key) async {
    final rows = await _db.query('cache',
        where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['payload'] as String);
  }

  Future<DateTime?> cacheDate(String key) async {
    final rows = await _db.query('cache',
        columns: ['updated_at'], where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return DateTime.fromMillisecondsSinceEpoch(rows.first['updated_at'] as int);
  }
}
