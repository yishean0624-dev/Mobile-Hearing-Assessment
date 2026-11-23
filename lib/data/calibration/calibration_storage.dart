import 'dart:convert';

import 'package:mobile_hearing_app/data/calibration/calibration_history_storage.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';

class CalibrationStorage {
  static const _key = 'lab_calibration_draft_v1';
  static Future<CalibrationRun?> load() async {
    final text = (await SharedPreferences.getInstance()).getString(_key);
    if (text == null) return null;
    final run = CalibrationRun.fromJson(jsonDecode(text));
    final history = await CalibrationHistoryStorage.load();
    final archived = history.runs[run.createdAt];
    return archived == null ? run : run.withName(archived.name);
  }

  static Future<void> save(CalibrationRun run) async {
    if (run.nextIndex == run.totalCount) {
      await CalibrationHistoryStorage.save(run);
    }
    final ok = await (await SharedPreferences.getInstance()).setString(
      _key,
      jsonEncode(run.toJson()),
    );
    if (!ok) throw StateError('Draft was not saved');
  }

  static Future<void> clearDraft() async {
    final ok = await (await SharedPreferences.getInstance()).remove(_key);
    if (!ok) throw StateError('Draft was not cleared');
  }
}
