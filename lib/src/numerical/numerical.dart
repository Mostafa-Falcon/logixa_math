/// Numerical calculus, root-finding, interpolation, and smoothing functions.
///
/// Validation policy: [ArgumentError] is thrown for parameters that can never
/// produce a meaningful result (`tolerance <= 0`, `maxIterations <= 0`,
/// non-finite bounds, unsorted/duplicate abscissae). A `null` return always
/// means the method ran with valid inputs but did not converge or bracketed
/// no root.
class Numerical {
  /// Finds a root of [f] in `[a, b]` using the bisection method.
  ///
  /// Returns `null` if `f(a)` and `f(b)` do not have opposite signs.
  ///
  /// Throws [ArgumentError] when [a] or [b] is not finite, when
  /// [tolerance] is not finite or `<= 0`, or when [maxIterations] is `< 1`.
  static double? bisection(
    double Function(double) f,
    double a,
    double b, {
    double tolerance = 1e-10,
    int maxIterations = 100,
  }) {
    if (!a.isFinite || !b.isFinite) {
      throw ArgumentError('Bisection bounds must be finite.');
    }
    if (!tolerance.isFinite || tolerance <= 0) {
      throw ArgumentError.value(
        tolerance,
        'tolerance',
        'Must be finite and > 0.',
      );
    }
    if (maxIterations < 1) {
      throw ArgumentError.value(
        maxIterations,
        'maxIterations',
        'Must be >= 1.',
      );
    }
    var lo = a;
    var hi = b;
    var flo = f(lo);
    final fhi = f(hi);
    if (flo.isNaN || fhi.isNaN) return null;
    if (flo == 0) return lo;
    if (fhi == 0) return hi;
    if (flo * fhi > 0) return null;

    for (var i = 0; i < maxIterations; i++) {
      // Overflow-safe midpoint: `lo + (hi - lo) / 2` never overflows for
      // finite operands, unlike `(lo + hi) / 2` near `double.maxFinite`.
      final mid = lo + (hi - lo) / 2;
      final fmid = f(mid);
      if (fmid.isNaN) return null;
      if (fmid.abs() <= tolerance || (hi - lo) / 2 <= tolerance) {
        return mid;
      }
      if (flo * fmid < 0) {
        hi = mid;
      } else {
        lo = mid;
        flo = fmid;
      }
    }
    return lo + (hi - lo) / 2;
  }

  /// Finds a root of [f] starting from [initialGuess] using Newton-Raphson.
  ///
  /// Returns `null` if the derivative [df] becomes zero or fails to converge.
  ///
  /// Throws [ArgumentError] when [initialGuess] is not finite, when
  /// [tolerance] is not finite or `<= 0`, or when [maxIterations] is `< 1`.
  static double? newtonRaphson(
    double Function(double) f,
    double Function(double) df,
    double initialGuess, {
    double tolerance = 1e-10,
    int maxIterations = 100,
  }) {
    if (!initialGuess.isFinite) {
      throw ArgumentError.value(
        initialGuess,
        'initialGuess',
        'Must be finite.',
      );
    }
    if (!tolerance.isFinite || tolerance <= 0) {
      throw ArgumentError.value(
        tolerance,
        'tolerance',
        'Must be finite and > 0.',
      );
    }
    if (maxIterations < 1) {
      throw ArgumentError.value(
        maxIterations,
        'maxIterations',
        'Must be >= 1.',
      );
    }
    var x = initialGuess;
    for (var i = 0; i < maxIterations; i++) {
      final fx = f(x);
      if (fx.isNaN) return null;
      if (fx.abs() <= tolerance) return x;
      final dfx = df(x);
      if (dfx.isNaN || dfx.abs() < 1e-15) return null;
      final nextX = x - fx / dfx;
      if (!nextX.isFinite) return null;
      if ((nextX - x).abs() <= tolerance) return nextX;
      x = nextX;
    }
    return null;
  }

  /// Finds a root of [f] using the secant method from guesses [x0] and [x1].
  ///
  /// Returns `null` if denominator vanishes or iterations fail to converge.
  ///
  /// Throws [ArgumentError] when [x0] or [x1] is not finite, when
  /// [tolerance] is not finite or `<= 0`, or when [maxIterations] is `< 1`.
  static double? secant(
    double Function(double) f,
    double x0,
    double x1, {
    double tolerance = 1e-10,
    int maxIterations = 100,
  }) {
    if (!x0.isFinite || !x1.isFinite) {
      throw ArgumentError('Secant guesses must be finite.');
    }
    if (!tolerance.isFinite || tolerance <= 0) {
      throw ArgumentError.value(
        tolerance,
        'tolerance',
        'Must be finite and > 0.',
      );
    }
    if (maxIterations < 1) {
      throw ArgumentError.value(
        maxIterations,
        'maxIterations',
        'Must be >= 1.',
      );
    }
    var a = x0;
    var b = x1;
    var fa = f(a);
    var fb = f(b);
    if (fa.isNaN || fb.isNaN) return null;
    for (var i = 0; i < maxIterations; i++) {
      if (fb.abs() <= tolerance) return b;
      final denom = fb - fa;
      if (denom.abs() < 1e-15) return null;
      final next = b - fb * (b - a) / denom;
      if (!next.isFinite) return null;
      if ((next - b).abs() <= tolerance) return next;
      a = b;
      fa = fb;
      b = next;
      fb = f(b);
      if (fb.isNaN) return null;
    }
    return null;
  }

