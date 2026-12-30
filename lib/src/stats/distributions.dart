import 'dart:math';

/// Probability distribution functions (Normal, Poisson, Binomial, Exponential, Uniform).
class Distributions {
  /// Error function approximation (Abramowitz & Stegun 7.1.26).
  static double erf(double x) {
    final sign = x < 0 ? -1.0 : 1.0;
    final absX = x.abs();
    const a1 = 0.254829592;
    const a2 = -0.284496736;
    const a3 = 1.421413741;
    const a4 = -1.453152027;
    const a5 = 1.061405429;
    const p = 0.3275911;
    final t = 1.0 / (1.0 + p * absX);
    final y =
        1.0 -
        (((((a5 * t + a4) * t) + a3) * t + a2) * t + a1) *
            t *
            exp(-absX * absX);
    return sign * y;
  }

  /// Student-t probability density function at [t] with [df] degrees of freedom.
  static double studentTPdf(double t, double df) {
    if (!df.isFinite || df <= 0) {
      throw ArgumentError.value(df, 'df', 'must be finite and > 0');
    }
    final coefficient =
        exp(_logGamma((df + 1) / 2) - _logGamma(df / 2)) / sqrt(df * pi);
    return coefficient * pow(1 + (t * t) / df, -(df + 1) / 2);
  }

  /// Gamma probability density function at [x] for shape [shape] and [scale].
  ///
  /// Handles the `x == 0` boundary explicitly instead of evaluating
  /// `(shape - 1) * log(0)`:
  /// * `shape < 1` → `+Infinity` (density diverges at the origin),
  /// * `shape == 1` → `1 / scale` (the exponential density at zero),
  /// * `shape > 1` → `0`.
  static double gammaPdf(double x, double shape, double scale) {
    if (shape <= 0 || !shape.isFinite) {
      throw ArgumentError.value(shape, 'shape', 'must be finite and > 0');
    }
    if (scale <= 0 || !scale.isFinite) {
      throw ArgumentError.value(scale, 'scale', 'must be finite and > 0');
    }
    if (x < 0) return 0;
    if (x == 0) {
      if (shape < 1) return double.infinity;
      if (shape == 1) return 1 / scale;
      return 0;
    }
    final k = shape;
    final theta = scale;
    final exponent =
        (k - 1) * log(x) - x / theta - k * log(theta) - _logGamma(k);
    return exp(exponent);
  }

  /// Chi-squared probability density function at [x] with [df] degrees of
  /// freedom (a Gamma(df/2, 2) distribution).
  static double chiSquarePdf(double x, double df) => gammaPdf(x, df / 2, 2);

  /// Log-gamma function `ln Γ(x)` (Lanczos approximation, g = 7).
  static double logGamma(double x) => _logGamma(x);

  static double _logGamma(double x) {
    const coefficients = <double>[
      0.99999999999980993,
      676.5203681218851,
      -1259.1392167224028,
      771.32342877765313,
      -176.61502916214059,
      12.507343278686905,
      -0.13857109526572012,
      9.9843695780195716e-6,
      1.5056327351493116e-7,
    ];
    if (x < 0.5) {
      // Reflection formula: Γ(x)Γ(1-x) = π / sin(πx)
      return log(pi / sin(pi * x)) - _logGamma(1 - x);
    }
    final z = x - 1;
    var a = coefficients[0];
    final t = z + 7.5;
    for (var i = 1; i < coefficients.length; i++) {
      a += coefficients[i] / (z + i);
    }
    return 0.5 * log(2 * pi) + (z + 0.5) * log(t) - t + log(a);
  }

  /// Standard normal probability density function (PDF) at [x].
  static double normalPdf(double x) => exp(-0.5 * x * x) / sqrt(2 * pi);

  /// General normal PDF at [x] with [mean] and [stdDev].
  static double normalPdfWith(double x, double mean, double stdDev) {
    if (stdDev <= 0) return 0;
    final z = (x - mean) / stdDev;
    return normalPdf(z) / stdDev;
  }

  /// Standard normal cumulative distribution function (CDF) at [x].
  static double normalCdf(double x) => 0.5 * (1 + erf(x / sqrt(2)));

  /// General normal CDF at [x] with [mean] and [stdDev].
  static double normalCdfWith(double x, double mean, double stdDev) {
    if (stdDev <= 0) return x < mean ? 0 : 1;
    return normalCdf((x - mean) / stdDev);
  }

