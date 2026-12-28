import 'dart:math';

/// Core number-theory, rounding, interpolation, and sequence utilities.
class Numbers {
  static const double _roundingEpsilon = 1e-12;

  /// Clamps [v] to the inclusive range [min]..[max].
  static double clamp(double v, double min, double max) =>
      v < min ? min : (v > max ? max : v);

  /// Clamps integer [v] to the inclusive range [min]..[max].
  static int clampInt(int v, int min, int max) =>
      v < min ? min : (v > max ? max : v);

  /// Rounds [v] to [places] decimal places (away from zero on halves).
  ///
  /// Non-finite values (`NaN`, `infinity`) are returned as-is, and `-0.0` is
  /// normalized to `0.0`.
  static double roundTo(double v, int places) {
    if (!v.isFinite) return v;
    if (places <= 0) {
      final rounded = v.roundToDouble();
      return rounded == 0 ? 0.0 : rounded;
    }
    final factor = pow(10, places).toDouble();
    // Nudge slightly away from zero to counteract IEEE-754 representation loss
    // on decimal halves such as 1.005 * 100 = 100.49999999999999.
    final scaled = v * factor;
    final nudged = scaled + (v >= 0 ? _roundingEpsilon : -_roundingEpsilon);
    final result = nudged.roundToDouble() / factor;
    return result == 0 ? 0.0 : result;
  }

  /// Rounds [v] up (ceiling) to [places] decimal places.
  static double ceilTo(double v, int places) {
    if (!v.isFinite) return v;
    if (places <= 0) {
      final ceiled = v.ceilToDouble();
      return ceiled == 0 ? 0.0 : ceiled;
    }
    final factor = pow(10, places).toDouble();
    final result = (v * factor).ceilToDouble() / factor;
    return result == 0 ? 0.0 : result;
  }

  /// Rounds [v] down (floor) to [places] decimal places.
  static double floorTo(double v, int places) {
    if (!v.isFinite) return v;
    if (places <= 0) {
      final floored = v.floorToDouble();
      return floored == 0 ? 0.0 : floored;
    }
    final factor = pow(10, places).toDouble();
    final result = (v * factor).floorToDouble() / factor;
    return result == 0 ? 0.0 : result;
  }

  /// Rounds [v] using banker's rounding (round half to even) to [places].
  static double bankersRoundTo(double v, int places) {
    if (!v.isFinite) return v;
    final p = places < 0 ? 0 : places;
    final factor = pow(10, p).toDouble();
    final scaled = v * factor;
    final floored = scaled.floorToDouble();
    final fraction = scaled - floored;
    if ((fraction - 0.5).abs() <= _roundingEpsilon) {
      final result = floored.toInt().isOdd
          ? scaled.ceilToDouble() / factor
          : floored / factor;
      return result == 0 ? 0.0 : result;
    }
    final result = (fraction > 0.5 ? scaled.ceilToDouble() : floored) / factor;
    return result == 0 ? 0.0 : result;
  }

  /// Returns [v] rounded to [sigFigs] significant figures.
  static double toSigFigs(double v, int sigFigs) {
    if (!v.isFinite || v == 0 || sigFigs < 1) return v;
    final magnitude = pow(
      10,
      (log(v.abs()) / ln10).floor() - sigFigs + 1,
    ).toDouble();
    return roundTo(v / magnitude, 0) * magnitude;
  }

  /// Returns `true` if [a] and [b] differ by at most [epsilon].
  static bool nearlyEqual(double a, double b, {double epsilon = 1e-9}) {
    if (a == b) return true;
    if (a.isNaN || b.isNaN) return false;
    return (a - b).abs() <= epsilon;
  }

  /// Linearly interpolates between [a] and [b] at parameter [t].
  static double lerp(double a, double b, double t) => a + (b - a) * t;

  /// Inverse linear interpolation: returns `t` such that `lerp(a, b, t) == value`.
  ///
  /// Returns `0` when `a == b`.
  static double inverseLerp(double a, double b, double value) =>
      a == b ? 0 : (value - a) / (b - a);

  /// Remaps [value] from `[fromMin, fromMax]` into `[toMin, toMax]`.
  static double remap(
    double value,
    double fromMin,
    double fromMax,
    double toMin,
    double toMax,
  ) => lerp(toMin, toMax, inverseLerp(fromMin, fromMax, value));

  /// Converts [degrees] to radians.
  static double degToRad(double degrees) => degrees * pi / 180.0;

  /// Converts [radians] to degrees.
  static double radToDeg(double radians) => radians * 180.0 / pi;

  /// Factorial of [n] as a native `int`. Returns `0` for negative input.
  ///
  /// For `n > 20` on 64-bit VMs, prefer [factorialBig] to avoid integer overflow.
  static int factorial(int n) {
    if (n < 0) return 0;
    if (n <= 1) return 1;
    var result = 1;
    for (var i = 2; i <= n; i++) {
      result *= i;
    }
    return result;
  }

