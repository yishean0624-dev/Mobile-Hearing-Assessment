import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DeveloperSettings {
  static final simulation = ValueNotifier(false);
  static final standardMaskingEnabled = ValueNotifier(true);
  static final showFs = ValueNotifier(true);
  static final noiseLimit = ValueNotifier(45.0);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    simulation.value = prefs.getBool('developer.simulation') ?? false;
    standardMaskingEnabled.value =
        prefs.getBool('developer.standardMaskingEnabled') ?? true;
    showFs.value = prefs.getBool('developer.showFs') ?? true;
    final saved = prefs.getDouble('developer.noiseLimit') ?? 45;
    noiseLimit.value = saved.isFinite && saved >= 0 && saved <= 120
        ? saved
        : 45;
  }

  static Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('developer.simulation', simulation.value);
    final maskingSaved = await prefs.setBool(
      'developer.standardMaskingEnabled',
      standardMaskingEnabled.value,
    );
    if (!maskingSaved) throw StateError('Masking preference was not saved.');
    await prefs.setBool('developer.showFs', showFs.value);
    await prefs.setDouble('developer.noiseLimit', noiseLimit.value);
    await prefs.setString(
      'developer.updatedAt',
      DateTime.now().toUtc().toIso8601String(),
    );
  }
}
