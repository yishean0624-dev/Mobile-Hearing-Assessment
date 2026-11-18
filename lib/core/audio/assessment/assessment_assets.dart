import 'package:flutter/services.dart';

import 'package:mobile_hearing_app/domain/assessment_shared/test_mode.dart';

/// Existing stimulus names only. This does not generate or validate stimuli.
class AssessmentAssets {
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
        final data = await assets.load('assets/$file');
        if (data.lengthInBytes == 0) missing.add(file);
      } catch (_) {
        missing.add(file);
      }
    }
    return missing;
  }
}
