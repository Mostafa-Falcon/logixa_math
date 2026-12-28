import 'dart:math';

import 'package:logixa_math/src/linalg/matrix.dart';
import 'package:logixa_math/src/linalg/vector.dart';
import 'package:logixa_math/src/stats/stats.dart';

/// Linear, polynomial regression and prediction error metrics.
class Regression {
  /// Simple linear regression `y = intercept + slope * x`.
  ///
  /// Returns `{intercept, slope, rSquared}`. Requires [x] and [y] to have the
  /// same non-empty length.
  static Map<String, double> simpleLinear(List<double> x, List<double> y) {
    if (x.isEmpty || x.length != y.length) {
      return {'intercept': 0.0, 'slope': 0.0, 'rSquared': 0.0};
    }
    final n = x.length;
    final mx = Stats.mean(x);
    final my = Stats.mean(y);
    var sxx = 0.0;
    var sxy = 0.0;
    var syy = 0.0;
    for (var i = 0; i < n; i++) {
      final dx = x[i] - mx;
      final dy = y[i] - my;
      sxx += dx * dx;
      sxy += dx * dy;
      syy += dy * dy;
    }
    final slope = sxx == 0 ? 0.0 : sxy / sxx;
    final intercept = my - slope * mx;
    final rSquared = sxx == 0 || syy == 0 ? 0.0 : (sxy * sxy) / (sxx * syy);
    return {'intercept': intercept, 'slope': slope, 'rSquared': rSquared};
  }

  /// Predicts `y` for [x] using [model] returned by [simpleLinear].
  static double predict(Map<String, double> model, double x) =>
      model['intercept']! + model['slope']! * x;

  /// Fits a least-squares polynomial of [degree] (`c_0 + c_1*x + ... + c_d*x^d`).
  ///
  /// Returns the coefficient list `[c_0, c_1, ..., c_d]`, or an empty list if
  /// the inputs are invalid or the normal-equation matrix is singular.
  static List<double> polynomial(List<double> x, List<double> y, int degree) {
    if (degree < 0 || x.isEmpty || x.length != y.length) return const [];
    final m = degree + 1;
    final normalRows = List<List<double>>.generate(
      m,
      (_) => List<double>.filled(m, 0),
    );
    final rhs = List<double>.filled(m, 0);

    for (var row = 0; row < m; row++) {
      for (var col = 0; col < m; col++) {
        var sumPow = 0.0;
        for (final xi in x) {
          sumPow += pow(xi, row + col).toDouble();
        }
        normalRows[row][col] = sumPow;
      }
      var sumY = 0.0;
      for (var i = 0; i < x.length; i++) {
        sumY += y[i] * pow(x[i], row).toDouble();
      }
      rhs[row] = sumY;
    }

    final solution = Matrix.fromRows(normalRows).solve(Vector(rhs));
    return solution == null ? const [] : solution.values;
  }

  /// Evaluates a polynomial defined by [coefficients] (`[c_0, c_1, ...]`) at [x]
  /// using Horner's method.
  static double predictPolynomial(List<double> coefficients, double x) {
    var result = 0.0;
    for (var i = coefficients.length - 1; i >= 0; i--) {
      result = result * x + coefficients[i];
    }
    return result;
  }

  /// Mean Absolute Error (MAE) between [actual] and [predicted] values.
  static double mae(List<double> actual, List<double> predicted) {
    if (actual.isEmpty || actual.length != predicted.length) return 0;
    var sum = 0.0;
    for (var i = 0; i < actual.length; i++) {
      sum += (actual[i] - predicted[i]).abs();
    }
    return sum / actual.length;
  }

  /// Mean Squared Error (MSE) between [actual] and [predicted] values.
  static double mse(List<double> actual, List<double> predicted) {
    if (actual.isEmpty || actual.length != predicted.length) return 0;
    var sum = 0.0;
    for (var i = 0; i < actual.length; i++) {
      final diff = actual[i] - predicted[i];
      sum += diff * diff;
    }
    return sum / actual.length;
  }

  /// Root Mean Squared Error (RMSE) between [actual] and [predicted] values.
  static double rmse(List<double> actual, List<double> predicted) =>
      sqrt(mse(actual, predicted));
}
