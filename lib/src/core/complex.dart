import 'dart:math' as math;

import 'package:meta/meta.dart';

/// Immutable representation of a complex number `real + imaginary * i`.
@immutable
class Complex {
  /// Creates a complex number from [real] and optional [imaginary] parts.
  const Complex(this.real, [this.imaginary = 0]);

  /// Creates a complex number from polar coordinates ([magnitude], [angleRadians]).
  factory Complex.fromPolar(double magnitude, double angleRadians) => Complex(
    magnitude * math.cos(angleRadians),
    magnitude * math.sin(angleRadians),
  );

  /// The additive identity `0 + 0i`.
  static const Complex zero = Complex(0);

  /// The multiplicative identity `1 + 0i`.
  static const Complex one = Complex(1);

  /// The imaginary unit `0 + 1i`.
  static const Complex i = Complex(0, 1);

  /// The real component.
  final double real;

  /// The imaginary component.
  final double imaginary;

  /// Euclidean modulus `|z| = sqrt(real^2 + imaginary^2)`.
  double get magnitude => math.sqrt(real * real + imaginary * imaginary);

  /// Squared modulus `real^2 + imaginary^2` (avoids square root).
  double get magnitudeSquared => real * real + imaginary * imaginary;

  /// Phase angle (argument) in radians within `(-pi, pi]`.
  double get phase => math.atan2(imaginary, real);

  /// Complex conjugate `real - imaginary * i`.
  Complex get conjugate => Complex(real, -imaginary);

  /// Whether the imaginary part is zero.
  bool get isReal => imaginary == 0;

  /// Whether the real part is zero and imaginary part is non-zero.
  bool get isImaginary => real == 0 && imaginary != 0;

  /// Whether both components are finite numbers.
  bool get isFinite => real.isFinite && imaginary.isFinite;

  /// Whether either component is `NaN`.
  bool get isNaN => real.isNaN || imaginary.isNaN;

  /// Adds [other] to this complex number.
  Complex operator +(Complex other) =>
      Complex(real + other.real, imaginary + other.imaginary);

  /// Subtracts [other] from this complex number.
  Complex operator -(Complex other) =>
      Complex(real - other.real, imaginary - other.imaginary);

  /// Negates both real and imaginary parts.
  Complex operator -() => Complex(-real, -imaginary);

  /// Multiplies this complex number by [other].
  Complex operator *(Complex other) => Complex(
    real * other.real - imaginary * other.imaginary,
    real * other.imaginary + imaginary * other.real,
  );

  /// Tangent of this complex number.
  Complex tan() => sin() / cos();

  /// Hyperbolic sine of this complex number.
  Complex sinh() => Complex(
    _sinh(real) * math.cos(imaginary),
    _cosh(real) * math.sin(imaginary),
  );

  /// Hyperbolic cosine of this complex number.
  Complex cosh() => Complex(
    _cosh(real) * math.cos(imaginary),
    _sinh(real) * math.sin(imaginary),
  );

  /// Hyperbolic tangent of this complex number.
  Complex tanh() => sinh() / cosh();

  /// Divides this complex number by [other].
  ///
  /// Throws [ArgumentError] if [other] is zero.
  Complex operator /(Complex other) {
    final denom = other.magnitudeSquared;
    if (denom == 0) {
      throw ArgumentError('Cannot divide complex number by zero.');
    }
    return Complex(
      (real * other.real + imaginary * other.imaginary) / denom,
      (imaginary * other.real - real * other.imaginary) / denom,
    );
  }

  /// Scales this complex number by a real [scalar].
  Complex scale(double scalar) => Complex(real * scalar, imaginary * scalar);

  /// Multiplicative inverse `1 / z` (the conjugate divided by |z|²).
  ///
  /// Throws [ArgumentError] if this complex number is zero.
  Complex reciprocal() {
    final denom = magnitudeSquared;
    if (denom == 0) {
      throw ArgumentError('Cannot invert complex number zero.');
    }
    return Complex(real / denom, -imaginary / denom);
  }

  /// Raises this complex number to a real [exponent] using polar form.
  Complex pow(num exponent) {
    if (exponent == 0) return one;
    if (real == 0 && imaginary == 0) return zero;
    final r = math.pow(magnitude, exponent).toDouble();
    final theta = phase * exponent;
    return Complex(r * math.cos(theta), r * math.sin(theta));
  }

  /// Complex exponential `e^z`.
  Complex exp() {
    final expReal = math.exp(real);
    return Complex(
      expReal * math.cos(imaginary),
      expReal * math.sin(imaginary),
    );
  }

  /// Principal square root of this complex number.
  Complex sqrt() {
    final r = magnitude;
    if (r == 0) return zero;
    final re = math.sqrt((r + real) / 2);
    final imMagnitude = math.sqrt((r - real) / 2);
    final im = imaginary < 0 ? -imMagnitude : imMagnitude;
    return Complex(re, im);
  }

  /// Principal natural logarithm `ln(z)`.
  ///
  /// Returns `-infinity + 0i` when `this` is zero (matches `dart:math`).
  Complex log() {
    final r = magnitude;
    if (r == 0) {
      return const Complex(double.negativeInfinity, 0);
    }
    return Complex(math.log(r), phase);
  }

  /// Complex sine `sin(z)`.
  Complex sin() => Complex(
    math.sin(real) * _cosh(imaginary),
    math.cos(real) * _sinh(imaginary),
  );

  /// Complex cosine `cos(z)`.
  Complex cos() => Complex(
    math.cos(real) * _cosh(imaginary),
    -math.sin(real) * _sinh(imaginary),
  );

  /// Returns `true` if both components are within [epsilon] of [other].
  bool nearlyEquals(Complex other, {double epsilon = 1e-9}) =>
      (real - other.real).abs() <= epsilon &&
      (imaginary - other.imaginary).abs() <= epsilon;

  static double _sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;
  static double _cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Complex &&
          runtimeType == other.runtimeType &&
          real == other.real &&
          imaginary == other.imaginary;

  @override
  int get hashCode => Object.hash(real, imaginary);

  @override
  String toString() {
    if (imaginary == 0) return '$real';
    if (real == 0) return '${imaginary}i';
    final sign = imaginary >= 0 ? '+' : '-';
    return '$real $sign ${imaginary.abs()}i';
  }
}
