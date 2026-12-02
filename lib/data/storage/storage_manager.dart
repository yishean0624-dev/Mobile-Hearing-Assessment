import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile_hearing_app/core/global_settings.dart';
import 'package:mobile_hearing_app/data/storage/database_helper.dart';

List<Map<String, dynamic>> globalTestHistory = [];

class StorageManager {
  static late SharedPreferences prefs;
  static late DatabaseHelper dbHelper;
  static bool _dbInitialized = false;
  static Future<void> Function(Map<String, dynamic>)? testDeleteHandler;

  static Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    GlobalSettings.language.value = prefs.getString('language') ?? "English";
    dbHelper = DatabaseHelper();
    await dbHelper.initDB();
    _dbInitialized = true;
    globalTestHistory = await dbHelper.getHistory();
  }

  static Future<void> addTestResult(Map<String, dynamic> result) async {
    result['savedAt'] = DateTime.now().toUtc().toIso8601String();
    final id = await dbHelper.insertTest(result);
    result['_dbId'] = id;
    globalTestHistory.insert(0, result);
  }

  static Future<void> deleteTestResult(Map<String, dynamic> result) async {
    if (testDeleteHandler != null) {
      await testDeleteHandler!(result);
    } else if (_dbInitialized) {
      final dbId = result['_dbId'];
      if (dbId is! int) {
        throw StateError('Missing database record identifier');
      }
      final removed = await dbHelper.deleteTest(dbId);
      if (removed < 1) {
        throw StateError('Assessment record not found in database');
      }
    }
    final dbId = result['_dbId'];
    globalTestHistory.removeWhere(
      (item) =>
          identical(item, result) || (dbId is int && item['_dbId'] == dbId),
    );
  }
}
