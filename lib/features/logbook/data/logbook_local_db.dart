import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class LogbookLocalDb {
  static Database? _db;

  static Future<Database> get db async {
    _db ??= await openDatabase(
      join(await getDatabasesPath(), 'logbook_drafts.db'),
      version: 2, // Naikkan versi karena ada perubahan skema
      onCreate: (db, version) => db.execute('''
        CREATE TABLE logbook_drafts (
          id       INTEGER PRIMARY KEY AUTOINCREMENT,
          date     TEXT NOT NULL,
          activity TEXT NOT NULL,
          photo_path TEXT,
          synced   INTEGER NOT NULL DEFAULT 0
        )
      '''),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE logbook_drafts ADD COLUMN photo_path TEXT',
          );
        }
      },
    );
    return _db!;
  }

  static Future<int> insertDraft(
    String date,
    String activity,
    String? photoPath,
  ) async {
    final database = await db;
    return database.insert('logbook_drafts', {
      'date': date,
      'activity': activity,
      'photo_path': photoPath,
      'synced': 0,
    });
  }

  static Future<List<Map<String, dynamic>>> getPendingDrafts() async {
    final database = await db;
    return database.query('logbook_drafts', where: 'synced = 0');
  }

  static Future<void> markSynced(int id) async {
    final database = await db;
    await database.update(
      'logbook_drafts',
      {'synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
