import 'dart:math' as math;
import 'dart:typed_data';

import 'package:logixa_math/src/core/math_event.dart';
import 'package:logixa_math/src/core/math_trace.dart';

/// Small dense algorithms that every numeric application ends up writing
/// by hand: prime sieves, k-means, k-nearest neighbours, and an FFT.
///
/// All helpers operate on plain Dart lists, so they are usable from pure Dart
/// servers, CLIs, Flutter isolates, and tests.
class Numeric {
  Numeric._();

  /// Returns a bit-packed sieve of primes up to [limit] (inclusive).
  ///
  /// Uses `limit / 16` bytes instead of a 1-byte-per-number list — 16× smaller
  /// than `Numbers.sieveOfEratosthenes` for the same [limit].
  ///
  /// Example: `isPrimeBitset(1000)` marks 168 primes.
  static Uint8List primeBitset(int limit) {
    if (limit < 2) return Uint8List(0);
    final bits = Uint8List((limit >> 3) + 1);
    void mark(int n) => bits[n >> 3] |= 1 << (n & 7);
    bool isMarked(int n) => (bits[n >> 3] & (1 << (n & 7))) != 0;
    mark(0);
    mark(1);
    for (var p = 2; p * p <= limit; p++) {
      if (isMarked(p)) continue;
      for (var multiple = p * p; multiple <= limit; multiple += p) {
        mark(multiple);
      }
    }
    return bits;
  }

  /// Tests primality using a bit-packed sieve built once for [limit].
  static List<int> primesUpTo(int limit) {
    final bits = primeBitset(limit);
    return [
      for (var n = 2; n <= limit; n++)
        if ((bits[n >> 3] & (1 << (n & 7))) == 0) n,
    ];
  }

  /// Simple moving average with O(n) running sum.
  ///
  /// Returns `null` entries until the first full window is available.
  static List<double?> rollingMean(List<double> values, int window) {
    if (window <= 0) throw ArgumentError.value(window, 'window', 'must be > 0');
    if (values.isEmpty) return const [];
    final result = List<double?>.filled(values.length, null);
    var sum = 0.0;
    for (var i = 0; i < values.length; i++) {
      sum += values[i];
      if (i >= window) sum -= values[i - window];
      if (i >= window - 1) result[i] = sum / window;
    }
    return result;
  }

  /// Numerically stable standard deviation (Welford's one-pass algorithm).
  ///
  /// O(n) time and O(1) extra memory, unlike `Stats.stdDev` which makes two
  /// passes.
  static double welfordStdDev(Iterable<double> values) {
    var count = 0;
    var mean = 0.0;
    var m2 = 0.0;
    for (final x in values) {
      count++;
      final delta = x - mean;
      mean += delta / count;
      m2 += delta * (x - mean);
    }
    if (count < 2) return 0;
    return math.sqrt(m2 / count);
  }

  /// K-means++ style clustering on 1-D data.
  ///
  /// Returns the sorted centroids after at most [maxIterations] refinement
  /// steps. Deterministic for a given [seed].
  static List<double> kMeans1D(
    List<double> data,
    int k, {
    int maxIterations = 100,
    int seed = 42,
  }) {
    if (k <= 0) throw ArgumentError.value(k, 'k', 'must be > 0');
    if (data.isEmpty) return const [];
    if (k >= data.length) return [...data]..sort();
    final random = math.Random(seed);
    final centroids = <double>[data[random.nextInt(data.length)]];
    // k-means++ seeding: prefer far-away points.
    while (centroids.length < k) {
      var total = 0.0;
      final distances = List<double>.filled(data.length, 0);
      for (var i = 0; i < data.length; i++) {
        var best = double.infinity;
        for (final c in centroids) {
          final d = (data[i] - c) * (data[i] - c);
          if (d < best) best = d;
        }
        distances[i] = best;
        total += best;
      }
      var target = random.nextDouble() * total;
      var chosen = data.length - 1;
      for (var i = 0; i < data.length; i++) {
        target -= distances[i];
        if (target <= 0) {
          chosen = i;
          break;
        }
      }
      centroids.add(data[chosen]);
    }
    final sums = List<double>.filled(k, 0);
    final counts = List<int>.filled(k, 0);
    for (var iteration = 0; iteration < maxIterations; iteration++) {
      sums.fillRange(0, k, 0);
      counts.fillRange(0, k, 0);
      for (final x in data) {
        var bestIndex = 0;
        var bestDistance = double.infinity;
        for (var c = 0; c < k; c++) {
          final d = (x - centroids[c]).abs();
          if (d < bestDistance) {
            bestDistance = d;
            bestIndex = c;
          }
        }
        sums[bestIndex] += x;
        counts[bestIndex]++;
      }
      var moved = false;
      for (var c = 0; c < k; c++) {
        if (counts[c] == 0) continue;
        final next = sums[c] / counts[c];
        if ((next - centroids[c]).abs() > 1e-12) moved = true;
        centroids[c] = next;
      }
      if (!moved) break;
    }
    return centroids..sort();
  }

