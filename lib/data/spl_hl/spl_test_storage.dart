import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_test.dart';

/// Separate document: never changes lab history/default, normal assessment
/// history, participant profiles, or the active participant's setup.
class SplTestStorage {
  static const key = 'lab_spl_threshold_tests_v1';
  static Future<void>? _pending;
  static Future<List<SplTest>> load() async {
    final pending = _pending;
    if (pending != null) await pending;
    return _read();
  }

  static Future<List<SplTest>> _read() async {
    final raw = (await SharedPreferences.getInstance()).getString(key);
    if (raw == null) return [];
    final document = jsonDecode(raw) as Map<String, dynamic>;
    if (document['schemaVersion'] != 1) {
      throw const FormatException('Unsupported history');
    }
    return (document['tests'] as List)
        .map(
          (value) => SplTest.fromJson(Map<String, dynamic>.from(value as Map)),
        )
        .toList();
  }

  static Future<void> _enqueue(Future<void> Function() action) {
    final operation = (_pending ?? Future<void>.value()).then((_) => action());
    late final Future<void> settled;
    void release() {
      if (identical(_pending, settled)) _pending = null;
    }

    settled = operation.then<void>(
      (_) => release(),
      onError: (Object _, StackTrace _) => release(),
    );
    _pending = settled;
    return operation;
  }

  static Future<void> save(SplTest test) {
    final snapshot = SplTest.fromJson(test.toJson());
    return _enqueue(() async {
      final tests = await _read();
      final index = tests.indexWhere((t) => t.id == snapshot.id);
      if (index < 0) {
        tests.add(snapshot);
      } else {
        tests[index] = snapshot;
      }
      final ok = await (await SharedPreferences.getInstance()).setString(
        key,
        jsonEncode({
          'schemaVersion': 1,
          'tests': tests.map((t) => t.toJson()).toList(),
        }),
      );
      if (!ok) throw StateError('Test not saved');
    });
  }

  static Future<void> delete(String id) {
    return _enqueue(() async {
      final tests = await _read();
      final before = tests.length;
      tests.removeWhere((t) => t.id == id);
      if (tests.length == before) return;
      final ok = await (await SharedPreferences.getInstance()).setString(
        key,
        jsonEncode({
          'schemaVersion': 1,
          'tests': tests.map((t) => t.toJson()).toList(),
        }),
      );
      if (!ok) throw StateError('Test not deleted');
    });
  }
}
