import 'dart:convert';

import 'package:mobile_hearing_app/logic/spl_hl/hearing_level.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HearingLevelStorage {
  static const _key = 'developer.spl_hl_references_v1';

  static Future<HearingLevel> load() async {
    final text = (await SharedPreferences.getInstance()).getString(_key);
    if (text == null) return const HearingLevel.defaults();
    final data = jsonDecode(text) as Map<String, dynamic>;
    Map<int, double> read(String ear) => (data[ear] as Map<String, dynamic>)
        .map((hz, level) => MapEntry(int.parse(hz), (level as num).toDouble()));
    return HearingLevel(left: read('Left'), right: read('Right'));
  }

  static Future<void> save(HearingLevel table) async {
    final data = {
      for (final ear in ['Left', 'Right'])
        ear: {
          for (final hz in HearingLevel.frequencies)
            '$hz': table.reference(hz, ear),
        },
    };
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key, jsonEncode(data))) {
      throw StateError('Reference values were not saved');
    }
  }
}
