/// Historical offsets on the app's unitless 0–1 scale.
const relativeLevelOffsets = <String, double>{
  '500': 0.12,
  '1000': 0.15,
  '2000': 0.12,
  '3000': 0.14,
  '4000': 0.16,
  '6000': 0.18,
  '8000': 0.20,
};

/// A relative app score is independent of any historical classification.
int? assessmentScore(Map<String, dynamic> record) {
  final value = record['score'];
  if (value is! num || !value.isFinite || value < 0 || value > 100) return null;
  return value.toInt();
}

String assessmentScoreLabel(Map<String, dynamic> record) {
  final value = assessmentScore(record);
  if (value == null) return 'Score unavailable';
  return record['type'] == 'fs_test'
      ? 'Score: $value'
      : 'Relative score: $value';
}
