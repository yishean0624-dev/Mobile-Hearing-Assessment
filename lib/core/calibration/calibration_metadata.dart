import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/services/audio/device_audio.dart';
import 'package:mobile_hearing_app/services/audio/assessment/assessment_assets.dart';

class CalibrationMetadata {
  static Future<Map<String, String>> detect({AssetBundle? bundle}) async {
    String phone = 'Not detected';
    String headphones = 'Not detected - connect headphones';
    try {
      phone = await DeviceAudio.phoneModel();
    } on MissingPluginException {
      phone = 'Android device information unavailable - fully rebuild the app';
    } catch (_) {
      phone = 'Unable to read phone model - retry detection';
    }
    try {
      final outputs = await DeviceAudio.outputs();
      if (outputs.isNotEmpty) headphones = outputs.join('; ');
    } on MissingPluginException {
      headphones =
          'Android audio information unavailable - fully rebuild the app';
    } catch (_) {
      headphones = 'Unable to read connected headphones - retry detection';
    }
    final hashes = <String>[];
    final missing = <int>[];
    for (final frequency in CalibrationRun.frequencies) {
      try {
        final data = await (bundle ?? rootBundle).load(
          AssessmentAssets.bundlePath('tone_$frequency.wav'),
        );
        hashes.add(
          '$frequency:${sha256.convert(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes))}',
        );
      } catch (_) {
        missing.add(frequency);
      }
    }
    final pack = hashes.isEmpty
        ? 'No tone audio pack installed'
        : 'SHA-256 ${sha256.convert(utf8.encode(hashes.join('\n')))}'
              '${missing.isEmpty ? '' : ' (incomplete: missing ${missing.join(', ')} Hz)'}';
    final maskHashes = <String>[];
    final missingMasks = <int>[];
    for (final frequency in CalibrationRun.frequencies) {
      try {
        final data = await (bundle ?? rootBundle).load(
          AssessmentAssets.bundlePath('noise_${frequency}_nb.wav'),
        );
        maskHashes.add(
          '$frequency:${sha256.convert(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes))}',
        );
      } catch (_) {
        missingMasks.add(frequency);
      }
    }
    final maskingPack = maskHashes.isEmpty
        ? 'No masking audio pack installed'
        : 'SHA-256 ${sha256.convert(utf8.encode(maskHashes.join('\n')))}'
              '${missingMasks.isEmpty ? '' : ' (incomplete: missing ${missingMasks.join(', ')} Hz)'}';
    return {
      'Phone model': phone,
      'Headphones and connection': headphones,
      'Measuring equipment': '',
      'Audio pack identifier': pack,
      'Masking audio pack identifier': maskingPack,
    };
  }
}
