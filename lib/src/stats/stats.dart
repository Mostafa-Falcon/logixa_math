import 'dart:math';

/// Descriptive statistics, time-series smoothing, and correlation helpers.
class Stats {
  /// Arithmetic mean. Returns `0` for an empty list.
  static double mean(List<double> data) =>
      data.isEmpty ? 0 : data.reduce((a, b) => a + b) / data.length;

  /// Weighted arithmetic mean. Returns `0` if empty, mismatched, or weight sum <= 0.
  static double weightedMean(List<double> values, List<double> weights) {
    if (values.isEmpty || values.length != weights.length) return 0;
    var weightedSum = 0.0;
    var weightSum = 0.0;
    for (var i = 0; i < values.length; i++) {
      weightedSum += values[i] * weights[i];
      weightSum += weights[i];
    }
    return weightSum == 0 ? 0 : weightedSum / weightSum;
  }

  /// Geometric mean `(prod(x_i))^(1/n)` using log-sum for numerical stability.
  ///
  /// Returns `0` for empty lists or if any element is `<= 0`.
  static double geometricMean(List<double> data) {
    if (data.isEmpty) return 0;
    var logSum = 0.0;
    for (final x in data) {
      if (x <= 0) return 0;
      logSum += log(x);
    }
    return exp(logSum / data.length);
  }

  /// Harmonic mean `n / sum(1 / x_i)`.
  ///
  /// Returns `0` for empty lists or if any element is `0`.
  static double harmonicMean(List<double> data) {
    if (data.isEmpty) return 0;
    var invSum = 0.0;
    for (final x in data) {
      if (x == 0) return 0;
      invSum += 1 / x;
    }
    return invSum == 0 ? 0 : data.length / invSum;
  }

  /// Median. Returns `0` for an empty list.
  static double median(List<double> data) {
    if (data.isEmpty) return 0;
    final s = List<double>.from(data)..sort();
    final mid = s.length ~/ 2;
    return s.length.isOdd ? s[mid] : (s[mid - 1] + s[mid]) / 2;
  }

  /// Mode (most frequent value). Returns `0` for empty; ties return the smallest.
  static double mode(List<double> data) {
    if (data.isEmpty) return 0;
    final counts = <double, int>{};
    for (final x in data) {
      counts[x] = (counts[x] ?? 0) + 1;
    }
    var best = data.first;
    var bestCount = 0;
    for (final entry in counts.entries) {
      if (entry.value > bestCount ||
          (entry.value == bestCount && entry.key < best)) {
        best = entry.key;
        bestCount = entry.value;
      }
    }
    return best;
  }

  /// Population variance. Returns `0` for an empty list.
  static double variance(List<double> data) {
    if (data.isEmpty) return 0;
    final m = mean(data);
    return data.map((x) => pow(x - m, 2)).reduce((a, b) => a + b) / data.length;
  }

  /// Sample variance (`n - 1` denominator). Returns `0` for `< 2` elements.
  static double sampleVariance(List<double> data) {
    if (data.length < 2) return 0;
    final m = mean(data);
    return data.map((x) => pow(x - m, 2)).reduce((a, b) => a + b) /
        (data.length - 1);
  }

  /// Population standard deviation.
  static double stdDev(List<double> data) => sqrt(variance(data));

  /// Sample standard deviation.
  static double sampleStdDev(List<double> data) => sqrt(sampleVariance(data));

  /// Standard error of the mean (`sampleStdDev / sqrt(n)`).
  static double standardError(List<double> data) =>
      data.length < 2 ? 0 : sampleStdDev(data) / sqrt(data.length);

  /// Coefficient of variation (`stdDev / mean`). Returns `0` if mean is `0`.
  static double coefficientOfVariation(List<double> data) {
    final m = mean(data);
    return m == 0 ? 0 : stdDev(data) / m.abs();
  }

  /// Median absolute deviation `median(|x_i - median(x)|)`.
  static double medianAbsoluteDeviation(List<double> data) {
    if (data.isEmpty) return 0;
    final med = median(data);
    final deviations = [for (final x in data) (x - med).abs()];
    return median(deviations);
  }

  /// Standardized Z-scores `(x_i - mean) / stdDev` for every element in [data].
  static List<double> zScores(List<double> data) {
    if (data.isEmpty) return const [];
    final m = mean(data);
    final s = stdDev(data);
    if (s == 0) return List<double>.filled(data.length, 0);
    return [for (final x in data) (x - m) / s];
  }

  /// Minimum value. Returns `0` for an empty list.
  static double min(List<double> data) =>
      data.isEmpty ? 0 : data.reduce((a, b) => a < b ? a : b);

  /// Maximum value. Returns `0` for an empty list.
  static double max(List<double> data) =>
      data.isEmpty ? 0 : data.reduce((a, b) => a > b ? a : b);

  /// Range (`max - min`). Returns `0` for an empty list.
  static double range(List<double> data) =>
      data.isEmpty ? 0 : max(data) - min(data);

  /// Sum of [data]. Returns `0` for an empty list.
  static double sum(List<double> data) =>
      data.isEmpty ? 0 : data.reduce((a, b) => a + b);

  /// [p]-th percentile (`0..100`) using nearest-rank method.
  static double percentile(List<double> data, double p) {
    if (data.isEmpty) return 0;
    if (p <= 0) return min(data);
    if (p >= 100) return max(data);
    final s = List<double>.from(data)..sort();
    final rank = (p / 100 * s.length).ceil();
    return s[clampInt(rank, 1, s.length) - 1];
  }

