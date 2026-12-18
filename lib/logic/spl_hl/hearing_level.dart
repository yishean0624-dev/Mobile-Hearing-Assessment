/// Project means in dB SPL. Both ears currently use the same preliminary
/// reference. Missing frequencies have no conversion, even for imported data.
class HearingLevel {
  const HearingLevel.defaults() : _left = _means, _right = _means;

  HearingLevel({
    required Map<int, double> left,
    required Map<int, double> right,
  }) : _left = _validate(left),
       _right = _validate(right);

  final Map<int, double> _left;
  final Map<int, double> _right;

  static Map<int, double> _validate(Map<int, double> values) {
    if (values.length != _means.length ||
        _means.keys.any((hz) => values[hz]?.isFinite != true)) {
      throw const FormatException('Invalid reference table');
    }
    return Map.unmodifiable(values);
  }

  static Iterable<int> get frequencies => _means.keys;

  static const _means = <int, double>{
    500: 18.40,
    1000: 13.36,
    2000: 16.72,
    3000: 17.12,
    4000: 16.24,
    6000: 19.52,
    8000: 18.48,
  };

  double? reference(int frequency, String ear) => switch (ear) {
    'Left' => _left[frequency],
    'Right' => _right[frequency],
    _ => null,
  };

  /// Subtract only from a measured sound pressure level, never an app gain.
  double? fromSpl(double spl, int frequency, String ear) {
    final zero = reference(frequency, ear);
    if (!spl.isFinite || zero == null) return null;
    return spl - zero;
  }
}
