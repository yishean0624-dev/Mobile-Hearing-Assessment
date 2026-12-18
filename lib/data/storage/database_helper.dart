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
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // Existing history keeps its row IDs and untouched JSON snapshots.
          await db.execute('ALTER TABLE history ADD COLUMN assessment_id TEXT');
          await db.execute(
            'CREATE UNIQUE INDEX history_assessment_id ON history(assessment_id)',
          );
        }
      },
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE history(id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT, type TEXT, score INTEGER, full_data TEXT, assessment_id TEXT UNIQUE)',
        );
      },
    );
  }

  Future<int> insertTest(Map<String, dynamic> testMap) async {
    final db = await database;
    final stored = Map<String, dynamic>.of(testMap)..remove('_dbId');
    final key = stored['assessmentId'] as String;
    return db.transaction((txn) async {
      // A write may have committed even if its acknowledgement was lost.
      final existing = await txn.query(
        'history',
        columns: ['id'],
        where: 'assessment_id = ?',
        whereArgs: [key],
        limit: 1,
      );
      if (existing.isNotEmpty) return existing.single['id'] as int;
      return txn.insert('history', {
        'assessment_id': key,
        'date': stored['date'],
        'type': stored['type'],
        'score': stored['score'],
        'full_data': jsonEncode(stored),
      });
    });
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
