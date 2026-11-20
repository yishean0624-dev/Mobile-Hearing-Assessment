class CalibrationRun {
  static const frequencies = [
    250,
    500,
    1000,
    1500,
    2000,
    3000,
    4000,
    6000,
    8000,
  ];
  static const count = 180;
  final Map<String, String> equipment;
  final double mediaVolume;
  final String createdAt;
  final Map<int, double> readings;
  CalibrationRun({
    required this.equipment,
    required this.mediaVolume,
    String? createdAt,
    Map<int, double>? readings,
  }) : createdAt = createdAt ?? DateTime.now().toUtc().toIso8601String(),
       readings = readings ?? {};
  static int frequency(int index) => frequencies[(index % 90) ~/ 10];
  static double volume(int index) => (index % 10 + 1) / 10;
  static String ear(int index) => index < 90 ? 'Left' : 'Right';
  int get nextIndex {
    for (var i = 0; i < count; i++) {
      if (!readings.containsKey(i)) return i;
    }
    return count;
  }

  void record(int index, double value) {
    if (index < 0 || index >= count || !value.isFinite) {
      throw ArgumentError('Invalid measurement');
    }
    readings[index] = value;
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'equipment': equipment,
    'mediaVolume': mediaVolume,
    'createdAt': createdAt,
    'readings': readings.map((key, value) => MapEntry('$key', value)),
  };
  factory CalibrationRun.fromJson(Map<String, dynamic> json) => CalibrationRun(
    equipment: Map<String, String>.from(json['equipment'] as Map),
    mediaVolume: (json['mediaVolume'] as num).toDouble(),
    createdAt: json['createdAt'] as String,
    readings: (json['readings'] as Map).map(
      (key, value) =>
          MapEntry(int.parse(key as String), (value as num).toDouble()),
    ),
  );
}
