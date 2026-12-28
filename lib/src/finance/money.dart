import 'dart:math' as math;

import 'package:meta/meta.dart';

/// Immutable fixed-point monetary value backed by [BigInt] minor units.
///
/// Prevents IEEE-754 floating-point drift in invoices, VAT calculations,
/// payroll ledgers, and multi-way split allocations.
@immutable
class Money implements Comparable<Money> {
  /// Creates a monetary amount from exact integer [minorUnits].
  const Money.fromMinorUnits(
    this.minorUnits, {
    this.scale = 2,
    this.currency = 'USD',
  }) : assert(scale >= 0 && scale <= 12, 'scale must be in [0, 12]');

  /// Creates a zero amount for [currency] and [scale].
  factory Money.zero({int scale = 2, String currency = 'USD'}) =>
      Money.fromMinorUnits(BigInt.zero, scale: scale, currency: currency);

  /// Creates a monetary amount from a decimal [num], rounding half-away-from-zero.
  factory Money.fromMajor(
    num amount, {
    int scale = 2,
    String currency = 'USD',
  }) {
    if (!amount.isFinite) {
      throw ArgumentError.value(amount, 'amount', 'Must be finite.');
    }
    _validateScaleAndCurrency(scale, currency);
    final factor = math.pow(10, scale).toDouble();
    final scaled = amount.toDouble() * factor;
    final nudged = scaled + (amount >= 0 ? 1e-9 : -1e-9);
    return Money.fromMinorUnits(
      BigInt.from(nudged.round()),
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
    final match = RegExp(r'^([+-]?)(\d+)(?:\.(\d+))?$').firstMatch(trimmed);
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
  Money multiply(num factor) {
    if (!factor.isFinite) {
      throw ArgumentError.value(factor, 'factor', 'Must be finite.');
    }
    final product = minorUnits.toDouble() * factor.toDouble();
    final nudged = product + (product >= 0 ? 1e-9 : -1e-9);
    return Money.fromMinorUnits(
      BigInt.from(nudged.round()),
      scale: scale,
      currency: currency,
    );
  }

  /// Returns `this + tax` for [taxRate] (for example `0.15` for 15% VAT).
  Money addTax(double taxRate) {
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
  Money extractTax(double taxRate) => this - netFromGrossTax(taxRate);

  /// Extracts the pre-tax net amount from a tax-inclusive gross amount.
  Money netFromGrossTax(double taxRate) {
    if (!taxRate.isFinite || taxRate <= -1) {
      throw ArgumentError.value(
        taxRate,
        'taxRate',
        'Tax rate must be finite and > -1.',
      );
    }
    return multiply(1 / (1 + taxRate));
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
  List<Money> allocate(List<num> weights) {
    if (weights.isEmpty) {
      throw ArgumentError.value(weights, 'weights', 'Must not be empty.');
    }
    var totalWeight = 0.0;
    for (final w in weights) {
      if (!w.isFinite || w < 0) {
        throw ArgumentError('All weights must be finite and non-negative.');
      }
      totalWeight += w.toDouble();
    }
    if (totalWeight <= 0) {
      throw ArgumentError('Sum of weights must be > 0.');
    }

    final negative = minorUnits.isNegative;
    final absTotal = minorUnits.abs();
    final shares = List<BigInt>.filled(weights.length, BigInt.zero);
    final remainders = <({int index, double rem})>[];
    var allocated = BigInt.zero;

    for (var i = 0; i < weights.length; i++) {
      final exact = absTotal.toDouble() * (weights[i].toDouble() / totalWeight);
      final floored = BigInt.from(exact.floor());
      shares[i] = floored;
      allocated += floored;
      remainders.add((index: i, rem: exact - floored.toDouble()));
    }

    final leftover = (absTotal - allocated).toInt();
    remainders.sort((a, b) => b.rem.compareTo(a.rem));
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

  static void _validateScaleAndCurrency(int scale, String currency) {
    if (scale < 0 || scale > 12) {
      throw ArgumentError.value(scale, 'scale', 'Must be in [0, 12].');
    }
    if (currency.trim().isEmpty) {
      throw ArgumentError.value(currency, 'currency', 'Must not be empty.');
    }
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
