import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile_hearing_app/core/services/global_settings.dart';
import 'package:mobile_hearing_app/core/storage/database_helper.dart';

List<Map<String, dynamic>> globalTestHistory = [];

class StorageManager {
  static late SharedPreferences prefs;
  static late DatabaseHelper dbHelper;

  static Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    GlobalSettings.language.value = prefs.getString('language') ?? "English";
    dbHelper = DatabaseHelper();
    await dbHelper.initDB();
    globalTestHistory = await dbHelper.getHistory();
  }

  static Future<void> addTestResult(Map<String, dynamic> result) async {
    result['savedAt'] = DateTime.now().toUtc().toIso8601String();
    await dbHelper.insertTest(result);
    globalTestHistory.insert(0, result);
  }
}
