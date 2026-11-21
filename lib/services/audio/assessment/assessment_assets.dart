import 'package:flutter/services.dart';

import 'package:mobile_hearing_app/logic/assessment_shared/test_mode.dart';

/// Existing stimulus names only. This does not generate or validate stimuli.
class AssessmentAssets {
  /// Player paths omit Flutter's assets/ prefix.
  static String playerPath(String file) {
    if (file.startsWith('tone_')) {
      return 'audio/standard_audiometry/frequency/$file';
    }
    if (RegExp(r'^noise_\d+_nb\.wav$').hasMatch(file)) {
      return 'audio/standard_audiometry/masking/$file';
    }
    return file;
  }

  static String bundlePath(String file) => 'assets/${playerPath(file)}';
  static List<String> requiredFor(TestMode mode) {
    final frequencies = mode == TestMode.standard
        ? [250, 500, 1000, 1500, 2000, 3000, 4000, 6000, 8000]
        : [500, 1000, 1500, 2000, 3000, 4000, 6000, 8000];
    return [
      for (final frequency in frequencies) ...[
        '${mode == TestMode.standard ? 'tone' : 'pulsed_tone'}_$frequency.wav',
        'noise_${frequency}_nb.wav',
        if (mode == TestMode.fsTest) 'noise_${frequency}_p70.wav',
      ],
    ];
  }

  static Future<List<String>> missingFor(
    TestMode mode, {
    AssetBundle? bundle,
  }) async {
    final assets = bundle ?? rootBundle;
    final missing = <String>[];
    for (final file in requiredFor(mode)) {
      try {
        final data = await assets.load(bundlePath(file));
        if (data.lengthInBytes == 0) missing.add(file);
      } catch (_) {
        missing.add(file);
      }
    }
    return missing;
  }
}
