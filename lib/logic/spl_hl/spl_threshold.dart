import 'dart:math' as math;

import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';

/// Reference-gain model, separately for each ear/frequency:
/// L = Lref + 20 log10(g/gref), inverted as g = gref * 10^((L-Lref)/20).
/// The measured app gain 1.00 point supplies Lref and gref = 1.00. This assumes
/// pressure scales with gain; the lab must verify that behaviour. Intermediate
/// readings remain in the snapshot and verify monotonicity.
/// Limit playback to the intersection of measured SPL and gain 0.10–1.00.
class SplLevelMap {
  static const version = 'reference-gain-20log10-v2';
  static const referenceGain = 1.0;
  static String labelForVersion(String value) =>
      value == version ? 'Reference-gain formula' : value;
  SplLevelMap(CalibrationRun calibration, String ear, int frequency) {
    final f = CalibrationRun.frequencies.indexOf(frequency);
    if (calibration.includesMasking ||
        f < 0 ||
        !['Left', 'Right'].contains(ear)) {
      throw ArgumentError('Tone calibration and valid ear/frequency required');
    }
    final base = (ear == 'Left' ? 0 : 90) + f * 10;
    for (var i = 0; i < 10; i++) {
      final value = calibration.readings[base + i];
      if (value == null ||
          !value.isFinite ||
          (levels.isNotEmpty && value <= levels.last)) {
        throw ArgumentError(
          'Complete, strictly increasing SPL readings required',
        );
      }
      levels.add(value);
    }
  }
  final List<double> levels = [];
  double get referenceSpl => levels.last;
  double get minimum => math.max(levels.first, referenceSpl - 20);
  double get maximum => levels.last;
  double gain(double spl) {
    if (!spl.isFinite || spl < minimum || spl > maximum) {
      throw RangeError('Outside measured SPL range');
    }
    return referenceGain * math.pow(10, (spl - referenceSpl) / 20);
  }

  static void validate(CalibrationRun calibration) {
    if (calibration.includesMasking ||
        calibration.readings.length != 180 ||
        calibration.nextIndex != 180 ||
        !calibration.mediaVolume.isFinite ||
        calibration.mediaVolume <= 0 ||
        calibration.mediaVolume > 1 ||
        [
          'Phone model',
          'Headphones and connection',
          'Audio pack identifier',
        ].any((key) => (calibration.equipment[key] ?? '').trim().isEmpty)) {
      throw ArgumentError('Complete measured tone calibration required');
    }
    for (final ear in ['Left', 'Right']) {
      for (final f in CalibrationRun.frequencies) {
        final map = SplLevelMap(calibration, ear, f);
        SplStaircase(minimum: map.minimum, maximum: map.maximum);
      }
    }
  }
}

enum SplOutcome { threshold, atOrBelowMinimum, aboveMaximum, inconclusive }

/// Separate research Modified Hughson–Westlake engine; legacy PTA is unchanged.
/// BSA 2018 §6.7: down 10/up 5, >=50% positive ascending trials at a level,
/// with at least two positive ascents. Initial and descending hits do not count.
/// https://www.thebsa.org.uk/wp-content/uploads/2024/01/Recommended-Procedure-Pure-Tone-Audiometry-2018.pdf
/// Boundary and 60-trial limits are recorded as censored/inconclusive, never
/// averaged as exact thresholds. The 5-dB grid stays inside measured output.
class SplStaircase {
  SplStaircase({
    required double minimum,
    required double maximum,
    double? start,
  }) : minimum = (minimum / 5).ceil() * 5.0,
       maximum = (maximum / 5).floor() * 5.0 {
    if (!minimum.isFinite ||
        !maximum.isFinite ||
        this.maximum - this.minimum < 10) {
      throw ArgumentError('At least 10 dB of usable calibrated range required');
    }
    level = (((start ?? (this.minimum + 10)) / 5).round() * 5.0).clamp(
      this.minimum,
      this.maximum,
    );
  }
  final double minimum, maximum;
  late double level;
  bool ascending = false;
  int trials = 0;
  final Map<double, int> _ascents = {}, _hits = {};
  SplOutcome? outcome;
  void respond(bool heard) {
    if (outcome != null) throw StateError('Series completed');
    trials++;
    if (ascending) {
      _ascents[level] = (_ascents[level] ?? 0) + 1;
      if (heard) _hits[level] = (_hits[level] ?? 0) + 1;
    }
    if (heard && level == minimum) {
      outcome = SplOutcome.atOrBelowMinimum;
    } else if (!heard && level == maximum) {
      outcome = SplOutcome.aboveMaximum;
    } else if (ascending &&
        heard &&
        (_hits[level] ?? 0) >= 2 &&
        (_hits[level] ?? 0) * 2 >= (_ascents[level] ?? 0)) {
      outcome = SplOutcome.threshold;
    } else if (trials >= 60) {
      outcome = SplOutcome.inconclusive;
    } else {
      level = (level + (heard ? -10 : 5)).clamp(minimum, maximum);
      ascending = !heard;
    }
  }
}
