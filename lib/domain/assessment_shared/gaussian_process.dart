import 'dart:math';

import 'package:mobile_hearing_app/domain/assessment_shared/matrix.dart';

class GaussianProcess {
  /// Radial Basis Function (RBF) kernel to measure similarity between two frequencies.
  /// A length scale of 1000.0 is used to smooth predictions across the audiometric range.
  double kernel(double x1, double x2) =>
      exp(-pow(x1 - x2, 2) / (2 * pow(1000.0, 2)));

  /// Calculates the predictive variance (uncertainty) for an untested candidate frequency.
  /// The algorithm prioritizes testing frequencies with the highest uncertainty,
  /// minimizing the total number of test presentations required.
  double calculateUncertainty(double cand, List<double> tested) {
    if (tested.isEmpty) return 1.0;
    int n = tested.length;
    Matrix K = Matrix(n, n);
    for (int i = 0; i < n; i++) {
      for (int j = 0; j < n; j++) K.data[i][j] = kernel(tested[i], tested[j]);
    }
    // Add small noise (0.01) to the diagonal for numerical stability before inversion
    Matrix K_inv = K.addScalar(0.01).inverse();
    Matrix k_star = Matrix(n, 1);
    for (int i = 0; i < n; i++) k_star.data[i][0] = kernel(tested[i], cand);
    return 1.0 - k_star.transpose().dot(K_inv).dot(k_star).data[0][0];
  }
}