  /// Returns the indices of the [k] nearest neighbours of [query] in [points].
  ///
  /// Distances use squared Euclidean norm (cheap); ties keep the lower index.
  static List<int> kNearest(
    List<List<double>> points,
    List<double> query,
    int k,
  ) {
    if (k <= 0 || points.isEmpty) return const [];
    final scored = <(int, double)>[];
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      if (p.length != query.length) {
        throw ArgumentError(
          'Point $i has ${p.length} dimensions, expected ${query.length}.',
        );
      }
      var sum = 0.0;
      for (var d = 0; d < p.length; d++) {
        final delta = p[d] - query[d];
        sum += delta * delta;
      }
      scored.add((i, sum));
    }
    scored.sort((a, b) {
      final cmp = a.$2.compareTo(b.$2);
      return cmp != 0 ? cmp : a.$1.compareTo(b.$1);
    });
    return [for (final s in scored.take(k)) s.$1];
  }

  /// In-place iterative radix-2 Cooley–Tukey FFT.
  ///
  /// The length of [re] and [im] must be the same power of two (≥ 1).
  /// [re] and [im] are overwritten with the transform result.
  static void fftInPlace(Float64List re, Float64List im) {
    final n = re.length;
    if (n != im.length) {
      throw ArgumentError('re and im must have the same length.');
    }
    if (n == 0 || (n & (n - 1)) != 0) {
      throw ArgumentError('FFT length must be a power of two.');
    }
    // Bit-reversal permutation.
    for (var i = 1, j = 0; i < n; i++) {
      var bit = n >> 1;
      for (; j & bit != 0; bit >>= 1) {
        j ^= bit;
      }
      j ^= bit;
      if (i < j) {
        final tr = re[i];
        re[i] = re[j];
        re[j] = tr;
        final ti = im[i];
        im[i] = im[j];
        im[j] = ti;
      }
    }
    for (var len = 2; len <= n; len <<= 1) {
      final angle = -2 * math.pi / len;
      final wLenRe = math.cos(angle);
      final wLenIm = math.sin(angle);
      for (var i = 0; i < n; i += len) {
        var wRe = 1.0;
        var wIm = 0.0;
        for (var j = 0; j < len ~/ 2; j++) {
          final uRe = re[i + j];
          final uIm = im[i + j];
          final vRe = re[i + j + len ~/ 2] * wRe - im[i + j + len ~/ 2] * wIm;
          final vIm = re[i + j + len ~/ 2] * wIm + im[i + j + len ~/ 2] * wRe;
          re[i + j] = uRe + vRe;
          im[i + j] = uIm + vIm;
          re[i + j + len ~/ 2] = uRe - vRe;
          im[i + j + len ~/ 2] = uIm - vIm;
          final nextWRe = wRe * wLenRe - wIm * wLenIm;
          wIm = wRe * wLenIm + wIm * wLenRe;
          wRe = nextWRe;
        }
      }
    }
  }

  /// Convenience wrapper returning `(real, imag)` arrays for the FFT of
  /// [signal] (zero-padded to the next power of two if needed).
  static (Float64List, Float64List) fft(List<double> signal) {
    var n = 1;
    while (n < signal.length) {
      n <<= 1;
    }
    return lxTrace('LxMath.fft', () {
      return lxMeasureMathWithResult(
        LxMathOperation.fft,
        'LxMath.fft',
        () {
          final re = Float64List(n)..setRange(0, signal.length, signal);
          final im = Float64List(n);
          fftInPlace(re, im);
          return (re, im);
        },
        context: <String, Object?>{'n': n},
        onResult: (_, context) {
          context['signalLength'] = signal.length;
        },
      );
    }, args: <String, Object?>{'n': n});
  }

  /// Magnitude spectrum `sqrt(re² + im²)` of an FFT result.
  static List<double> magnitudes(Float64List re, Float64List im) => [
    for (var i = 0; i < re.length; i++)
      math.sqrt(re[i] * re[i] + im[i] * im[i]),
  ];

  /// Inverse FFT applied to the frequency-domain arrays `(re, im)`.
  static (Float64List, Float64List) ifft(Float64List re, Float64List im) {
    final n = re.length;
    final conj = Float64List(n);
    for (var i = 0; i < n; i++) {
      conj[i] = im[i] == 0 ? 0 : -im[i];
    }
    fftInPlace(re, conj);
    for (var i = 0; i < n; i++) {
      re[i] = re[i] / n;
      conj[i] = conj[i] / n;
    }
    return (re, conj);
  }
}
