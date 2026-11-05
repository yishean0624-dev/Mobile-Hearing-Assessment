class Matrix {
  List<List<double>> data;
  int rows, cols;

  Matrix(this.rows, this.cols)
    : data = List.generate(rows, (_) => List.filled(cols, 0.0));

  Matrix dot(Matrix other) {
    var res = Matrix(rows, other.cols);
    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < other.cols; j++) {
        for (int k = 0; k < cols; k++) {
          res.data[i][j] += data[i][k] * other.data[k][j];
        }
      }
    }
    return res;
  }

  Matrix transpose() {
    var res = Matrix(cols, rows);
    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < cols; j++) res.data[j][i] = data[i][j];
    }
    return res;
  }

  Matrix addScalar(double s) {
    var res = Matrix(rows, cols);
    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < cols; j++) {
        res.data[i][j] = data[i][j] + (i == j ? s : 0);
      }
    }
    return res;
  }

  /// Computes the inverse of the matrix using Gauss-Jordan elimination.
  /// Essential for calculating the covariance matrix inverse in GP.
  Matrix inverse() {
    int n = rows;
    Matrix aug = Matrix(n, 2 * n);
    for (int i = 0; i < n; i++) {
      for (int j = 0; j < n; j++) aug.data[i][j] = data[i][j];
      aug.data[i][i + n] = 1.0;
    }
    for (int i = 0; i < n; i++) {
      double p = aug.data[i][i];
      for (int j = 0; j < 2 * n; j++) aug.data[i][j] /= p;
      for (int k = 0; k < n; k++) {
        if (k != i) {
          double f = aug.data[k][i];
          for (int j = 0; j < 2 * n; j++) aug.data[k][j] -= f * aug.data[i][j];
        }
      }
    }
    Matrix inv = Matrix(n, n);
    for (int i = 0; i < n; i++) {
      for (int j = 0; j < n; j++) inv.data[i][j] = aug.data[i][j + n];
    }
    return inv;
  }
}