  /// Approximates the definite integral of [f] on `[a, b]` using the
  /// composite trapezoidal rule with [intervals] subintervals.
  static double trapezoidal(
    double Function(double) f,
    double a,
    double b, {
    int intervals = 1000,
  }) {
    if (intervals <= 0) {
      throw ArgumentError.value(intervals, 'intervals', 'Must be >= 1.');
    }
    if (a == b) return 0;
    final h = (b - a) / intervals;
    var sum = 0.5 * (f(a) + f(b));
    for (var i = 1; i < intervals; i++) {
      sum += f(a + i * h);
    }
    return sum * h;
  }

  /// Approximates the definite integral of [f] on `[a, b]` using composite
  /// Simpson's 1/3 rule. If [intervals] is odd, it is rounded up to even.
  static double simpson(
    double Function(double) f,
    double a,
    double b, {
    int intervals = 1000,
  }) {
    if (intervals <= 0) {
      throw ArgumentError.value(intervals, 'intervals', 'Must be >= 1.');
    }
    if (a == b) return 0;
    final n = intervals.isEven ? intervals : intervals + 1;
    final h = (b - a) / n;
    var sum = f(a) + f(b);
    for (var i = 1; i < n; i++) {
      sum += (i.isOdd ? 4 : 2) * f(a + i * h);
    }
    return sum * h / 3;
  }

  /// First derivative of [f] at [x] via central finite difference.
  ///
  /// Throws [ArgumentError] when [h] is not finite or `<= 0`.
  static double derivative(
    double Function(double) f,
    double x, {
    double h = 1e-6,
  }) {
    if (!h.isFinite || h <= 0) {
      throw ArgumentError.value(h, 'h', 'Must be finite and > 0.');
    }
    return (f(x + h) - f(x - h)) / (2 * h);
  }

  /// Second derivative of [f] at [x] via central finite difference.
  ///
  /// Throws [ArgumentError] when [h] is not finite or `<= 0`.
  static double secondDerivative(
    double Function(double) f,
    double x, {
    double h = 1e-5,
  }) {
    if (!h.isFinite || h <= 0) {
      throw ArgumentError.value(h, 'h', 'Must be finite and > 0.');
    }
    return (f(x + h) - 2 * f(x) + f(x - h)) / (h * h);
  }

  /// Evaluates the unique Lagrange interpolating polynomial through ([xs], [ys]) at [x].
  ///
  /// Throws [ArgumentError] if [xs] and [ys] differ in length or are empty.
  static double lagrangeInterpolate(
    List<double> xs,
    List<double> ys,
    double x,
  ) {
    if (xs.isEmpty || xs.length != ys.length) {
      throw ArgumentError('xs and ys must be non-empty and of equal length.');
    }
    var result = 0.0;
    for (var i = 0; i < xs.length; i++) {
      var term = ys[i];
      for (var j = 0; j < xs.length; j++) {
        if (i != j) {
          final denom = xs[i] - xs[j];
          if (denom == 0) {
            throw ArgumentError('Duplicate x values are not allowed.');
          }
          term *= (x - xs[j]) / denom;
        }
      }
      result += term;
    }
    return result;
  }

  /// Piecewise linear interpolation at [x] across sorted abscissae [xs] and [ys].
  ///
  /// [xs] must be in ascending order; a descending or unordered list throws
  /// [ArgumentError] rather than silently producing a wrong segment.
  static double piecewiseLinear(List<double> xs, List<double> ys, double x) {
    if (xs.isEmpty || xs.length != ys.length) {
      throw ArgumentError('xs and ys must be non-empty and of equal length.');
    }
    for (var i = 1; i < xs.length; i++) {
      if (xs[i] < xs[i - 1]) {
        throw ArgumentError('xs must be sorted in ascending order.');
      }
    }
    if (xs.length == 1 || x <= xs.first) return ys.first;
    if (x >= xs.last) return ys.last;

    for (var i = 1; i < xs.length; i++) {
      if (x <= xs[i]) {
        final dx = xs[i] - xs[i - 1];
        if (dx == 0) return ys[i];
        final t = (x - xs[i - 1]) / dx;
        return ys[i - 1] + (ys[i] - ys[i - 1]) * t;
      }
    }
    return ys.last;
  }

  /// Cubic Hermite smoothstep interpolation between [edge0] and [edge1].
  static double smoothstep(double edge0, double edge1, double x) {
    if (edge0 == edge1) return x < edge0 ? 0.0 : 1.0;
    final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  /// Ken Perlin's 5th-order smootherstep interpolation between [edge0] and [edge1].
  static double smootherstep(double edge0, double edge1, double x) {
    if (edge0 == edge1) return x < edge0 ? 0.0 : 1.0;
    final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * t * (t * (t * 6 - 15) + 10);
  }
}
