import 'dart:math' as math;

import 'package:meta/meta.dart';

/// Immutable N-dimensional mathematical vector over `double`.
@immutable
class Vector {
  /// Creates a vector from [components].
  ///
  /// Throws [ArgumentError] if [components] is empty.
  Vector(List<double> components)
    : _values = List<double>.unmodifiable(components) {
    if (_values.isEmpty) {
      throw ArgumentError('Vector must have at least one component.');
    }
  }

  /// Creates a zero vector of length [dimension].
  factory Vector.zero(int dimension) => Vector.filled(dimension, 0);

  /// Creates a vector of length [dimension] filled with [value].
  factory Vector.filled(int dimension, double value) {
    if (dimension < 1) {
      throw ArgumentError.value(dimension, 'dimension', 'Must be >= 1.');
    }
    return Vector(List<double>.filled(dimension, value));
  }

  /// Creates a 2D vector `(x, y)`.
  factory Vector.from2D(double x, double y) => Vector([x, y]);

  /// Creates a 3D vector `(x, y, z)`.
  factory Vector.from3D(double x, double y, double z) => Vector([x, y, z]);

  final List<double> _values;

  /// Number of components in this vector.
  int get dimension => _values.length;

  /// Unmodifiable view of the vector components.
  List<double> get values => _values;

  /// Returns the component at [index].
  double operator [](int index) => _values[index];

  /// Euclidean (L2) norm `||v||_2`.
  double get magnitude => math.sqrt(magnitudeSquared);

  /// Squared Euclidean norm `||v||_2^2`.
  double get magnitudeSquared {
    var sum = 0.0;
    for (final v in _values) {
      sum += v * v;
    }
    return sum;
  }

  /// Manhattan (L1) norm `sum(|v_i|)`.
  double get l1Norm {
    var sum = 0.0;
    for (final v in _values) {
      sum += v.abs();
    }
    return sum;
  }

  /// Chebyshev (L-infinity) norm `max(|v_i|)`.
  double get lInfNorm {
    var m = 0.0;
    for (final v in _values) {
      final absV = v.abs();
      if (absV > m) m = absV;
    }
    return m;
  }

  /// Whether every component equals `0`.
  bool get isZero => _values.every((v) => v == 0);

  /// Element-wise vector addition.
  Vector operator +(Vector other) {
    _checkSameDimension(other);
    return Vector([
      for (var i = 0; i < dimension; i++) _values[i] + other._values[i],
    ]);
  }

  /// Element-wise vector subtraction.
  Vector operator -(Vector other) {
    _checkSameDimension(other);
    return Vector([
      for (var i = 0; i < dimension; i++) _values[i] - other._values[i],
    ]);
  }

  /// Negates every component.
  Vector operator -() => Vector([for (final v in _values) -v]);

  /// Multiplies every component by [scalar].
  Vector operator *(double scalar) =>
      Vector([for (final v in _values) v * scalar]);

  /// Divides every component by [scalar].
  ///
  /// Throws [ArgumentError] if [scalar] is `0`.
  Vector operator /(double scalar) {
    if (scalar == 0) {
      throw ArgumentError('Cannot divide vector by zero.');
    }
    return Vector([for (final v in _values) v / scalar]);
  }

  /// Inner (dot) product of `this` and [other].
  double dot(Vector other) {
    _checkSameDimension(other);
    var sum = 0.0;
    for (var i = 0; i < dimension; i++) {
      sum += _values[i] * other._values[i];
    }
    return sum;
  }

  /// 3D cross product `this x other`.
  ///
  /// Throws [ArgumentError] if either vector does not have dimension 3.
  Vector cross(Vector other) {
    if (dimension != 3 || other.dimension != 3) {
      throw ArgumentError('Cross product is only defined for 3D vectors.');
    }
    return Vector([
      _values[1] * other._values[2] - _values[2] * other._values[1],
      _values[2] * other._values[0] - _values[0] * other._values[2],
      _values[0] * other._values[1] - _values[1] * other._values[0],
    ]);
  }

  /// Element-wise (Hadamard) product.
  Vector hadamard(Vector other) {
    _checkSameDimension(other);
    return Vector([
      for (var i = 0; i < dimension; i++) _values[i] * other._values[i],
    ]);
  }

  /// Returns a unit vector in the same direction, or throws [StateError] if zero.
  Vector normalized() {
    final mag = magnitude;
    if (mag == 0) {
      throw StateError('Cannot normalize a zero vector.');
    }
    return this / mag;
  }

  /// Euclidean distance between `this` and [other].
  double distanceTo(Vector other) => (this - other).magnitude;

  /// Manhattan distance between `this` and [other].
  double manhattanDistanceTo(Vector other) => (this - other).l1Norm;

  /// Cosine similarity in `[-1, 1]`. Returns `0` if either vector is zero.
  double cosineSimilarity(Vector other) {
    _checkSameDimension(other);
    final denom = magnitude * other.magnitude;
    return denom == 0 ? 0 : (dot(other) / denom).clamp(-1.0, 1.0);
  }

  /// Angle in radians `[0, pi]` between `this` and [other].
  double angleTo(Vector other) => math.acos(cosineSimilarity(other));

  /// Orthogonal projection of `this` onto [other].
  Vector projectOnto(Vector other) {
    final denom = other.magnitudeSquared;
    if (denom == 0) {
      throw ArgumentError('Cannot project onto a zero vector.');
    }
    return other * (dot(other) / denom);
  }

  /// Linearly interpolates between `this` and [other] at parameter [t].
  Vector lerp(Vector other, double t) {
    _checkSameDimension(other);
    return Vector([
      for (var i = 0; i < dimension; i++)
        _values[i] + (other._values[i] - _values[i]) * t,
    ]);
  }

  /// Returns `true` if all components are within [epsilon] of [other].
  bool nearlyEquals(Vector other, {double epsilon = 1e-9}) {
    if (dimension != other.dimension) return false;
    for (var i = 0; i < dimension; i++) {
      if ((_values[i] - other._values[i]).abs() > epsilon) return false;
    }
    return true;
  }

  void _checkSameDimension(Vector other) {
    if (dimension != other.dimension) {
      throw ArgumentError(
        'Vector dimensions must match ($dimension vs ${other.dimension}).',
      );
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Vector || dimension != other.dimension) return false;
    for (var i = 0; i < dimension; i++) {
      if (_values[i] != other._values[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_values);

  @override
  String toString() => 'Vector($_values)';
}
