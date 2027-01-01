import 'dart:async';

import 'package:logixa_math/src/core/lx_isolate_io.dart'
    if (dart.library.js_interop) 'package:logixa_math/src/core/lx_isolate_web.dart'
    as isolate_runner;
import 'package:logixa_math/src/core/math_event.dart';
import 'package:logixa_math/src/core/numeric.dart';
import 'package:logixa_math/src/linalg/matrix.dart';
import 'package:logixa_math/src/linalg/vector.dart';

/// Minimum problem size below which the isolate helpers run inline.
///
/// Spawning an isolate costs roughly a millisecond and a few hundred
/// kilobytes, which is more than the computation itself for small inputs.
/// Sizes below these thresholds therefore execute synchronously on the
/// calling isolate, keeping micro-benchmarks and unit tests fast while still
/// exposing a single `Future`-based API.
const int kLxMathIsolateMinMatrixSize = 64;

/// Minimum FFT length below which [LxMathAsync.fft] runs inline.
///
/// Signals shorter than this are cheaper to transform on the calling isolate
/// than to ship across an isolate boundary.
const int kLxMathIsolateMinFftLength = 2048;

/// Runs a heavy synchronous computation on a background isolate.
///
/// [computation] must be a top-level or static function and [message] must
/// be sendable (primitives, lists, maps, typed data, records). The returned
/// future completes with the result, or with the error thrown by
/// [computation] when it fails.
///
/// On the web there is no `dart:isolate`, so [computation] runs inline on the
/// main event loop (the returned `Future` still resolves asynchronously).
///
/// Prefer the typed helpers in [LxMathAsync] when one of them matches your
/// operation — they handle serialization and telemetry for you.
Future<R> lxCompute<R>(
  FutureOr<R> Function(Object? message) computation,
  Object? message,
) => isolate_runner.lxRunOnBackground(computation, message);

/// Asynchronous, isolate-friendly entry points for the heaviest operations
/// in `logixa_math`.
///
/// Every method returns a `Future` and offloads the work to a background
/// isolate once the problem exceeds a size threshold, so a Flutter UI thread
/// never blocks on a large matrix multiply, linear solve or FFT. Below the
/// threshold the work runs inline, which keeps small inputs cheap and makes
/// the helpers deterministic in tests.
///
/// The helpers preserve the exact semantics of their synchronous
/// counterparts: `solve` still returns `null` for a singular matrix, and the
/// same [ArgumentError] / [StateError] types are thrown for invalid input.
/// Telemetry events (`LxMathTelemetry`) are emitted for the operation as
/// usual, carrying the real elapsed time of the computation.
abstract final class LxMathAsync {
  /// Multiplies [a] by [b] on a background isolate when the result is large.
  ///
  /// Equivalent to `a * b`, but non-blocking for big matrices. The result is
  /// returned as a [Matrix] identical to the synchronous product.
  static Future<Matrix> matrixMultiply(Matrix a, Matrix b) async {
    if (a.cols != b.rows) {
      throw ArgumentError(
        'Incompatible dimensions for multiplication: '
        '(${a.rows}x${a.cols}) * (${b.rows}x${b.cols}).',
      );
    }
    final work = a.rows * a.cols * b.cols;
    const threshold =
        kLxMathIsolateMinMatrixSize *
        kLxMathIsolateMinMatrixSize *
        kLxMathIsolateMinMatrixSize;
    if (work < threshold) {
      return a * b;
    }
    final result = await isolate_runner.lxRunOnBackground(
      (_) => _matrixMultiplyIsolate(a.toRows(), b.toRows()),
      null,
    );
    return Matrix.fromRows(result);
  }

