import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_hearing_app/features/pta/domain/gaussian_process.dart';
import 'package:mobile_hearing_app/features/pta/domain/matrix.dart';

void main() {
  final gp = GaussianProcess();

  test('untested pool retains unit prior uncertainty', () {
    expect(gp.calculateUncertainty(1000, []), 1.0);
  });

  test('existing RBF kernel has a 1000 Hz length scale', () {
    expect(gp.kernel(1000, 1000), 1.0);
    expect(gp.kernel(1000, 2000), closeTo(exp(-0.5), 1e-12));
    expect(gp.kernel(2000, 1000), gp.kernel(1000, 2000));
  });

  test('single observed frequency retains legacy 0.01 regularization', () {
    expect(gp.calculateUncertainty(1000, [1000]), closeTo(1 - 1 / 1.01, 1e-12));
    expect(
      gp.calculateUncertainty(2000, [1000]),
      closeTo(1 - exp(-1) / 1.01, 1e-12),
    );
  });

  test('first legacy active-learning choice after 1000 Hz is 8000 Hz', () {
    final candidates = [
      250.0,
      500.0,
      1500.0,
      2000.0,
      3000.0,
      4000.0,
      6000.0,
      8000.0,
    ];
    var best = candidates.first;
    var maximum = -1.0;
    for (final candidate in candidates) {
      final uncertainty = gp.calculateUncertainty(candidate, [1000]);
      if (uncertainty > maximum) {
        maximum = uncertainty;
        best = candidate;
      }
    }
    expect(best, 8000.0);
  });

  test('legacy matrix inverse reproduces a nonsingular reference', () {
    final matrix = Matrix(2, 2)
      ..data = [
        [4, 7],
        [2, 6],
      ];
    final inverse = matrix.inverse();
    expect(inverse.data[0][0], closeTo(0.6, 1e-12));
    expect(inverse.data[0][1], closeTo(-0.7, 1e-12));
    expect(inverse.data[1][0], closeTo(-0.2, 1e-12));
    expect(inverse.data[1][1], closeTo(0.4, 1e-12));
  });
}
