import 'dart:math' as math;

import 'package:meta/meta.dart';

/// Immutable fixed-point monetary value backed by [BigInt] minor units.
///
/// Prevents IEEE-754 floating-point drift in invoices, VAT calculations,
/// payroll ledgers, and multi-way split allocations.
@immutable
class Money implements Comparable<Money> {
  /// Creates a monetary amount from exact integer [minorUnits].
  /// Validation: [scale] must be in `[0, 12]` and [currency] must not be
  /// empty. The bounds are enforced by an `assert` here so the constructor can
  /// stay `const` (the public API contract); every non-const factory path
  /// ([Money.fromMajor], [Money.parse], [Money.zero]) additionally throws
  /// [ArgumentError] in release builds.
  const Money.fromMinorUnits(
    this.minorUnits, {
    this.scale = 2,
    this.currency = 'USD',
  }) : assert(scale >= 0 && scale <= 12, 'scale must be in [0, 12]'),
       assert(currency != '', 'currency must not be empty');

  /// Creates a zero amount for [currency] and [scale].
  ///
  /// Throws [ArgumentError] when [scale] is outside `[0, 12]` or [currency]
  /// is blank, matching every other non-const factory.
  factory Money.zero({int scale = 2, String currency = 'USD'}) {
    _validateScaleAndCurrency(scale, currency);
    return Money.fromMinorUnits(BigInt.zero, scale: scale, currency: currency);
  }

  /// Creates a monetary amount from exact integer [minorUnits] with full
  /// runtime validation that also holds in release builds.
  ///
  /// Unlike the `const` [Money.fromMinorUnits] constructor — which can only
  /// use `assert` because Dart forbids throwing from a const constructor —
  /// this factory throws [ArgumentError] when [scale] is outside `[0, 12]` or
  /// [currency] is blank, in both debug and release mode. Prefer it whenever
  /// the scale/currency come from untrusted input.
  factory Money.fromMinorUnitsChecked(
    BigInt minorUnits, {
    int scale = 2,
    String currency = 'USD',
  }) {
    _validateScaleAndCurrency(scale, currency);
    return Money.fromMinorUnits(minorUnits, scale: scale, currency: currency);
  }

  /// Creates a monetary amount from a decimal [amount], rounding
  /// half-away-from-zero.
  ///
  /// The conversion is exact for every decimal literal (`10.005`, `0.15`,
  /// `19.99`): the value is converted to an exact rational from its shortest
  /// decimal representation instead of being multiplied in IEEE-754 `double`
  /// space, so large amounts and boundary values (for example `1.005`) never
  /// suffer binary floating-point drift.
  factory Money.fromMajor(
    num amount, {
    int scale = 2,
    String currency = 'USD',
  }) {
    if (!amount.isFinite) {
      throw ArgumentError.value(amount, 'amount', 'Must be finite.');
    }
    _validateScaleAndCurrency(scale, currency);
    final ratio = _rationalFromNum(amount);
    final numerator = ratio.numerator * BigInt.from(10).pow(scale);
    return Money.fromMinorUnits(
      _divideHalfAwayFromZero(numerator, ratio.denominator),
      scale: scale,
      currency: currency,
    );
  }

