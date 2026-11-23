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
  static const count = 360;
  final bool includesMasking;
  int get totalCount => includesMasking ? count : 180;
  final Map<String, String> equipment;
  final double mediaVolume;
  final String createdAt;
  final String name;
  final Map<int, double> readings;
  CalibrationRun({
    required this.equipment,
    required this.mediaVolume,
    this.includesMasking = false,
    String name = '',
    String? createdAt,
    Map<int, double>? readings,
  }) : name = name.trim(),
       createdAt = createdAt ?? DateTime.now().toUtc().toIso8601String(),
       readings = readings ?? {};
  CalibrationRun withName(String name) =>
      CalibrationRun.fromJson({...toJson(), 'name': name.trim()});
  static int frequency(int index) => frequencies[(index % 90) ~/ 10];
  static double volume(int index) => (index % 10 + 1) / 10;
  static String ear(int index) => index % 180 < 90 ? 'Left' : 'Right';
  static bool isMasking(int index) => index >= 180;
  static String stimulus(int index) =>
      isMasking(index) ? 'Masking noise' : 'Pure tone';
  static String file(int index) => isMasking(index)
      ? 'noise_${frequency(index)}_nb.wav'
      : 'tone_${frequency(index)}.wav';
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
    'schemaVersion': 2,
    'includesMasking': includesMasking,
    'equipment': equipment,
    'mediaVolume': mediaVolume,
    'createdAt': createdAt,
    'name': name,
    'readings': readings.map((key, value) => MapEntry('$key', value)),
  };
  factory CalibrationRun.fromJson(Map<String, dynamic> json) => CalibrationRun(
    includesMasking: json['includesMasking'] == true,
    equipment: Map<String, String>.from(json['equipment'] as Map),
    mediaVolume: (json['mediaVolume'] as num).toDouble(),
    createdAt: json['createdAt'] as String,
    name: json['name'] as String? ?? '',
    readings: (json['readings'] as Map).map(
      (key, value) =>
          MapEntry(int.parse(key as String), (value as num).toDouble()),
    ),
  );
}
