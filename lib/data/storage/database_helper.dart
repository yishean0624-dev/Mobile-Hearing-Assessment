import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class DatabaseHelper {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await initDB();
    return _database!;
  }

  Future<Database> initDB() async {
    String path = p.join(await getDatabasesPath(), 'hearing_test.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE history(id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT, type TEXT, score INTEGER, full_data TEXT)',
        );
      },
    );
  }

  Future<void> insertTest(Map<String, dynamic> testMap) async {
    final db = await database;
    await db.insert('history', {
      'date': testMap['date'],
      'type': testMap['type'],
      'score': testMap['score'] ?? 0,
      'full_data': jsonEncode(testMap),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getHistory() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'history',
      orderBy: 'id DESC',
    );
    return List.generate(maps.length, (i) => jsonDecode(maps[i]['full_data']));
  }
}