  /// Parses an exact decimal string (for example `'123.45'` or `'-19.9'`)
  /// without floating-point rounding error.
  factory Money.parse(
    String decimal, {
    int scale = 2,
    String currency = 'USD',
  }) {
    _validateScaleAndCurrency(scale, currency);
    final trimmed = decimal.trim();
    final match = _parsePattern.firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Invalid monetary string: "$decimal"');
    }
    final negative = match.group(1) == '-';
    final whole = match.group(2)!;
    final frac = match.group(3) ?? '';
    final padded = frac.padRight(scale + 1, '0');
    final kept = scale == 0 ? '' : padded.substring(0, scale);
    var minor = BigInt.parse('$whole$kept');
    if (padded.length > scale) {
      final nextDigit = int.parse(padded[scale]);
      if (nextDigit >= 5) {
        minor += BigInt.one;
      }
    }
    if (negative) minor = -minor;
    return Money.fromMinorUnits(minor, scale: scale, currency: currency);
  }

  /// Exact integer value in the smallest currency unit (for example cents).
  final BigInt minorUnits;

  /// Number of decimal digits (for example `2` for cents, `3` for KWD/BHD).
  final int scale;

  /// ISO-style currency code.
  final String currency;

  /// Whether [minorUnits] is zero.
  bool get isZero => minorUnits == BigInt.zero;

  /// Whether [minorUnits] is strictly positive.
  bool get isPositive => minorUnits > BigInt.zero;

  /// Whether [minorUnits] is strictly negative.
  bool get isNegative => minorUnits < BigInt.zero;

  /// Absolute monetary amount.
  Money abs() => isNegative
      ? Money.fromMinorUnits(-minorUnits, scale: scale, currency: currency)
      : this;

  /// Negates this monetary amount.
  Money operator -() =>
      Money.fromMinorUnits(-minorUnits, scale: scale, currency: currency);

  /// Adds two amounts with identical [currency] and [scale].
  Money operator +(Money other) {
    _checkCompatible(other);
    return Money.fromMinorUnits(
      minorUnits + other.minorUnits,
      scale: scale,
      currency: currency,
    );
  }

  /// Subtracts [other] from this amount (requires identical [currency] and [scale]).
  Money operator -(Money other) {
    _checkCompatible(other);
    return Money.fromMinorUnits(
      minorUnits - other.minorUnits,
      scale: scale,
      currency: currency,
    );
  }

  /// Multiplies this amount by [factor] and rounds half-away-from-zero.
  ///
  /// [factor] is converted to an exact rational from its shortest decimal
  /// representation (`0.15` becomes `3/20`), and the product is rounded with
  /// integer arithmetic, so large amounts and repeating decimals never lose
  /// precision to `double`.
  Money multiply(num factor) {
    if (!factor.isFinite) {
      throw ArgumentError.value(factor, 'factor', 'Must be finite.');
    }
    final ratio = _rationalFromNum(factor);
    return Money.fromMinorUnits(
      _divideHalfAwayFromZero(minorUnits * ratio.numerator, ratio.denominator),
      scale: scale,
      currency: currency,
    );
  }

  /// Returns `this + tax` for [taxRate] (for example `0.15` for 15% VAT).
  Money addTax(num taxRate) {
    if (!taxRate.isFinite || taxRate < 0) {
      throw ArgumentError.value(
        taxRate,
        'taxRate',
        'Tax rate must be finite and >= 0.',
      );
    }
    return this + multiply(taxRate);
  }

  /// Extracts the tax amount from a tax-inclusive gross amount at [taxRate].
  Money extractTax(num taxRate) => this - netFromGrossTax(taxRate);

  /// Extracts the pre-tax net amount from a tax-inclusive gross amount.
  Money netFromGrossTax(num taxRate) {
    if (!taxRate.isFinite || taxRate <= -1) {
      throw ArgumentError.value(
        taxRate,
        'taxRate',
        'Tax rate must be finite and > -1.',
      );
    }
    // Exact `1 / (1 + rate)` as a rational: no `1 / (1 + 0.15)` rounding.
    final rate = _rationalFromNum(taxRate);
    final denominator = rate.denominator + rate.numerator;
    return Money.fromMinorUnits(
      _divideHalfAwayFromZero(minorUnits * rate.denominator, denominator),
      scale: scale,
      currency: currency,
    );
  }

  /// Splits this amount into [parts] equal shares, distributing any remainder
  /// pennies sequentially so the sum of parts equals `this` exactly.
  List<Money> split(int parts) {
    if (parts <= 0) {
      throw ArgumentError.value(parts, 'parts', 'Must be > 0.');
    }
    return allocate(List<num>.filled(parts, 1));
  }

  /// Allocates this amount across [weights] using largest-remainder rounding
  /// so the allocated shares always sum exactly to [minorUnits].
  ///
  /// All arithmetic is exact integer arithmetic on a common denominator
  /// derived from the decimal representation of each weight, so large amounts
  /// and fractional weights (`0.1`, `0.25`, …) are apportioned without any
  /// `double` precision loss. Remainder ties are resolved in favour of the
  /// lower index, making the result deterministic.
  List<Money> allocate(List<num> weights) {
    if (weights.isEmpty) {
      throw ArgumentError.value(weights, 'weights', 'Must not be empty.');
    }
    // Convert every weight to an exact integer over a common denominator.
    final rationals = <_Rational>[];
    var commonDenominator = BigInt.one;
    for (final w in weights) {
      if (!w.isFinite || w < 0) {
        throw ArgumentError('All weights must be finite and non-negative.');
      }
      final r = _rationalFromNum(w);
      rationals.add(r);
      final gcd = commonDenominator.gcd(r.denominator);
      commonDenominator = (commonDenominator ~/ gcd) * r.denominator;
    }
    final scaledWeights = [
      for (final r in rationals)
        r.numerator * (commonDenominator ~/ r.denominator),
    ];
    var totalWeight = BigInt.zero;
    for (final w in scaledWeights) {
      totalWeight += w;
    }
    if (totalWeight <= BigInt.zero) {
      throw ArgumentError('Sum of weights must be > 0.');
    }

    final negative = minorUnits.isNegative;
    final absTotal = minorUnits.abs();
    final shares = List<BigInt>.filled(weights.length, BigInt.zero);
    final remainders = <({int index, BigInt remainder})>[];
    var allocated = BigInt.zero;

    for (var i = 0; i < weights.length; i++) {
      // Exact share = absTotal * w_i / totalWeight; floor and keep the exact
      // remainder numerator (same denominator for every share).
      final numerator = absTotal * scaledWeights[i];
      final floored = numerator ~/ totalWeight;
      shares[i] = floored;
      allocated += floored;
      remainders.add((index: i, remainder: numerator % totalWeight));
    }

    // Largest-remainder apportionment: leftover minor units go to the shares
    // with the biggest fractional part, ties broken by lower index.
    final leftover = (absTotal - allocated).toInt();
    remainders.sort((a, b) {
      final byRemainder = b.remainder.compareTo(a.remainder);
      if (byRemainder != 0) return byRemainder;
      return a.index.compareTo(b.index);
    });
    for (var i = 0; i < leftover; i++) {
      final target = remainders[i % remainders.length].index;
      shares[target] += BigInt.one;
    }

    return [
      for (final s in shares)
        Money.fromMinorUnits(
          negative ? -s : s,
          scale: scale,
          currency: currency,
        ),
    ];
  }

  /// Approximate `double` major-unit representation for display/charts.
  double toDouble() => minorUnits.toDouble() / math.pow(10, scale);

  /// Exact decimal string formatted to [scale] decimal places.
  String toDecimalString() {
    final sign = isNegative ? '-' : '';
    final absStr = minorUnits.abs().toString();
    if (scale == 0) return '$sign$absStr';
    final padded = absStr.padLeft(scale + 1, '0');
    final splitAt = padded.length - scale;
    return '$sign${padded.substring(0, splitAt)}.${padded.substring(splitAt)}';
  }

  void _checkCompatible(Money other) {
    if (currency != other.currency || scale != other.scale) {
      throw ArgumentError(
        'Incompatible Money operands: '
        '$currency(scale=$scale) vs ${other.currency}(scale=${other.scale}).',
      );
    }
  }

  // Hoisted out of `Money.parse` because parsing runs once per money value
  // and allocating the same pattern on every call adds avoidable garbage.
  static final RegExp _parsePattern = RegExp(r'^([+-]?)(\d+)(?:\.(\d+))?$');

  static void _validateScaleAndCurrency(int scale, String currency) {
    if (scale < 0 || scale > 12) {
      throw ArgumentError.value(scale, 'scale', 'Must be in [0, 12].');
    }
    if (currency.trim().isEmpty) {
      throw ArgumentError.value(currency, 'currency', 'Must not be empty.');
    }
  }

  /// Converts any finite [num] into an exact rational using its shortest
  /// decimal representation (`0.15` → `3/20`, `-1.25` → `-5/4`).
  ///
  /// For `int` values the conversion is trivially exact. For `double` values
  /// `toString()` yields the shortest decimal string that round-trips to the
  /// same double, which is the decimal the caller wrote — avoiding the binary
  /// expansion of e.g. `0.1`.
  static _Rational _rationalFromNum(num value) {
    if (value is int) {
      return _Rational(BigInt.from(value), BigInt.one);
    }
    var text = value.toString();
    // Normalise scientific notation (for example `1.5e-7`) into plain digits.
    final lowerExp = text.indexOf('e');
    final expIndex = lowerExp >= 0 ? lowerExp : text.indexOf('E');
    var exponent = 0;
    if (expIndex >= 0) {
      exponent = int.parse(text.substring(expIndex + 1));
      text = text.substring(0, expIndex);
    }
    final negative = text.startsWith('-');
    if (negative) text = text.substring(1);
    final dot = text.indexOf('.');
    var digits = dot >= 0 ? text.replaceFirst('.', '') : text;
    var fractionDigits = dot >= 0 ? text.length - dot - 1 : 0;
    fractionDigits -= exponent;
    if (fractionDigits < 0) {
      digits = digits + '0' * -fractionDigits;
      fractionDigits = 0;
    }
    var numerator = BigInt.parse(digits);
    if (negative) numerator = -numerator;
    final denominator = BigInt.from(10).pow(fractionDigits);
    final gcd = numerator.abs().gcd(denominator);
    return _Rational(numerator ~/ gcd, denominator ~/ gcd);
  }

  /// Divides [numerator] by [denominator] and rounds half-away-from-zero.
  ///
  /// [denominator] must be positive. Pure integer arithmetic — no `double`.
  static BigInt _divideHalfAwayFromZero(BigInt numerator, BigInt denominator) {
    final negative = numerator.isNegative;
    final abs = numerator.abs();
    final quotient = abs ~/ denominator;
    final remainder = abs % denominator;
    // Round up when the fractional part is >= 0.5 (2 * remainder >= denom).
    final rounded = (remainder * BigInt.two >= denominator)
        ? quotient + BigInt.one
        : quotient;
    return negative ? -rounded : rounded;
  }

  @override
  int compareTo(Money other) {
    _checkCompatible(other);
    return minorUnits.compareTo(other.minorUnits);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Money &&
          runtimeType == other.runtimeType &&
          minorUnits == other.minorUnits &&
          scale == other.scale &&
          currency == other.currency;

  @override
  int get hashCode => Object.hash(minorUnits, scale, currency);

  @override
  String toString() => '${toDecimalString()} $currency';
}

/// Exact rational number (`numerator / denominator`, denominator > 0).
@immutable
class _Rational {
  const _Rational(this.numerator, this.denominator);

  final BigInt numerator;
  final BigInt denominator;
}
