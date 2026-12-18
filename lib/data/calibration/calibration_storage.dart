import 'dart:convert';

import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One saved calibration and its in-progress draft share a single write.
/// Older layouts have different frequency indices and are never read here.
class CalibrationStorage {
  static const _key = 'lab_calibration_v4';

  static Future<({CalibrationRun? saved, CalibrationRun? draft})>
  state() async {
    final text = (await SharedPreferences.getInstance()).getString(_key);
    if (text == null) return (saved: null, draft: null);
    final data = jsonDecode(text) as Map<String, dynamic>;
    CalibrationRun? read(String key) => data[key] == null
        ? null
        : CalibrationRun.fromJson(data[key] as Map<String, dynamic>);
    return (saved: read('saved'), draft: read('draft'));
  }

  static Future<CalibrationRun?> load() async => (await state()).draft;

  static Future<CalibrationRun?> current() async {
    final record = await state();
    return record.draft ?? record.saved;
  }

  static Future<void> _write(
    CalibrationRun? saved,
    CalibrationRun? draft,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode({
      if (saved != null) 'saved': saved.toJson(),
      if (draft != null) 'draft': draft.toJson(),
    });
    if (!await prefs.setString(_key, data)) {
      throw StateError('Calibration could not be saved');
    }
  }

  static Future<void> save(CalibrationRun run) async {
    if (run.nextIndex == run.totalCount) {
      await replace(run);
    } else {
      await _write((await state()).saved, run);
    }
  }

  static Future<void> replace(CalibrationRun run) => _write(run, null);

  static Future<void> clearDraft() async => _write((await state()).saved, null);
}
