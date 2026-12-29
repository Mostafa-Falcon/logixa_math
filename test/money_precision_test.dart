import 'package:logixa_math/logixa_math.dart';
import 'package:test/test.dart';

void main() {
  group('Money precision (exact BigInt/rational arithmetic)', () {
    test('fromMajor is exact for decimal literals and boundary values', () {
      expect(Money.fromMajor(1.005).toDecimalString(), '1.01');
      expect(Money.fromMajor(-1.005).toDecimalString(), '-1.01');
      expect(Money.fromMajor(0.1).toDecimalString(), '0.10');
      expect(Money.fromMajor(0.2).toDecimalString(), '0.20');
      expect(Money.fromMajor(10.005).toDecimalString(), '10.01');
      expect(Money.fromMajor(19.99).toDecimalString(), '19.99');
      expect(Money.fromMajor(0.004).toDecimalString(), '0.00');
      expect(Money.fromMajor(0.005).toDecimalString(), '0.01');
      // The double nearest to 12345678901234567890.12 is
      // 12345678901234567000, and that is exactly what is stored.
      expect(
        Money.fromMajor(12345678901234567890.12).toDecimalString(),
        '12345678901234567000.00',
      );
      // A 19-digit int literal (the max for 64-bit Dart ints) stays exact.
      expect(
        Money.fromMajor(9223372036854775807).toDecimalString(),
        '9223372036854775807.00',
      );
    });

    test('fromMajor handles scientific notation and large integers', () {
      expect(Money.fromMajor(1e-7, scale: 8).toDecimalString(), '0.00000010');
      expect(Money.fromMajor(1.5e3).toDecimalString(), '1500.00');
      expect(Money.fromMajor(1e30).toDecimalString(), '1${'0' * 30}.00');
    });

    test('multiply keeps full precision on huge amounts', () {
      // 10^30 cents * 0.15 = 1.5 * 10^29 cents, exact.
      final huge = Money.fromMinorUnits(BigInt.parse('1${'0' * 30}'));
      final vat = huge.multiply(0.15);
      expect(vat.minorUnits, BigInt.parse('150000000000000000000000000000'));

      // The double 1 / 3 is exactly 0.3333333333333333 (16 digits), so the
      // exact product of (9*10^30 - 1) * 1/3 is computed from that rational
      // and rounded half-away-from-zero to 333333333333333300000000000000.
      final big = Money.fromMinorUnits(BigInt.parse('9' * 30));
      final third = big.multiply(1 / 3);
      expect(third.minorUnits, BigInt.parse('333333333333333300000000000000'));
      // 100.00 * (1/3) = 33.33333333333333 -> 33.33.
      expect(Money.parse('100.00').multiply(1 / 3).toDecimalString(), '33.33');
    });

    test('multiply rounds half-away-from-zero exactly', () {
      // 5 cents * 0.5 = 2.5 cents -> 3 (half away from zero).
      final five = Money.fromMinorUnits(BigInt.from(5));
      expect(five.multiply(0.5).minorUnits, BigInt.from(3));
      expect(five.multiply(-0.5).minorUnits, BigInt.from(-3));
      // 5 cents * 0.1 = 0.5 cents -> 1.
      expect(five.multiply(0.1).minorUnits, BigInt.one);
      // 4 cents * 0.5 = 2 cents exactly.
      expect(
        Money.fromMinorUnits(BigInt.from(4)).multiply(0.5).minorUnits,
        BigInt.two,
      );
      // 100.00 * 0.15 = 15.00 exactly.
      expect(Money.parse('100.00').multiply(0.15).toDecimalString(), '15.00');
      // 1.00 * 0.07 = 0.07 exactly (0.07 is not representable in binary).
      expect(Money.parse('1.00').multiply(0.07).toDecimalString(), '0.07');
      // 0.10 * 3 = 0.30 exactly.
      expect(Money.parse('0.10').multiply(3).toDecimalString(), '0.30');
      // Negative factor.
      expect(Money.parse('100.00').multiply(-0.15).toDecimalString(), '-15.00');
    });

    test('netFromGrossTax and extractTax are exact', () {
      // 115.00 gross at 15% -> 100.00 net exactly.
      final gross = Money.parse('115.00');
      expect(gross.netFromGrossTax(0.15).toDecimalString(), '100.00');
      expect(gross.extractTax(0.15).toDecimalString(), '15.00');
      // 100.00 gross at 15% -> 86.9565... -> 86.96 (half away from zero).
      expect(
        Money.parse('100.00').netFromGrossTax(0.15).toDecimalString(),
        '86.96',
      );
      expect(Money.parse('100.00').extractTax(0.15).toDecimalString(), '13.04');
      // Exact sum invariant: net + tax == gross.
      final net = gross.netFromGrossTax(0.15);
      expect(net + gross.extractTax(0.15), gross);
      // Rejects invalid rates.
      expect(() => gross.netFromGrossTax(-1), throwsArgumentError);
      expect(() => gross.netFromGrossTax(double.nan), throwsArgumentError);
    });

    test('allocate is exact for huge amounts and fractional weights', () {
      // 10^30 cents allocated across [1, 1, 1] -> 333...34 / 333...33 / 333...33.
      final huge = Money.fromMinorUnits(BigInt.parse('1${'0' * 30}'));
      final thirds = huge.allocate([1, 1, 1]);
      // 10^30 / 3 = 30 threes with remainder 1: the first share is
      // 29 threes followed by 4, the other two are 30 threes each.
      const thirtyThrees = '333333333333333333333333333333';
      const firstShare = '333333333333333333333333333334';
      expect(thirds.map((m) => m.minorUnits.toString()).toList(), [
        firstShare,
        thirtyThrees,
        thirtyThrees,
      ]);
      expect(thirds.reduce((a, b) => a + b), huge);

      // Fractional weights 0.1 / 0.2 / 0.7 of 100.00.
      final parts = Money.parse('100.00').allocate([0.1, 0.2, 0.7]);
      expect(parts.map((m) => m.toDecimalString()).toList(), [
        '10.00',
        '20.00',
        '70.00',
      ]);
      expect(parts.reduce((a, b) => a + b), Money.parse('100.00'));

      // 1 cent across 3 equal shares: the single leftover goes to index 0.
      final penny = Money.fromMinorUnits(BigInt.one).allocate([1, 1, 1]);
      expect(penny.map((m) => m.minorUnits).toList(), [
        BigInt.one,
        BigInt.zero,
        BigInt.zero,
      ]);
    });

    test('allocate with zero weights and negative amounts', () {
      final withZero = Money.parse('10.00').allocate([0, 1, 1]);
      expect(withZero.map((m) => m.toDecimalString()).toList(), [
        '0.00',
        '5.00',
        '5.00',
      ]);
      final negative = Money.parse('-10.00').allocate([1, 2, 1]);
      expect(negative.map((m) => m.toDecimalString()).toList(), [
        '-2.50',
        '-5.00',
        '-2.50',
      ]);
      expect(negative.reduce((a, b) => a + b), Money.parse('-10.00'));
    });

    test('split is exact and sum-preserving for huge amounts', () {
      final huge = Money.fromMinorUnits(BigInt.parse('1${'0' * 40}'));
      final parts = huge.split(7);
      expect(parts, hasLength(7));
      expect(parts.reduce((a, b) => a + b), huge);
      // Every share differs by at most one minor unit.
      final min = parts
          .map((m) => m.minorUnits)
          .reduce((a, b) => a < b ? a : b);
      final max = parts
          .map((m) => m.minorUnits)
          .reduce((a, b) => a > b ? a : b);
      expect(max - min, BigInt.one);
    });

    test(
      'large amounts survive repeated multiply and allocate without drift',
      () {
        // 1,000,000.00 compounded at 7% for 3 years, rounded at each step.
        var amount = Money.parse('1000000.00');
        for (var i = 0; i < 3; i++) {
          amount = amount.multiply(1.07);
        }
        expect(amount.toDecimalString(), '1225043.00');

        // Allocation sum invariant on a 50-digit amount with mixed weights.
        final huge = Money.fromMinorUnits(BigInt.parse('1${'0' * 50}'));
        final weights = <num>[1, 2, 3, 0.5, 0.25, 7];
        final allocated = huge.allocate(weights);
        expect(allocated.reduce((a, b) => a + b), huge);
        for (final share in allocated) {
          expect(share.isNegative, isFalse);
        }
      },
    );

    test('double is only used for display', () {
      // toDouble is documented as approximate for display/charts.
      final m = Money.parse('12.34');
      expect(m.toDouble(), closeTo(12.34, 1e-12));
    });

    test('money factories reject invalid scale and currency', () {
      // Every factory path enforces the same invariant; none of them can
      // produce a Money with a negative scale or an empty currency.
      expect(() => Money.fromMajor(1.0, scale: -1), throwsArgumentError);
      expect(() => Money.fromMajor(1.0, scale: 13), throwsArgumentError);
      expect(() => Money.parse('1.00', scale: 13), throwsArgumentError);
      expect(() => Money.zero(scale: -1), throwsArgumentError);
      expect(() => Money.fromMajor(1.0, currency: '   '), throwsArgumentError);
      expect(() => Money.parse('1.00', currency: ''), throwsArgumentError);
      expect(() => Money.zero(currency: '  '), throwsArgumentError);
    });

    test('money factories accept boundary scales 0 and 12', () {
      expect(Money.fromMajor(12, scale: 0).toDecimalString(), '12');
      expect(
        Money.parse('1.234567890123', scale: 12).minorUnits,
        BigInt.parse('1234567890123'),
      );
    });
  });
}