  /// Inverse standard normal CDF (probit function) using Acklam's approximation.
  ///
  /// Given probability [p] in `(0, 1)`, returns `z` such that `normalCdf(z) ≈ p`
  /// (accurate to ~1.15e-9). Throws [ArgumentError] if [p] is not finite or is
  /// outside `[0, 1]`.
  static double normalInvCdf(double p) {
    if (!p.isFinite || p < 0 || p > 1) {
      throw ArgumentError.value(
        p,
        'p',
        'Probability must be finite and in [0, 1].',
      );
    }
    if (p == 0) return double.negativeInfinity;
    if (p == 1) return double.infinity;
    if (p == 0.5) return 0;

    const a = [
      -39.69683028665376,
      220.9460984245205,
      -275.9285104469687,
      138.3577518672690,
      -30.66479806614716,
      2.506628277459239,
    ];
    const b = [
      -54.47609879822406,
      161.5858368580409,
      -155.6989798598866,
      66.80131188771972,
      -13.28068155288572,
    ];
    const c = [
      -0.007784894002430293,
      -0.3223964580411365,
      -2.400758277161838,
      -2.549732539343734,
      4.374664141464968,
      2.938163982698783,
    ];
    const d = [
      0.007784695709041462,
      0.3224671290700398,
      2.445134137142996,
      3.754408661907416,
    ];

    const pLow = 0.02425;
    const pHigh = 1 - pLow;

    if (p < pLow) {
      final q = sqrt(-2 * log(p));
      return (((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q +
              c[5]) /
          ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1);
    }
    if (p <= pHigh) {
      final q = p - 0.5;
      final r = q * q;
      return (((((a[0] * r + a[1]) * r + a[2]) * r + a[3]) * r + a[4]) * r +
              a[5]) *
          q /
          (((((b[0] * r + b[1]) * r + b[2]) * r + b[3]) * r + b[4]) * r + 1);
    }
    final q = sqrt(-2 * log(1 - p));
    return -(((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q +
            c[5]) /
        ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1);
  }

  /// Z-score of [value] given [mean] and [stdDev]. Returns `0` if [stdDev] is `0`.
  static double zScore(double value, double mean, double stdDev) =>
      stdDev == 0 ? 0 : (value - mean) / stdDev;

  /// Poisson PMF: `P(X = k)` with rate [lambda] (computed in log-space to avoid overflow).
  static double poissonPmf(int k, double lambda) {
    if (k < 0 || lambda < 0) return 0;
    if (lambda == 0) return k == 0 ? 1.0 : 0.0;
    return exp(-lambda + k * log(lambda) - _logFactorial(k));
  }

  /// Poisson CDF: `P(X <= k)` with rate [lambda].
  static double poissonCdf(int k, double lambda) {
    if (k < 0 || lambda < 0) return 0;
    var total = 0.0;
    for (var i = 0; i <= k; i++) {
      total += poissonPmf(i, lambda);
    }
    return total.clamp(0.0, 1.0);
  }

  /// Binomial PMF: `P(X = k)` with [n] trials and success probability [p]
  /// (computed in log-space to avoid overflow for large [n]).
  ///
  /// Returns `0` when [k] is outside `[0, n]` or [p] is outside `[0, 1]`
  /// (including `NaN`).
  static double binomialPmf(int k, int n, double p) {
    if (k < 0 || k > n || p.isNaN || p < 0 || p > 1) return 0;
    if (p == 0) return k == 0 ? 1.0 : 0.0;
    if (p == 1) return k == n ? 1.0 : 0.0;
    final logChoose =
        _logFactorial(n) - _logFactorial(k) - _logFactorial(n - k);
    return exp(logChoose + k * log(p) + (n - k) * log(1 - p));
  }

  /// Binomial CDF: `P(X <= k)` with [n] trials and success probability [p].
  static double binomialCdf(int k, int n, double p) {
    if (k < 0) return 0;
    if (k >= n) return 1;
    var total = 0.0;
    for (var i = 0; i <= k; i++) {
      total += binomialPmf(i, n, p);
    }
    return total.clamp(0.0, 1.0);
  }

  /// Exponential distribution PDF at [x] with rate parameter [lambda] > 0.
  ///
  /// Returns `0` for `x < 0` or non-positive [lambda]; returns `NaN` for a
  /// `NaN` argument so non-finite input is never silently accepted.
  static double exponentialPdf(double x, double lambda) {
    if (x.isNaN || lambda.isNaN) return double.nan;
    if (lambda <= 0 || x < 0) return 0;
    return lambda * exp(-lambda * x);
  }

  /// Exponential distribution CDF at [x] with rate parameter [lambda] > 0.
  static double exponentialCdf(double x, double lambda) {
    if (x.isNaN || lambda.isNaN) return double.nan;
    if (lambda <= 0 || x < 0) return 0;
    return 1 - exp(-lambda * x);
  }

  /// Continuous uniform distribution PDF on `[a, b]`.
  ///
  /// Returns `0` when the interval is invalid (`b <= a`) or [x] lies outside
  /// `[a, b]`.
  static double uniformPdf(double x, double a, double b) {
    if (x.isNaN || a.isNaN || b.isNaN || b <= a || x < a || x > b) return 0;
    return 1 / (b - a);
  }

  /// Continuous uniform distribution CDF on `[a, b]`.
  static double uniformCdf(double x, double a, double b) {
    if (x.isNaN || a.isNaN || b.isNaN || b <= a) return 0;
    if (x < a) return 0;
    if (x >= b) return 1;
    return (x - a) / (b - a);
  }

  /// Factorial helper for non-negative [n].
  static int factorial(int n) {
    if (n < 0) return 0;
    var result = 1;
    for (var i = 2; i <= n; i++) {
      result *= i;
    }
    return result;
  }

  static double _logFactorial(int n) {
    var sum = 0.0;
    for (var i = 2; i <= n; i++) {
      sum += log(i);
    }
    return sum;
  }
}
