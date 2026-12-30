import 'dart:math' as math;

import 'package:logixa_math/logixa_math.dart';
import 'package:test/test.dart';

void main() {
  group('Reference mathematical accuracy & stability', () {
    test('Distributions.normalInvCdf matches Acklam/SciPy reference vectors '
        'and roundtrips normalCdf', () {
      expect(Distributions.normalInvCdf(0.5), closeTo(0.0, 1e-12));
      expect(
        Distributions.normalInvCdf(0.975),
        closeTo(1.959963984540054, 1e-8),
      );
      expect(
        Distributions.normalInvCdf(0.025),
        closeTo(-1.959963984540054, 1e-8),
      );
      expect(
        Distributions.normalInvCdf(0.9999),
        closeTo(3.7190164854556804, 1e-8),
      );

      for (final p in <double>[1e-7, 1e-4, 0.01, 0.25, 0.75, 0.99, 1 - 1e-7]) {
        final z = Distributions.normalInvCdf(p);
        final roundtrip = Distributions.normalCdf(z);
        expect(roundtrip, closeTo(p, 1e-7));
      }
    });

    test('logGamma and gammaPdf match exact integer factorial identities', () {
      expect(math.exp(Distributions.logGamma(6)), closeTo(120.0, 1e-9));
      expect(math.exp(Distributions.logGamma(1)), closeTo(1.0, 1e-12));
      expect(Distributions.gammaPdf(0, 1, 2), closeTo(0.5, 1e-12));
    });

    test(
      'Matrix.solve satisfies ||Ax - b||_2 < 1e-10 on non-trivial systems',
      () {
        final a = Matrix.fromRows(const [
          [4.0, -1.0, 0.0, 2.0],
          [-1.0, 5.0, -1.0, 0.0],
          [0.0, -1.0, 6.0, -2.0],
          [2.0, 0.0, -2.0, 7.0],
        ]);
        final b = Vector(const [12.0, 5.0, -3.0, 9.0]);
        final x = a.solve(b);
        expect(x, isNotNull);

        final residual = a.multiplyVector(x!) - b;
        expect(residual.magnitude, lessThan(1e-10));
      },
    );

    test('Stats.stdDev handles large-offset datasets within precision', () {
      const offset = 1e8;
      final shifted = <double>[
        offset + 1.0,
        offset + 2.0,
        offset + 3.0,
        offset + 4.0,
        offset + 5.0,
      ];
      expect(Stats.stdDev(shifted), closeTo(math.sqrt(2), 1e-6));
      expect(Stats.sampleStdDev(shifted), closeTo(math.sqrt(2.5), 1e-6));
    });

    test('Distance.vincenty matches known WGS-84 geodesic benchmarks', () {
      final lhrJfk = Distance.vincenty(51.5074, -0.1278, 40.7128, -74.0060);
      expect(lhrJfk, closeTo(5585.23, 0.5));

      final reverse = Distance.vincenty(40.7128, -74.0060, 51.5074, -0.1278);
      expect((lhrJfk - reverse).abs(), lessThan(1e-9));

      final eqOneDeg = Distance.vincenty(0, 0, 0, 1);
      expect(eqOneDeg, closeTo(111.3195, 0.01));
    });

    test(
      'Polygon.geodesicArea matches spherical Chamberlain-Duquette integral',
      () {
        // Exact integral for [0,1]x[0,1] deg on R = 6,371,000 m is ~1.2363718e10 m^2.
        final areaSqMeters = Polygon.geodesicArea(const [
          {'lat': 0.0, 'lon': 0.0},
          {'lat': 0.0, 'lon': 1.0},
          {'lat': 1.0, 'lon': 1.0},
          {'lat': 1.0, 'lon': 0.0},
        ]);
        expect(areaSqMeters, closeTo(12363718145.18, 100.0));
      },
    );

    test('Finance.xirr yields cash-flow NPV near zero at solved rate', () {
      final dates = <DateTime>[
        DateTime.utc(2026),
        DateTime.utc(2026, 4),
        DateTime.utc(2026, 9, 15),
        DateTime.utc(2027),
      ];
      final flows = <double>[-10000, 2500, 4200, 4800];
      final rate = Finance.xirr(flows, dates);
      expect(rate, isNotNull);

      final npv = Finance.xnpv(flows, dates, rate!);
      expect(npv.abs(), lessThan(1e-6));
    });

    test('Finance.xirrAll & xirrWithDiagnostics detect multi-root schedules '
        'and non-convergent inputs', () {
      final dates = <DateTime>[
        DateTime.utc(2026),
        DateTime.utc(2026).add(const Duration(days: 365)),
        DateTime.utc(2026).add(const Duration(days: 730)),
      ];
      const doubleRootFlows = <double>[-100, 230, -132];
      final diag = Finance.xirrWithDiagnostics(doubleRootFlows, dates);
      expect(diag.hasRoot, isTrue);
      expect(diag.hasMultipleRoots, isTrue);
      expect(diag.roots, hasLength(2));
      expect(diag.roots[0], closeTo(0.10, 1e-6));
      expect(diag.roots[1], closeTo(0.20, 1e-6));
      expect(diag.iterations, greaterThan(0));

      final sameSign = Finance.xirrWithDiagnostics(const [
        100,
        200,
      ], dates.take(2).toList());
      expect(sameSign.hasRoot, isFalse);
      expect(sameSign.failureReason, isNotNull);

      // Closely spaced roots (0.10 and 0.11) separated by 0.01 must both be found.
      final closeRoots = Finance.xirrWithDiagnostics(const [
        -100,
        221,
        -122.1,
      ], dates);
      expect(closeRoots.hasRoot, isTrue);
      expect(closeRoots.hasMultipleRoots, isTrue);
      expect(closeRoots.roots, hasLength(2));
      expect(closeRoots.roots[0], closeTo(0.10, 1e-4));
      expect(closeRoots.roots[1], closeTo(0.11, 1e-4));

      // Scaling all cash flows must not change the tangent root detection:
      // the residual threshold is relative to the sum of absolute flows.
      final scaledTangent = Finance.xirrWithDiagnostics(const [
        -100000,
        220000,
        -121000,
      ], dates);
      expect(scaledTangent.hasRoot, isTrue);
      expect(scaledTangent.roots.first, closeTo(0.10, 1e-3));

      // The 2.0 grid endpoint is explicit and contiguous with the tail.
      final exactTwo = Finance.xirrWithDiagnostics(const [
        -100,
        600,
        -900,
      ], dates);
      expect(exactTwo.hasRoot, isTrue);
      expect(exactTwo.roots.any((r) => (r - 2.0).abs() < 1e-4), isTrue);

      // Tangent double root (NPV touches 0 at r = 0.10 without crossing 0).
      final tangentRoot = Finance.xirrWithDiagnostics(const [
        -100,
        220,
        -121,
      ], dates);
      expect(tangentRoot.hasRoot, isTrue);
      expect(tangentRoot.roots.first, closeTo(0.10, 1e-3));

      // Roots across the 0.5 / 2.0 grid boundaries: the adaptive grid must
      // stay contiguous, otherwise a valid schedule with a root just above
      // 50% (e.g. 51%) is reported as "no root".
      for (final (flows, expectedRate) in <(List<double>, double)>[
        (const [-100, 302, -228.01], 0.51),
        (const [-100, 400, -400], 1.0),
        (const [-100, 600, -900], 2.0),
      ]) {
        final boundary = Finance.xirrWithDiagnostics(flows, dates);
        expect(boundary.hasRoot, isTrue, reason: 'flows=$flows');
        expect(
          boundary.roots.any((r) => (r - expectedRate).abs() < 1e-4),
          isTrue,
          reason: 'flows=$flows roots=${boundary.roots}',
        );
      }
    });

    test('Money minor-unit allocation conserves total across prime splits', () {
      for (final cents in <int>[1, 2, 10, 99, 100, 10007, 99999999]) {
        final money = Money.fromMinorUnits(BigInt.from(cents));
        for (final ways in <int>[2, 3, 7, 13]) {
          final shares = money.split(ways);
          expect(shares, hasLength(ways));
          final recomposed = shares.fold<BigInt>(
            BigInt.zero,
            (sum, part) => sum + part.minorUnits,
          );
          expect(recomposed, equals(money.minorUnits));
        }
      }
    });
  });
}
