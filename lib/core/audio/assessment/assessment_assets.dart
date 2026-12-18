import 'package:mobile_hearing_app/logic/assessment_shared/frequencies.dart';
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
  static List<String> requiredFor(
    TestMode mode, {
    bool standardMaskingEnabled = true,
  }) {
    return [
      for (final frequency in assessmentFrequencies) ...[
        '${mode == TestMode.standard ? 'tone' : 'pulsed_tone'}_$frequency.wav',
        if (mode == TestMode.fsTest || standardMaskingEnabled)
          'noise_${frequency}_nb.wav',
        if (mode == TestMode.fsTest) 'noise_${frequency}_p70.wav',
      ],
    ];
  }

  static Future<List<String>> missingFor(
    TestMode mode, {
    AssetBundle? bundle,
    bool standardMaskingEnabled = true,
  }) async {
    final assets = bundle ?? rootBundle;
    final missing = <String>[];
    for (final file in requiredFor(
      mode,
      standardMaskingEnabled: standardMaskingEnabled,
    )) {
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
