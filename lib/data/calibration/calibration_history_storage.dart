import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_history.dart';

/// One document keeps history and its single selected default consistent.
class CalibrationHistoryStorage {
  static const _key = 'lab_calibration_history_v1';
  static Future<void>? _pending;
  static Future<CalibrationHistory> load() async {
    final pending = _pending;
    if (pending != null) await pending;
    return _read();
  }

  static Future<CalibrationHistory> _read() async {
    final text = (await SharedPreferences.getInstance()).getString(_key);
    if (text == null) return CalibrationHistory({}, null);
    final data = jsonDecode(text) as Map<String, dynamic>;
    if (data['schemaVersion'] != 1) throw const FormatException();
    final runs = (data['runs'] as Map<String, dynamic>).map(
      (id, run) => MapEntry(id, CalibrationRun.fromJson(run)),
    );
    final selected = data['defaultId'] as String?;
    final selectedRun = runs[selected];
    return CalibrationHistory(
      runs,
      selectedRun != null &&
              !selectedRun.includesMasking &&
              selectedRun.nextIndex == 180
          ? selected
          : null,
      deletedIds: Set<String>.from(data['deletedIds'] as List? ?? []),
    );
  }

  static Future<void> _change(
    void Function(CalibrationHistory) change, {
    String? defaultId,
    bool setDefault = false,
  }) {
    final next = (_pending ?? Future<void>.value()).then((_) async {
      final history = await _read();
      change(history);
      final selected = setDefault ? defaultId : history.defaultId;
      final selectedRun = history.runs[selected];
      final ok = await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode({
          'schemaVersion': 1,
          'defaultId':
              selectedRun != null &&
                  !selectedRun.includesMasking &&
                  selectedRun.nextIndex == 180
              ? selected
              : null,
          'deletedIds': history.deletedIds.toList(),
          'runs': history.runs.map((id, run) => MapEntry(id, run.toJson())),
        }),
      );
      if (!ok) throw StateError('History was not saved');
    });
    late final Future<void> settled;
    void release() {
      if (identical(_pending, settled)) _pending = null;
    }

    settled = next.then<void>(
      (_) => release(),
      onError: (Object _, StackTrace _) => release(),
    );
    _pending = settled;
    return next;
  }

  static Future<void> save(CalibrationRun run, {bool replaceName = false}) {
    final snapshot = CalibrationRun.fromJson(run.toJson());
    return _change((history) {
      final existing = history.runs[snapshot.createdAt];
      history.runs[snapshot.createdAt] = !replaceName && existing != null
          ? snapshot.withName(existing.name)
          : snapshot;
      history.deletedIds.remove(snapshot.createdAt);
    });
  }

  static Future<void> rename(String id, String name) => _change((history) {
    if (name.trim().isEmpty) throw ArgumentError('Run name is required');
    final run = history.runs[id];
    if (run == null) throw StateError('Run missing');
    history.runs[id] = run.withName(name);
  });

  static Future<String> nextName() async {
    final history = await load();
    var largest = 0;
    for (final run in history.runs.values) {
      final match = RegExp(
        r'^Calibration (\d+)$',
        caseSensitive: false,
      ).firstMatch(run.name);
      final number = match == null ? 0 : int.tryParse(match[1]!) ?? 0;
      if (number > largest) largest = number;
    }
    return 'Calibration ${largest + 1}';
  }

  static Future<void> delete(String id) => _change((history) {
    history.runs.remove(id);
    // Prevent the legacy completed-draft migration from resurrecting a deletion.
    history.deletedIds.add(id);
  });

  static Future<void> select(String? id) => _change(
    (history) {
      if (id != null && !history.runs.containsKey(id)) {
        throw StateError('Run missing');
      }
      if (id != null) {
        final run = history.runs[id]!;
        if (run.includesMasking || run.nextIndex != 180) {
          throw ArgumentError('Complete tone readings are required');
        }
      }
    },
    defaultId: id,
    setDefault: true,
  );
}
