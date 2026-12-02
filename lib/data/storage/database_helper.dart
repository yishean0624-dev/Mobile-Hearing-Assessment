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

  Future<int> insertTest(Map<String, dynamic> testMap) async {
    final db = await database;
    final stored = Map<String, dynamic>.of(testMap)..remove('_dbId');
    return db.insert('history', {
      'date': stored['date'],
      'type': stored['type'],
      'score': stored['score'] ?? 0,
      'full_data': jsonEncode(stored),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getHistory() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'history',
      orderBy: 'id DESC',
    );
    return List.generate(maps.length, (i) {
      final decoded = Map<String, dynamic>.from(
        jsonDecode(maps[i]['full_data'] as String) as Map,
      );
      decoded['_dbId'] = maps[i]['id'];
      return decoded;
    });
  }

  Future<int> deleteTest(int id) async {
    final db = await database;
    return db.delete('history', where: 'id = ?', whereArgs: [id]);
  }
}
