import 'dart:math' as math;

import 'package:logixa_math/src/core/math_event.dart';
import 'package:logixa_math/src/core/math_trace.dart';
import 'package:logixa_math/src/linalg/vector.dart';
import 'package:meta/meta.dart';

/// Immutable `rows x cols` matrix over `double`.
@immutable
class Matrix {
  /// Creates a matrix from a non-empty rectangular list of [rows].
  ///
  /// Throws [ArgumentError] if [rows] is empty, any row is empty, or rows
  /// have inconsistent lengths.
  factory Matrix.fromRows(List<List<double>> rows) {
    if (rows.isEmpty || rows.first.isEmpty) {
      throw ArgumentError('Matrix must have at least 1 row and 1 column.');
    }
    final colCount = rows.first.length;
    final copied = <List<double>>[];
    for (final r in rows) {
      if (r.length != colCount) {
        throw ArgumentError('All matrix rows must have equal length.');
      }
      copied.add(List<double>.unmodifiable(r));
    }
    return Matrix._(
      List<List<double>>.unmodifiable(copied),
      rows.length,
      colCount,
    );
  }

  /// Creates an `rows x cols` matrix filled with zeros.
  factory Matrix.zeros(int rows, int cols) {
    if (rows < 1 || cols < 1) {
      throw ArgumentError('Matrix dimensions must be positive.');
    }
    return Matrix.fromRows(
      List<List<double>>.generate(rows, (_) => List<double>.filled(cols, 0)),
    );
  }

  /// Creates a `size x size` identity matrix.
  factory Matrix.identity(int size) {
    if (size < 1) {
      throw ArgumentError.value(size, 'size', 'Must be >= 1.');
    }
    return Matrix.fromRows(
      List<List<double>>.generate(
        size,
        (i) => List<double>.generate(size, (j) => i == j ? 1.0 : 0.0),
      ),
    );
  }

  /// Creates a square diagonal matrix with [values] on its main diagonal.
  factory Matrix.diagonal(List<double> values) {
    if (values.isEmpty) {
      throw ArgumentError('Diagonal values must not be empty.');
    }
    final n = values.length;
    return Matrix.fromRows(
      List<List<double>>.generate(
        n,
        (i) => List<double>.generate(n, (j) => i == j ? values[i] : 0.0),
      ),
    );
  }

  const Matrix._(this._data, this.rows, this.cols);

  final List<List<double>> _data;

  /// Number of rows.
  final int rows;

  /// Number of columns.
  final int cols;

  /// Whether this matrix is square (`rows == cols`).
  bool get isSquare => rows == cols;

  /// Element at `[row, col]`.
  double at(int row, int col) => _data[row][col];

  /// Returns row [index] as a [Vector].
  Vector row(int index) => Vector(_data[index]);

  /// Returns column [index] as a [Vector].
  Vector col(int index) =>
      Vector([for (var r = 0; r < rows; r++) _data[r][index]]);

  /// Returns a deep mutable copy of the underlying row lists.
  List<List<double>> toRows() => [for (final r in _data) List<double>.from(r)];

  /// Sum of main diagonal elements. Throws [StateError] if not square.
  double get trace {
    if (!isSquare) {
      throw StateError('Trace is only defined for square matrices.');
    }
    var sum = 0.0;
    for (var i = 0; i < rows; i++) {
      sum += _data[i][i];
    }
    return sum;
  }

  /// Frobenius norm `sqrt(sum(a_ij^2))`.
  double get frobeniusNorm {
    var sum = 0.0;
    for (final r in _data) {
      for (final v in r) {
        sum += v * v;
      }
    }
    return math.sqrt(sum);
  }

  /// Matrix transpose `A^T`.
  Matrix transpose() => Matrix.fromRows([
    for (var c = 0; c < cols; c++) [for (var r = 0; r < rows; r++) _data[r][c]],
  ]);

  /// Element-wise matrix addition.
  Matrix operator +(Matrix other) {
    _checkSameShape(other);
    return Matrix.fromRows([
      for (var r = 0; r < rows; r++)
        [for (var c = 0; c < cols; c++) _data[r][c] + other._data[r][c]],
    ]);
  }