  /// Arbitrary-precision factorial of [n]. Returns `BigInt.zero` for `n < 0`.
  static BigInt factorialBig(int n) {
    if (n < 0) return BigInt.zero;
    var result = BigInt.one;
    for (var i = 2; i <= n; i++) {
      result *= BigInt.from(i);
    }
    return result;
  }

  /// Greatest common divisor of [a] and [b] (Euclidean algorithm).
  static int gcd(int a, int b) {
    var x = a.abs();
    var y = b.abs();
    while (y != 0) {
      final temp = y;
      y = x % y;
      x = temp;
    }
    return x;
  }

  /// Least common multiple of [a] and [b] (non-negative).
  static int lcm(int a, int b) {
    if (a == 0 || b == 0) return 0;
    return ((a ~/ gcd(a, b)) * b).abs();
  }

  /// Returns `true` if [a] and [b] are coprime (`gcd(a, b) == 1`).
  static bool isCoprime(int a, int b) => gcd(a, b) == 1;

  /// Extended Euclidean algorithm.
  ///
  /// Returns `{gcd, x, y}` satisfying `a * x + b * y == gcd`.
  static Map<String, int> extendedGcd(int a, int b) {
    if (b == 0) {
      return {'gcd': a.abs(), 'x': a < 0 ? -1 : 1, 'y': 0};
    }
    final result = extendedGcd(b, a % b);
    return {
      'gcd': result['gcd']!,
      'x': result['y']!,
      'y': result['x']! - (a ~/ b) * result['y']!,
    };
  }

  /// Modular exponentiation: `(base ^ exp) mod [mod]`.
  ///
  /// Throws [ArgumentError] if [mod] <= 0 or [exp] < 0.
  static int modPow(int base, int exp, int mod) {
    if (mod <= 0) {
      throw ArgumentError.value(mod, 'mod', 'Modulus must be positive');
    }
    if (exp < 0) {
      throw ArgumentError.value(exp, 'exp', 'Exponent must be non-negative');
    }
    if (mod == 1) return 0;
    var result = 1;
    var b = ((base % mod) + mod) % mod;
    var e = exp;
    while (e > 0) {
      if (e.isOdd) result = (result * b) % mod;
      b = (b * b) % mod;
      e >>= 1;
    }
    return result;
  }

  /// Modular multiplicative inverse of [a] modulo [m].
  ///
  /// Returns `null` if [m] <= 0 or no inverse exists.
  static int? modInverse(int a, int m) {
    if (m <= 0) return null;
    final eg = extendedGcd(a, m);
    if (eg['gcd']! != 1) return null;
    return ((eg['x']! % m) + m) % m;
  }

  /// Euler's totient function `phi(n)`: count of integers in `1..n` coprime to [n].
  ///
  /// Returns `0` for `n < 1`.
  static int eulerTotient(int n) {
    if (n < 1) return 0;
    var result = n;
    var value = n;
    var p = 2;
    while (p * p <= value) {
      if (value % p == 0) {
        while (value % p == 0) {
          value ~/= p;
        }
        result -= result ~/ p;
      }
      p++;
    }
    if (value > 1) {
      result -= result ~/ value;
    }
    return result;
  }

  /// Returns `true` if [n] is prime.
  static bool isPrime(int n) {
    if (n < 2) return false;
    if (n == 2 || n == 3) return true;
    if (n.isEven || n % 3 == 0) return false;
    var i = 5;
    while (i * i <= n) {
      if (n % i == 0 || n % (i + 2) == 0) return false;
      i += 6;
    }
    return true;
  }

  /// Generates all primes <= [limit] using the Sieve of Eratosthenes.
  static List<int> sieveOfEratosthenes(int limit) {
    if (limit < 2) return <int>[];
    final isComposite = List<bool>.filled(limit + 1, false);
    final primes = <int>[];
    for (var i = 2; i * i <= limit; i++) {
      if (!isComposite[i]) {
        for (var j = i * i; j <= limit; j += i) {
          isComposite[j] = true;
        }
      }
    }
    for (var i = 2; i <= limit; i++) {
      if (!isComposite[i]) primes.add(i);
    }
    return primes;
  }

  /// Returns the list of prime factors of [n] (with repetition).
  static List<int> primeFactors(int n) {
    if (n < 2) return <int>[];
    final factors = <int>[];
    var value = n;
    while (value.isEven) {
      factors.add(2);
      value ~/= 2;
    }
    var i = 3;
    while (i * i <= value) {
      while (value % i == 0) {
        factors.add(i);
        value ~/= i;
      }
      i += 2;
    }
    if (value > 1) factors.add(value);
    return factors;
  }

  /// Returns all positive divisors of [n] in ascending order.
  static List<int> divisors(int n) {
    final absN = n.abs();
    if (absN == 0) return <int>[];
    final small = <int>[];
    final large = <int>[];
    for (var i = 1; i * i <= absN; i++) {
      if (absN % i == 0) {
        small.add(i);
        final other = absN ~/ i;
        if (other != i) large.add(other);
      }
    }
    return [...small, ...large.reversed];
  }

