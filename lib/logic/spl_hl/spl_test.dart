import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:mobile_hearing_app/logic/calibration/calibration_run.dart';
import 'package:mobile_hearing_app/logic/spl_hl/spl_threshold.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';

class SplPoint {
  const SplPoint(this.ear, this.frequency);
  final String ear;
  final int frequency;
  String get key => '$ear:$frequency';
  static const frequencyOrder = [1000, 2000, 4000, 8000, 500, 3000, 6000];
  static List<SplPoint> get all => [
    for (final ear in ['Left', 'Right'])
      for (final frequency in frequencyOrder) SplPoint(ear, frequency),
  ];
}

class SplReading {
  const SplReading({
    required this.point,
    required this.spl,
    required this.outcome,
  });
  final SplPoint point;
  final double spl;
  final SplOutcome outcome;
  String get label => switch (outcome) {
    SplOutcome.threshold => '${spl.toStringAsFixed(1)} dB SPL',
    SplOutcome.atOrBelowMinimum => '≤ ${spl.toStringAsFixed(1)} dB SPL',
    SplOutcome.aboveMaximum => '> ${spl.toStringAsFixed(1)} dB SPL',
    SplOutcome.inconclusive => 'Inconclusive',
  };
  Map<String, dynamic> toJson() => {
    'ear': point.ear,
    'frequency': point.frequency,
    'spl': spl,
    'outcome': outcome.name,
  };
  factory SplReading.fromJson(Map<String, dynamic> json) {
    final point = SplPoint(json['ear'] as String, json['frequency'] as int);
    final value = (json['spl'] as num).toDouble();
    if (!['Left', 'Right'].contains(point.ear) ||
        !CalibrationRun.frequencies.contains(point.frequency) ||
        !value.isFinite) {
      throw const FormatException('Invalid threshold');
    }
    return SplReading(
      point: point,
      spl: value,
      outcome: SplOutcome.values.byName(json['outcome'] as String),
    );
  }
}

/// Exactly one final result per ear/frequency. No saved practice or trial log.
/// Calibration is a snapshot, so later edits/default changes cannot rewrite it.
class SplTest {
  SplTest({
    required String participantId,
    required CalibrationRun calibration,
    this.participant,
    this.headphoneIdentity,
    this.mappingVersion = SplLevelMap.version,
    String? id,
    String? completedAt,
    Map<String, SplReading>? readings,
  }) : id = id ?? DateTime.now().toUtc().toIso8601String(),
       participantId = participantId.trim(),
       calibration = CalibrationRun.fromJson(calibration.toJson()),
       completedAt = completedAt,
       readings = readings ?? {} {
    if (this.participantId.isEmpty ||
        DateTime.tryParse(this.id) == null ||
        (completedAt != null && DateTime.tryParse(completedAt) == null)) {
      throw ArgumentError('Valid participant and test timestamp required');
    }
    SplLevelMap.validate(this.calibration);
    if (this.readings.length > resultCount ||
        this.readings.entries.any(
          (entry) =>
              entry.key != entry.value.point.key ||
              !this.calibration.layout.frequencies.contains(
                entry.value.point.frequency,
              ) ||
              !['Left', 'Right'].contains(entry.value.point.ear),
        )) {
      throw const FormatException('Invalid results');
    }
    if (completedAt != null && !complete) {
      throw const FormatException('Incomplete test');
    }
  }
  final String id, participantId, mappingVersion;
  final ParticipantProfile? participant;
  final String? headphoneIdentity;
  final CalibrationRun calibration;
  final Map<String, SplReading> readings;
  String? completedAt;
  String get participantName => participant?.name ?? participantId;
  int get resultCount => calibration.layout.frequencies.length * 2;
  bool get complete => readings.length == resultCount;
  SplPoint? get next =>
      SplPoint.all.where((p) => !readings.containsKey(p.key)).firstOrNull;
  String get configurationId {
    // Stable ordering and no display name: a rename does not split a dataset;
    // changed measurements, device configuration or mapping version do.
    final equipment = calibration.equipment.keys.toList()..sort();
    return sha256
        .convert(
          utf8.encode(
            jsonEncode({
              'mapping': mappingVersion,
              'source': calibration.createdAt,
              'volume': calibration.mediaVolume,
              'equipment': {
                for (final key in equipment) key: calibration.equipment[key],
              },
              'readings': [
                for (var i = 0; i < calibration.layout.toneCount; i++)
                  calibration.readings[i],
              ],
            }),
          ),
        )
        .toString();
  }

  String get datasetId => sha256
      .convert(
        utf8.encode(
          jsonEncode({
            'configuration': configurationId,
            'headphoneIdentity': headphoneIdentity,
          }),
        ),
      )
      .toString();

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'id': id,
    'participantId': participantId,
    if (participant != null) 'participant': participant!.toJson(),
    'mappingVersion': mappingVersion,
    'headphoneIdentity': headphoneIdentity,
    'calibration': calibration.toJson(),
    'completedAt': completedAt,
    'readings': readings.map((key, reading) => MapEntry(key, reading.toJson())),
  };
  factory SplTest.fromJson(Map<String, dynamic> json) {
    if (json['schemaVersion'] != 1) {
      throw const FormatException('Unsupported test');
    }
    ParticipantProfile? participant;
    final rawParticipant = json['participant'];
    if (rawParticipant is Map) {
      try {
        participant = ParticipantProfile.fromJson(
          Map<String, dynamic>.from(rawParticipant),
        );
      } on Object {
        participant = null;
      }
    }
    return SplTest(
      id: json['id'] as String,
      participantId: json['participantId'] as String,
      participant: participant,
      mappingVersion: json['mappingVersion'] as String,
      headphoneIdentity: json['headphoneIdentity'] as String?,
      calibration: CalibrationRun.fromJson(
        Map<String, dynamic>.from(json['calibration'] as Map),
      ),
      completedAt: json['completedAt'] as String?,
      readings: (json['readings'] as Map).map(
        (key, value) => MapEntry(
          key as String,
          SplReading.fromJson(Map<String, dynamic>.from(value as Map)),
        ),
      ),
    );
  }
}

class SplAverage {
  const SplAverage(this.point, this.tests);
  final SplPoint point;
  final List<SplTest> tests;
  List<SplTest> get included => tests
      .where((t) => t.readings[point.key]?.outcome == SplOutcome.threshold)
      .toList();
  double get sum =>
      included.fold(0.0, (total, t) => total + t.readings[point.key]!.spl);
  double? get mean => included.isEmpty ? null : sum / included.length;
}

/// Current means use the latest completed test per participant in one dataset.
/// This avoids counting repeat visits as independent participants. Censored
/// values are shown but excluded separately per cell, never used as thresholds.
List<SplTest> splAnalysisParticipants(Iterable<SplTest> tests, String dataset) {
  final ordered =
      tests.where((t) => t.complete && t.datasetId == dataset).toList()..sort(
        (a, b) => (b.completedAt ?? b.id).compareTo(a.completedAt ?? a.id),
      );
  final seen = <String>{};
  return ordered.where((t) => seen.add(t.participantId.toLowerCase())).toList();
}