  /// Element-wise matrix subtraction.
  Matrix operator -(Matrix other) {
    _checkSameShape(other);
    return Matrix.fromRows([
      for (var r = 0; r < rows; r++)
        [for (var c = 0; c < cols; c++) _data[r][c] - other._data[r][c]],
    ]);
  }

  /// Negates every entry.
  Matrix operator -() => scale(-1);

  /// Multiplies every entry by [scalar].
  Matrix scale(double scalar) => Matrix.fromRows([
    for (var r = 0; r < rows; r++)
      [for (var c = 0; c < cols; c++) _data[r][c] * scalar],
  ]);

  /// Matrix multiplication `this * other`.
  ///
  /// Throws [ArgumentError] if `cols != other.rows`.
  Matrix operator *(Matrix other) {
    if (cols != other.rows) {
      throw ArgumentError(
        'Incompatible dimensions for multiplication: '
        '(${rows}x$cols) * (${other.rows}x${other.cols}).',
      );
    }
    return lxTrace(
      'LxMath.matrixMultiply',
      () => lxMeasureMath(
        LxMathOperation.matrixMultiply,
        'LxMath.matrixMultiply',
        () => Matrix.fromRows([
          for (var r = 0; r < rows; r++)
            [
              for (var c = 0; c < other.cols; c++)
                () {
                  var sum = 0.0;
                  for (var k = 0; k < cols; k++) {
                    sum += _data[r][k] * other._data[k][c];
                  }
                  return sum;
                }(),
            ],
        ]),
        context: <String, Object?>{'dims': '${rows}x$cols*${other.cols}'},
      ),
      args: <String, Object?>{'dims': '${rows}x$cols*${other.cols}'},
    );
  }

  /// Matrix-vector product `A * v`.
  Vector multiplyVector(Vector v) {
    if (cols != v.dimension) {
      throw ArgumentError(
        'Matrix columns ($cols) must match vector dimension (${v.dimension}).',
      );
    }
    return Vector([
      for (var r = 0; r < rows; r++)
        () {
          var sum = 0.0;
          for (var c = 0; c < cols; c++) {
            sum += _data[r][c] * v[c];
          }
          return sum;
        }(),
    ]);
  }

  /// Returns a submatrix with [excludeRow] and [excludeCol] removed.
  Matrix submatrix(int excludeRow, int excludeCol) {
    if (rows <= 1 || cols <= 1) {
      throw StateError('Cannot form submatrix of a 1-row or 1-column matrix.');
    }
    return Matrix.fromRows([
      for (var r = 0; r < rows; r++)
        if (r != excludeRow)
          [
            for (var c = 0; c < cols; c++)
              if (c != excludeCol) _data[r][c],
          ],
    ]);
  }

  /// Determinant via LU decomposition with partial pivoting (`O(n^3)`).
  ///
  /// Throws [StateError] if the matrix is not square.
  double determinant() {
    if (!isSquare) {
      throw StateError('Determinant is only defined for square matrices.');
    }
    final n = rows;
    final work = toRows();
    var det = 1.0;

    for (var i = 0; i < n; i++) {
      var pivot = i;
      for (var r = i + 1; r < n; r++) {
        if (work[r][i].abs() > work[pivot][i].abs()) pivot = r;
      }
      if (work[pivot][i].abs() < 1e-12) return 0;
      if (pivot != i) {
        final tmp = work[i];
        work[i] = work[pivot];
        work[pivot] = tmp;
        det = -det;
      }
      det *= work[i][i];
      for (var r = i + 1; r < n; r++) {
        final factor = work[r][i] / work[i][i];
        for (var c = i; c < n; c++) {
          work[r][c] -= factor * work[i][c];
        }
      }
    }
    return det;
  }