  /// Returns the [n]-th prime (1-indexed). Returns `0` for `n < 1`.
  static int nthPrime(int n) {
    if (n < 1) return 0;
    var count = 0;
    var candidate = 1;
    while (count < n) {
      candidate++;
      if (isPrime(candidate)) count++;
    }
    return candidate;
  }

  /// Returns `true` if [n] is a perfect square.
  static bool isPerfectSquare(int n) {
    if (n < 0) return false;
    final root = isqrt(n);
    return root * root == n;
  }

  /// Exact integer square root `floor(sqrt(n))`. Returns `0` for negative [n].
  static int isqrt(int n) {
    if (n <= 0) return 0;
    if (n < 2) return n;
    // Newton's method avoids floating-point precision loss for large 64-bit ints.
    var x = n;
    var y = (x + 1) >> 1;
    while (y < x) {
      x = y;
      y = (x + n ~/ x) >> 1;
    }
    return x;
  }

  /// Returns `true` if [n] is even.
  static bool isEven(int n) => n.isEven;

  /// Returns `true` if [n] is odd.
  static bool isOdd(int n) => n % 2 != 0;

  /// Returns the [n]-th Fibonacci number (`F(0) = 0, F(1) = 1`).
  static int fibonacci(int n) {
    if (n <= 0) return 0;
    if (n == 1) return 1;
    var a = 0;
    var b = 1;
    for (var i = 2; i <= n; i++) {
      final c = a + b;
      a = b;
      b = c;
    }
    return b;
  }

  /// Returns the list of Fibonacci numbers from `F(0)` through `F(n)`.
  static List<int> fibonacciSequence(int n) {
    if (n < 0) return <int>[];
    final result = <int>[0];
    if (n >= 1) result.add(1);
    for (var i = 2; i <= n; i++) {
      result.add(result[i - 1] + result[i - 2]);
    }
    return result;
  }

  /// Returns the [n]-th Catalan number.
  static int catalan(int n) {
    if (n < 0) return 0;
    return binomial(2 * n, n) ~/ (n + 1);
  }

  /// Binomial coefficient "n choose k". Returns `0` if `k < 0` or `k > n`.
  static int binomial(int n, int k) {
    if (k < 0 || k > n) return 0;
    if (k == 0 || k == n) return 1;
    final kk = k > n - k ? n - k : k;
    var result = 1;
    for (var i = 0; i < kk; i++) {
      result = result * (n - i) ~/ (i + 1);
    }
    return result;
  }

  /// Arbitrary-precision binomial coefficient "n choose k".
  static BigInt binomialBig(int n, int k) {
    if (k < 0 || k > n) return BigInt.zero;
    if (k == 0 || k == n) return BigInt.one;
    final kk = k > n - k ? n - k : k;
    var result = BigInt.one;
    for (var i = 0; i < kk; i++) {
      result = (result * BigInt.from(n - i)) ~/ BigInt.from(i + 1);
    }
    return result;
  }

  /// Permutations "n permute k". Returns `0` if `k < 0` or `k > n`.
  static int permutations(int n, int k) {
    if (k < 0 || k > n) return 0;
    var result = 1;
    for (var i = 0; i < k; i++) {
      result *= n - i;
    }
    return result;
  }

  /// Sum of decimal digits of [n] (uses absolute value).
  static int digitSum(int n) {
    var value = n.abs();
    var total = 0;
    while (value > 0) {
      total += value % 10;
      value ~/= 10;
    }
    return total;
  }

  /// Reverses the decimal digits of [n] (preserves sign).
  static int reverseDigits(int n) {
    final sign = n < 0 ? -1 : 1;
    var value = n.abs();
    var reversed = 0;
    while (value > 0) {
      reversed = reversed * 10 + (value % 10);
      value ~/= 10;
    }
    return sign * reversed;
  }

  /// Returns `true` if [n] reads the same forwards and backwards (absolute value).
  static bool isPalindromeNumber(int n) => n.abs() == reverseDigits(n.abs());

  /// Returns `true` if [n] is an Armstrong (narcissistic) number.
  static bool isArmstrong(int n) {
    if (n < 0) return false;
    if (n == 0) return true;
    var count = 0;
    var temp = n;
    while (temp > 0) {
      count++;
      temp ~/= 10;
    }
    var total = 0;
    temp = n;
    while (temp > 0) {
      final d = temp % 10;
      var p = 1;
      for (var i = 0; i < count; i++) {
        p *= d;
      }
      total += p;
      temp ~/= 10;
    }
    return total == n;
  }

  /// Sum of [data]. Returns `0` for an empty list.
  static double sum(List<double> data) =>
      data.isEmpty ? 0 : data.reduce((a, b) => a + b);

  /// Product of [data]. Returns `1` for an empty list.
  static double product(List<double> data) =>
      data.isEmpty ? 1 : data.reduce((a, b) => a * b);

  /// Arithmetic mean of [data]. Returns `0` for an empty list.
  static double average(List<double> data) =>
      data.isEmpty ? 0 : sum(data) / data.length;

  /// Sum of squares of [data]. Returns `0` for an empty list.
  static double sumOfSquares(List<double> data) =>
      data.isEmpty ? 0 : data.fold<double>(0, (a, b) => a + b * b);
}
