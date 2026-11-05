import 'package:shared_preferences/shared_preferences.dart';

import '../services/global_settings.dart';
import 'database_helper.dart';

List<Map<String, dynamic>> globalTestHistory = [];

class StorageManager {
  static late SharedPreferences prefs;
  static late DatabaseHelper dbHelper;

  static Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    GlobalSettings.userName.value = prefs.getString('userName') ?? "User Name";
    GlobalSettings.userEmail.value =
        prefs.getString('userEmail') ?? "user@example.com";
    GlobalSettings.language.value = prefs.getString('language') ?? "English";
    dbHelper = DatabaseHelper();
    await dbHelper.initDB();
    globalTestHistory = await dbHelper.getHistory();
  }

  static Future<void> addTestResult(Map<String, dynamic> result) async {
    await dbHelper.insertTest(result);
    globalTestHistory.insert(0, result);
  }

  static Future<void> saveProfile() async {
    await prefs.setString('userName', GlobalSettings.userName.value);
    await prefs.setString('userEmail', GlobalSettings.userEmail.value);
    await prefs.setString('language', GlobalSettings.language.value);
  }
}
