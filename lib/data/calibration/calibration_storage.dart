import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';

class CalibrationStorage {
  static const _key = 'lab_calibration_draft_v1';
  static Future<CalibrationRun?> load() async {
    final text = (await SharedPreferences.getInstance()).getString(_key);
    return text == null ? null : CalibrationRun.fromJson(jsonDecode(text));
  }

  static Future<void> save(CalibrationRun run) async {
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
