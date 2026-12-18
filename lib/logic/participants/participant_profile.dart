import 'dart:math';

enum ParticipantGender {
  male('Male'),
  female('Female'),
  other('Other');

  const ParticipantGender(this.label);
  final String label;
}

/// Immutable demographics copied into a result at assessment time.
class ParticipantProfile {
  static const maxAge = 130;
  static const schemaVersion = 1;

  factory ParticipantProfile({
    required String id,
    required String name,
    required ParticipantGender gender,
    required int age,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    final trimmedName = name.trim();
    if (id.isEmpty || trimmedName.isEmpty) {
      throw ArgumentError(
        'A participant ID and a non-empty name are required.',
      );
    }
    if (age < 0 || age > maxAge) {
      throw ArgumentError('Age must be between 0 and $maxAge years.');
    }
    return ParticipantProfile._(
      id,
      trimmedName,
      gender,
      age,
      createdAt,
      updatedAt,
    );
  }

  const ParticipantProfile._(
    this.id,
    this.name,
    this.gender,
    this.age,
    this.createdAt,
    this.updatedAt,
  );
  final DateTime? createdAt;
  final DateTime? updatedAt;

  final String id;
  String get shortId =>
      id.length <= 6 ? 'ID $id' : 'ID ending ${id.substring(id.length - 6)}';
  final String name;
  final ParticipantGender gender;
  final int age;

  static String newId() {
    final random = Random.secure();
    return 'p_${List.generate(12, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'id': id,
    'name': name,
    'gender': gender.name,
    'age': age,
    if (createdAt != null) 'createdAt': createdAt!.toUtc().toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toUtc().toIso8601String(),
  };

  factory ParticipantProfile.fromJson(Map<String, dynamic> json) {
    if (json['schemaVersion'] != schemaVersion ||
        json['id'] is! String ||
        json['name'] is! String ||
        json['gender'] is! String ||
        json['age'] is! int) {
      throw const FormatException('Invalid participant details.');
    }
    try {
      return ParticipantProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        gender: ParticipantGender.values.byName(json['gender'] as String),
        age: json['age'] as int,
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
        updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      );
    } on ArgumentError {
      throw const FormatException('Invalid participant details.');
    }
  }

  static ParticipantProfile? fromResult(Map<String, dynamic> result) {
    final raw = result['participant'];
    if (raw is! Map) return null;
    try {
      return ParticipantProfile.fromJson(Map<String, dynamic>.from(raw));
    } on Object {
      return null;
    }
  }
}
