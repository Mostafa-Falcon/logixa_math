// The snippets below are copied verbatim from README.md, so their formatting
// is intentionally not rewritten to satisfy style lints.
//
// ignore_for_file: prefer_const_literals_to_create_immutables
// Verifies that every Dart snippet in README.md actually compiles and runs.
//
// The snippets are copied verbatim from the README, so this test fails the
// moment the documentation drifts from the public API.
import 'dart:math' as math;

import 'package:logixa_math/logixa_math.dart';
import 'package:test/test.dart';

void main() {
  group('README quick examples', () {
    test('Linear algebra & calculus', () {
      final a = Matrix.fromRows([
        [2, 1],
        [5, 3],
      ]);
      final b = Vector([4, 11]);
      final x = a.solve(b); // Vector([1.0, 2.0]) or null if singular

      expect(x, isNotNull);
      expect(x!.values[0], closeTo(1.0, 1e-9));
      expect(x.values[1], closeTo(2.0, 1e-9));

      final root = Numerical.newtonRaphson((v) => v * v - 2, (v) => 2 * v, 1.5);
      expect(root, closeTo(math.sqrt2, 1e-6));

      final area = Numerical.simpson((v) => v * v, 0, 3); // ≈ 9.0
      expect(area, closeTo(9.0, 1e-9));
    });

    test('Geodesy (WGS-84)', () {
      final km = Distance.vincenty(30.0444, 31.2357, 31.2001, 29.9187);
      expect(km, greaterThan(0));

      final areaSqMeters = Polygon.geodesicArea([
        {'lat': 30.0444, 'lon': 31.2357},
        {'lat': 30.0444, 'lon': 31.2457},
        {'lat': 30.0544, 'lon': 31.2457},
        {'lat': 30.0544, 'lon': 31.2357},
      ]);
      expect(areaSqMeters, greaterThan(0));
    });

    test('Finance, HR & ERP', () {
      final schedule = Finance.amortizationSchedule(100000, 0.06 / 12, 12);
      expect(schedule, isNotEmpty);

      final gratuity = Payroll.endOfServiceGratuity(
        monthlySalary: 10000,
        yearsOfService: 7,
      );
      expect(gratuity.totalGratuity, greaterThan(0));

      final abc = Inventory.abcClassification([
        {'name': 'SKU-A', 'annualValue': 80000},
        {'name': 'SKU-B', 'annualValue': 15000},
        {'name': 'SKU-C', 'annualValue': 5000},
      ]);
      expect(abc, isNotEmpty);
    });

    test('Statistics & Distributions', () {
      final z95 = Distributions.normalInvCdf(0.95); // ≈ 1.64485
      expect(z95, closeTo(1.64485, 1e-4));

      final safety = Inventory.safetyStock(z95, 12.5, 4);
      expect(safety, greaterThan(0));

      final poly = Regression.polynomial([0, 1, 2, 3], [1, 3, 7, 13], 2);
      expect(poly, isNotEmpty);
    });

    test('3-D rotations, FFT & typed loans (1.2.0)', () {
      // Quaternion rotation — no gimbal lock, smooth SLERP between poses.
      final q = Quat.fromAxisAngle(0, 0, 1, math.pi / 2);
      final (x, y, z) = q.rotate(1, 0, 0); // ≈ (0, 1, 0)
      expect(x, closeTo(0, 1e-9));
      expect(y, closeTo(1, 1e-9));
      expect(z, closeTo(0, 1e-9));

      final halfway = Quat.slerp(Quat.identity, q, 0.5);
      expect(halfway, isA<Quat>());

      // FFT / IFFT round trip (zero-pads to the next power of two).
      final (re, im) = Numeric.fft([1, 2, 3, 4]);
      final spectrum = Numeric.magnitudes(re, im);
      expect(spectrum, hasLength(4));

      // Typed loan with interest-only grace periods and a balloon payment.
      const loan = Loan(
        principal: 120000,
        annualRate: 0.18,
        years: 5,
        gracePeriods: 3,
        balloon: 20000,
      );
      final schedule = Finance.loanSchedule(loan);
      expect(schedule, isNotEmpty);
    });

    test('Money rounding policy', () {
      final price = Money.fromMajor(10.005); // 10.01 USD
      expect(price.toDecimalString(), '10.01');
      final vat = price.addTax(0.15); // 11.51 USD
      expect(vat.toDecimalString(), '11.51');
      final parts = Money.fromMajor(100).allocate([1, 1, 1]);
      expect(parts.map((p) => p.toDecimalString()), [
        '33.34',
        '33.33',
        '33.33',
      ]);

      // Exact rational arithmetic: 10^30 cents * 0.15 is exact.
      final huge = Money.fromMinorUnits(BigInt.parse('1${'0' * 30}'));
      expect(
        huge.multiply(0.15).minorUnits,
        BigInt.parse('150000000000000000000000000000'),
      );
    });

    test('Running heavy computations off the UI isolate', () async {
      final a = Matrix.fromRows([
        [2, 1],
        [5, 3],
      ]);
      final b = Vector([4, 11]);
      final signal = [1.0, 2.0, 3.0, 4.0];

      final product = await LxMathAsync.matrixMultiply(a, a);
      expect(product.rows, 2);
      final solution = await LxMathAsync.matrixSolve(
        a,
        b,
      ); // null when singular
      expect(solution, isNotNull);
      final (re, im) = await LxMathAsync.fft(signal);
      expect(re, hasLength(4));
      expect(im, hasLength(4));
    });
  });
}
