import 'dart:math' as math;

// Matrix.fromRows and Vector take plain lists in their constructors; the
// `const` suggestion does not apply because the constructors are not const.
// ignore_for_file: prefer_const_literals_to_create_immutables

import 'package:logixa_math/logixa_math.dart';
import 'package:test/test.dart';

void main() {
  group('LxMathAsync.matrixMultiply', () {
    test('matches the synchronous product for small matrices', () async {
      final a = Matrix.fromRows([
        [1, 2, 3],
        [4, 5, 6],
      ]);
      final b = Matrix.fromRows([
        [7, 8],
        [9, 10],
        [11, 12],
      ]);

      final asyncResult = await LxMathAsync.matrixMultiply(a, b);
      final syncResult = a * b;

      expect(asyncResult.rows, syncResult.rows);
      expect(asyncResult.cols, syncResult.cols);
      for (var r = 0; r < syncResult.rows; r++) {
        for (var c = 0; c < syncResult.cols; c++) {
          expect(asyncResult.at(r, c), closeTo(syncResult.at(r, c), 1e-12));
        }
      }
    });

    test('rejects incompatible dimensions before spawning work', () async {
      final a = Matrix.fromRows([
        [1, 2],
        [3, 4],
      ]);
      final b = Matrix.fromRows([
        [1, 2, 3],
      ]);

      await expectLater(LxMathAsync.matrixMultiply(a, b), throwsArgumentError);
    });

    test(
      'runs large products on an isolate and matches the sync result',
      () async {
        // 64x64x64 hits the isolate threshold exactly.
        const n = kLxMathIsolateMinMatrixSize;
        final a = _deterministicMatrix(n, n, seed: 1);
        final b = _deterministicMatrix(n, n, seed: 2);

        final asyncResult = await LxMathAsync.matrixMultiply(a, b);
        final syncResult = a * b;

        for (var r = 0; r < n; r++) {
          for (var c = 0; c < n; c++) {
            expect(asyncResult.at(r, c), closeTo(syncResult.at(r, c), 1e-9));
          }
        }
      },
    );
  });

  group('LxMathAsync.matrixSolve', () {
    test('matches Matrix.solve for a small system', () async {
      final a = Matrix.fromRows([
        [2, 1],
        [5, 3],
      ]);
      final b = Vector([4, 11]);

      final asyncResult = await LxMathAsync.matrixSolve(a, b);
      final syncResult = a.solve(b);

      expect(asyncResult, isNotNull);
      expect(syncResult, isNotNull);
      expect(asyncResult![0], closeTo(syncResult![0], 1e-12));
      expect(asyncResult[1], closeTo(syncResult[1], 1e-12));
    });

    test('returns null for a singular matrix, like the sync path', () async {
      final a = Matrix.fromRows([
        [1, 2],
        [2, 4],
      ]);
      final b = Vector([1, 2]);

      expect(await LxMathAsync.matrixSolve(a, b), isNull);
    });

    test('rejects a non-square matrix', () async {
      final a = Matrix.fromRows([
        [1, 2, 3],
        [4, 5, 6],
      ]);

      await expectLater(
        LxMathAsync.matrixSolve(a, Vector([1, 2])),
        throwsStateError,
      );
    });

    test(
      'runs large systems on an isolate and matches the sync result',
      () async {
        const n = kLxMathIsolateMinMatrixSize;
        // Diagonally dominant so the system is well conditioned and solvable.
        final rows = <List<double>>[
          for (var r = 0; r < n; r++)
            [
              for (var c = 0; c < n; c++)
                if (r == c) 10.0 + r else 1.0 / (r + c + 2),
            ],
        ];
        final a = Matrix.fromRows(rows);
        final b = Vector([for (var i = 0; i < n; i++) i.toDouble() + 1]);

        final asyncResult = await LxMathAsync.matrixSolve(a, b);
        final syncResult = a.solve(b);

        expect(asyncResult, isNotNull);
        expect(syncResult, isNotNull);
        for (var i = 0; i < n; i++) {
          expect(asyncResult![i], closeTo(syncResult![i], 1e-7));
        }
      },
    );
  });

  group('LxMathAsync.fft', () {
    test('matches Numeric.fft for a short signal', () async {
      final signal = [1.0, 2.0, 3.0, 4.0];
      final (syncRe, syncIm) = Numeric.fft(signal);
      final (asyncRe, asyncIm) = await LxMathAsync.fft(signal);

      expect(asyncRe.length, syncRe.length);
      expect(asyncIm.length, syncIm.length);
      for (var i = 0; i < syncRe.length; i++) {
        expect(asyncRe[i], closeTo(syncRe[i], 1e-12));
        expect(asyncIm[i], closeTo(syncIm[i], 1e-12));
      }
    });

    test(
      'runs large signals on an isolate and matches the sync result',
      () async {
        const length = kLxMathIsolateMinFftLength;
        final signal = List<double>.generate(
          length,
          (i) => math.sin(2 * math.pi * 8 * i / length),
        );

        final (syncRe, syncIm) = Numeric.fft(signal);
        final (asyncRe, asyncIm) = await LxMathAsync.fft(signal);

        expect(asyncRe.length, syncRe.length);
        for (var i = 0; i < syncRe.length; i++) {
          expect(asyncRe[i], closeTo(syncRe[i], 1e-8));
          expect(asyncIm[i], closeTo(syncIm[i], 1e-8));
        }
      },
    );
  });

  group('lxCompute', () {
    test('runs an arbitrary top-level computation on an isolate', () async {
      final sum = await lxCompute(_sumRange, 1000);
      expect(sum, 1000 * 1001 ~/ 2);
    });

    test('propagates errors thrown inside the isolate', () async {
      await expectLater(lxCompute(_alwaysThrows, 0), throwsArgumentError);
    });
  });
}

/// Deterministic matrix used to compare sync and isolate results.
Matrix _deterministicMatrix(int rows, int cols, {required int seed}) =>
    Matrix.fromRows([
      for (var r = 0; r < rows; r++)
        [
          for (var c = 0; c < cols; c++)
            math.sin((r + 1) * (c + 1) * 0.01 + seed) * 2,
        ],
    ]);

/// Top-level sum used by the generic [lxCompute] test.
int _sumRange(Object? n) {
  final limit = n! as int;
  var total = 0;
  for (var i = 1; i <= limit; i++) {
    total += i;
  }
  return total;
}

/// Top-level throwing function used to verify error propagation.
int _alwaysThrows(Object? _) => throw ArgumentError('boom');