  /// Matrix inverse `A^-1` via Gauss-Jordan elimination with partial pivoting.
  ///
  /// Returns `null` if the matrix is singular. Throws [StateError] if not square.
  Matrix? inverse() {
    if (!isSquare) {
      throw StateError('Inverse is only defined for square matrices.');
    }
    final n = rows;
    final aug = [
      for (var i = 0; i < n; i++)
        [
          ..._data[i],
          for (var j = 0; j < n; j++)
            if (i == j) 1.0 else 0.0,
        ],
    ];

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
      for (var c = 0; c < 2 * n; c++) {
        aug[col][c] /= pivotVal;
      }
      for (var r = 0; r < n; r++) {
        if (r == col) continue;
        final factor = aug[r][col];
        for (var c = 0; c < 2 * n; c++) {
          aug[r][c] -= factor * aug[col][c];
        }
      }
    }

    return Matrix.fromRows([for (var r = 0; r < n; r++) aug[r].sublist(n)]);
  }

  /// Solves the linear system `A * x = b` using Gaussian elimination with
  /// partial pivoting.
  ///
  /// Returns `null` if the matrix is singular. Throws [ArgumentError] or
  /// [StateError] on dimension mismatch / non-square matrix.
  Vector? solve(Vector b) {
    if (!isSquare) {
      throw StateError('Linear system matrix must be square.');
    }
    if (b.dimension != rows) {
      throw ArgumentError(
        'Vector length (${b.dimension}) must match rows ($rows).',
      );
    }
    return lxTrace(
      'LxMath.matrixSolve',
      () => lxMeasureMath(
        LxMathOperation.matrixSolve,
        'LxMath.matrixSolve',
        () => _solveBody(b),
        context: <String, Object?>{'n': rows},
      ),
      args: <String, Object?>{'n': rows},
    );
  }

  Vector? _solveBody(Vector b) {
    final n = rows;
    final aug = [
      for (var i = 0; i < n; i++) [..._data[i], b[i]],
    ];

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
      for (var r = col + 1; r < n; r++) {
        final factor = aug[r][col] / aug[col][col];
        for (var c = col; c <= n; c++) {
          aug[r][c] -= factor * aug[col][c];
        }
      }
    }

    final x = List<double>.filled(n, 0);
    for (var i = n - 1; i >= 0; i--) {
      var sum = aug[i][n];
      for (var j = i + 1; j < n; j++) {
        sum -= aug[i][j] * x[j];
      }
      x[i] = sum / aug[i][i];
    }
    return Vector(x);
  }

  /// Numerical rank of the matrix using row echelon form.
  ///
  /// Throws [ArgumentError] when [tolerance] is not finite or is negative.
  int rank({double tolerance = 1e-10}) {
    if (!tolerance.isFinite || tolerance < 0) {
      throw ArgumentError.value(
        tolerance,
        'tolerance',
        'Must be finite and >= 0.',
      );
    }
    final work = toRows();
    var r = 0;
    for (var c = 0; c < cols && r < rows; c++) {
      var pivot = r;
      for (var i = r + 1; i < rows; i++) {
        if (work[i][c].abs() > work[pivot][c].abs()) pivot = i;
      }
      if (work[pivot][c].abs() <= tolerance) continue;
      final tmp = work[r];
      work[r] = work[pivot];
      work[pivot] = tmp;
      for (var i = r + 1; i < rows; i++) {
        final factor = work[i][c] / work[r][c];
        for (var j = c; j < cols; j++) {
          work[i][j] -= factor * work[r][j];
        }
      }
      r++;
    }
    return r;
  }

  /// Returns `true` if shapes match and all entries are within [epsilon].
  bool nearlyEquals(Matrix other, {double epsilon = 1e-9}) {
    if (rows != other.rows || cols != other.cols) return false;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if ((_data[r][c] - other._data[r][c]).abs() > epsilon) return false;
      }
    }
    return true;
  }

  void _checkSameShape(Matrix other) {
    if (rows != other.rows || cols != other.cols) {
      throw ArgumentError(
        'Matrix shapes must match (${rows}x$cols vs ${other.rows}x${other.cols}).',
      );
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Matrix || rows != other.rows || cols != other.cols) {
      return false;
    }
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (_data[r][c] != other._data[r][c]) return false;
      }
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hashAll([for (final r in _data) Object.hashAll(r)]);

  @override
  String toString() => 'Matrix(${rows}x$cols: $_data)';
}