  /// Solves `A * x = b` on a background isolate when `A` is large.
  ///
  /// Returns `null` when [a] is singular, exactly like [Matrix.solve].
  static Future<Vector?> matrixSolve(Matrix a, Vector b) async {
    if (!a.isSquare) {
      throw StateError('Linear system matrix must be square.');
    }
    if (b.dimension != a.rows) {
      throw ArgumentError(
        'Vector length (${b.dimension}) must match rows (${a.rows}).',
      );
    }
    const threshold = kLxMathIsolateMinMatrixSize * kLxMathIsolateMinMatrixSize;
    if (a.rows * a.rows < threshold) {
      return a.solve(b);
    }
    final rows = await isolate_runner.lxRunOnBackground(
      (_) => _matrixSolveIsolate(a.toRows(), b.values),
      null,
    );
    return rows == null ? null : Vector(rows);
  }

  /// Computes the FFT of [signal] on a background isolate for large signals.
  ///
  /// Mirrors [Numeric.fft]: the signal is zero-padded to the next power of
  /// two and returned as `(real, imag)` arrays.
  static Future<(List<double>, List<double>)> fft(List<double> signal) async {
    if (signal.length < kLxMathIsolateMinFftLength) {
      final (re, im) = Numeric.fft(signal);
      return (re.toList(growable: false), im.toList(growable: false));
    }
    final input = List<double>.of(signal, growable: false);
    final result = await isolate_runner.lxRunOnBackground(
      (_) => _fftIsolate(input),
      null,
    );
    return result;
  }

  /// Runs [computation] on a background isolate with the given [message].
  ///
  /// A thin re-export of [lxCompute] for discoverability when a caller needs
  /// a custom heavy computation that is not covered by the typed helpers.
  static Future<R> compute<R>(
    FutureOr<R> Function(Object? message) computation,
    Object? message,
  ) => lxCompute(computation, message);
}

/// Top-level entry point for the matrix-multiply isolate.
///
/// Kept top-level (not a closure) so it is sendable across isolates, and
/// instrumented with the same telemetry event as the synchronous path.
List<List<double>> _matrixMultiplyIsolate(
  List<List<double>> a,
  List<List<double>> b,
) {
  final rows = a.length;
  final inner = a.first.length;
  final cols = b.first.length;
  return lxMeasureMath(
    LxMathOperation.matrixMultiply,
    'LxMath.matrixMultiply',
    () => [
      for (var r = 0; r < rows; r++)
        [
          for (var c = 0; c < cols; c++)
            () {
              var sum = 0.0;
              for (var k = 0; k < inner; k++) {
                sum += a[r][k] * b[k][c];
              }
              return sum;
            }(),
        ],
    ],
    context: <String, Object?>{'dims': '${rows}x$inner*$cols', 'isolate': true},
  );
}

/// Top-level entry point for the linear-solve isolate.
///
/// Returns the solution vector as a plain list, or `null` when the matrix is
/// singular — the same contract as [Matrix.solve].
List<double>? _matrixSolveIsolate(List<List<double>> a, List<double> b) {
  final n = a.length;
  final aug = [
    for (var i = 0; i < n; i++) [...a[i], b[i]],
  ];
  return lxMeasureMath(LxMathOperation.matrixSolve, 'LxMath.matrixSolve', () {
    for (var col = 0; col < n; col++) {
      var pivot = col;
      for (var r = col + 1; r < n; r++) {
        if (aug[r][col].abs() > aug[pivot][col].abs()) pivot = r;
      }
      if (aug[pivot][col].abs() < 1e-12) return null;
      if (pivot != col) {
        final tmp = aug[col];
        aug[col] = aug[pivot];
        aug[pivot] = tmp;
      }
      final pivotVal = aug[col][col];
      for (var c = col; c <= n; c++) {
        aug[col][c] /= pivotVal;
      }
      for (var r = 0; r < n; r++) {
        if (r == col) continue;
        final factor = aug[r][col];
        for (var c = col; c <= n; c++) {
          aug[r][c] -= factor * aug[col][c];
        }
      }
    }
    return [for (var r = 0; r < n; r++) aug[r][n]];
  }, context: <String, Object?>{'n': n, 'isolate': true});
}

/// Top-level entry point for the FFT isolate.
(List<double>, List<double>) _fftIsolate(List<double> signal) {
  final (re, im) = Numeric.fft(signal);
  return (re.toList(growable: false), im.toList(growable: false));
}
