import 'package:mobile_hearing_app/logic/assessment_shared/frequencies.dart';

class CalibrationLayout {
  const CalibrationLayout._(this.frequencies);
  static const current = CalibrationLayout._(assessmentFrequencies);
  static const levels = 10;
  final List<int> frequencies;
  int get perEar => frequencies.length * levels;
  int get toneCount => perEar * 2;
  int frequency(int index) => frequencies[(index % perEar) ~/ levels];
  String ear(int index) => index % toneCount < perEar ? 'Left' : 'Right';
  bool isMasking(int index) => index >= toneCount;
  String stimulus(int index) =>
      isMasking(index) ? 'Masking noise' : 'Pure tone';
  int firstIndex(String ear, int frequency) {
    final position = frequencies.indexOf(frequency);
    if (position < 0 || (ear != 'Left' && ear != 'Right')) {
      throw ArgumentError('Unknown ear or frequency');
    }
    return (ear == 'Right' ? perEar : 0) + position * levels;
  }
}

class CalibrationRun {
  static const frequencies = assessmentFrequencies;
  final layout = CalibrationLayout.current;
  int get totalCount => layout.toneCount;
  List<int> get currentFrequencyIndices => readings.keys.toList()..sort();
  bool get canBeDefault =>
      readings.length == totalCount && nextIndex == totalCount;
  final Map<String, String> equipment;
  final double mediaVolume;
  final String createdAt;
  final String name;
  final Map<int, double> readings;
  CalibrationRun({
    required this.equipment,
    required this.mediaVolume,
    String name = '',
    String? createdAt,
    Map<int, double>? readings,
  }) : name = name.trim(),
       createdAt = createdAt ?? DateTime.now().toUtc().toIso8601String(),
       readings = readings ?? {};
  CalibrationRun withName(String name) =>
      CalibrationRun.fromJson({...toJson(), 'name': name.trim()});
  static double volume(int index) =>
      (index % CalibrationLayout.levels + 1) / CalibrationLayout.levels;
  int get nextIndex {
    for (var i = 0; i < totalCount; i++) {
      if (!readings.containsKey(i)) return i;
    }
    return totalCount;
  }

  void record(int index, double value) {
    if (index < 0 || index >= totalCount || !value.isFinite) {
      throw ArgumentError('Invalid measurement');
    }
    readings[index] = value;
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': 4,
    'equipment': equipment,
    'mediaVolume': mediaVolume,
    'createdAt': createdAt,
    'name': name,
    'readings': readings.map((key, value) => MapEntry('$key', value)),
  };
  factory CalibrationRun.fromJson(Map<String, dynamic> json) {
    if (json['schemaVersion'] != 4 || json['includesMasking'] == true) {
      throw const FormatException('Unsupported calibration layout');
    }
    final run = CalibrationRun(
      equipment: Map<String, String>.from(json['equipment'] as Map),
      mediaVolume: (json['mediaVolume'] as num).toDouble(),
      createdAt: json['createdAt'] as String,
      name: json['name'] as String? ?? '',
      readings: (json['readings'] as Map).map(
        (key, value) =>
            MapEntry(int.parse(key as String), (value as num).toDouble()),
      ),
    );
    if (run.readings.entries.any(
      (entry) =>
          entry.key < 0 || entry.key >= run.totalCount || !entry.value.isFinite,
    )) {
      throw const FormatException('Invalid calibration data');
    }
    return run;
  }
}