  /// [p]-th percentile (`0..100`) using linear interpolation (R-7 / Excel method).
  static double percentileLinear(List<double> data, double p) {
    if (data.isEmpty) return 0;
    if (p <= 0) return min(data);
    if (p >= 100) return max(data);
    final s = List<double>.from(data)..sort();
    final pos = (p / 100) * (s.length - 1);
    final lo = pos.floor();
    final hi = pos.ceil();
    if (lo == hi) return s[lo];
    final frac = pos - lo;
    return s[lo] + (s[hi] - s[lo]) * frac;
  }

  /// [q]-th quantile (`0..1`) using nearest-rank method.
  static double quantile(List<double> data, double q) =>
      percentile(data, q * 100);

  /// Interquartile range (`Q3 - Q1`).
  static double iqr(List<double> data) =>
      quantile(data, 0.75) - quantile(data, 0.25);

  /// Identifies outliers falling outside `[Q1 - factor*IQR, Q3 + factor*IQR]`.
  static List<double> outliersIqr(List<double> data, {double factor = 1.5}) {
    if (data.length < 4) return const [];
    final q1 = percentileLinear(data, 25);
    final q3 = percentileLinear(data, 75);
    final iqrValue = q3 - q1;
    final lower = q1 - factor * iqrValue;
    final upper = q3 + factor * iqrValue;
    return [
      for (final x in data)
        if (x < lower || x > upper) x,
    ];
  }

  /// Skewness (Pearson's moment coefficient). Returns `0` for `< 3` elements.
  static double skewness(List<double> data) {
    if (data.length < 3) return 0;
    final m = mean(data);
    final s = stdDev(data);
    if (s == 0) return 0;
    final n = data.length;
    final m3 = data.map((x) => pow(x - m, 3)).reduce((a, b) => a + b) / n;
    return m3 / pow(s, 3);
  }

  /// Excess kurtosis. Returns `0` for `< 4` elements.
  static double kurtosis(List<double> data) {
    if (data.length < 4) return 0;
    final m = mean(data);
    final s = stdDev(data);
    if (s == 0) return 0;
    final n = data.length;
    final m4 = data.map((x) => pow(x - m, 4)).reduce((a, b) => a + b) / n;
    return m4 / pow(s, 4) - 3;
  }

  /// Population covariance between [x] and [y]. Returns `0` if empty or mismatched.
  static double covariance(List<double> x, List<double> y) {
    if (x.isEmpty || x.length != y.length) return 0;
    final mx = mean(x);
    final my = mean(y);
    var total = 0.0;
    for (var i = 0; i < x.length; i++) {
      total += (x[i] - mx) * (y[i] - my);
    }
    return total / x.length;
  }

  /// Pearson correlation coefficient between [x] and [y]. Returns `0` if undefined.
  static double correlation(List<double> x, List<double> y) {
    if (x.isEmpty || x.length != y.length) return 0;
    final sx = stdDev(x);
    final sy = stdDev(y);
    if (sx == 0 || sy == 0) return 0;
    return covariance(x, y) / (sx * sy);
  }

  /// Spearman rank correlation coefficient between [x] and [y].
  static double spearmanCorrelation(List<double> x, List<double> y) {
    if (x.length < 2 || x.length != y.length) return 0;
    return correlation(_ranks(x), _ranks(y));
  }

  /// Simple moving average (SMA) over [window] periods.
  ///
  /// Returns a list of length `data.length - window + 1` (or empty if invalid).
  static List<double> movingAverage(List<double> data, int window) {
    if (window <= 0 || window > data.length) return const [];
    var windowSum = 0.0;
    for (var i = 0; i < window; i++) {
      windowSum += data[i];
    }
    final result = <double>[windowSum / window];
    for (var i = window; i < data.length; i++) {
      windowSum += data[i] - data[i - window];
      result.add(windowSum / window);
    }
    return result;
  }

  /// Exponential moving average (EMA) with smoothing factor [alpha] in `(0, 1]`.
  static List<double> exponentialMovingAverage(
    List<double> data,
    double alpha,
  ) {
    if (data.isEmpty) return const [];
    if (alpha <= 0 || alpha > 1) {
      throw ArgumentError.value(alpha, 'alpha', 'Must be in (0, 1].');
    }
    final result = <double>[data.first];
    for (var i = 1; i < data.length; i++) {
      result.add(alpha * data[i] + (1 - alpha) * result[i - 1]);
    }
    return result;
  }

  static List<double> _ranks(List<double> data) {
    final indexed = [
      for (var i = 0; i < data.length; i++) (index: i, value: data[i]),
    ]..sort((a, b) => a.value.compareTo(b.value));

    final ranks = List<double>.filled(data.length, 0);
    var i = 0;
    while (i < indexed.length) {
      var j = i + 1;
      while (j < indexed.length && indexed[j].value == indexed[i].value) {
        j++;
      }
      // Assign average 1-based rank for tied values.
      final avgRank = (i + 1 + j) / 2.0;
      for (var k = i; k < j; k++) {
        ranks[indexed[k].index] = avgRank;
      }
      i = j;
    }
    return ranks;
  }

  /// Clamps integer [v] to inclusive range `[min]..[max]`.
  static int clampInt(int v, int min, int max) =>
      v < min ? min : (v > max ? max : v);
}
