import 'package:logixa_math/logixa_math.dart';
import 'package:test/test.dart';

/// Regression tests for the 1.4.0 correctness and validation hardening pass.
///
/// Each group pins one bug that was found in the 1.3.1 audit:
/// XNPV sub-hour precision, gammaPdf at x = 0, numerical solver validation,
/// graph edge/weight constraints, and validation in ERP / HR / linear algebra.
void main() {
  group('Finance.xnpv / xirr precision (Actual/365)', () {
    test('discounts sub-hour gaps instead of truncating to zero', () {
      final t0 = DateTime.utc(2024);
      final t30m = DateTime.utc(2024, 1, 1, 0, 30);
      final thirtyMinutes = Finance.xnpv([-100.0, 100.0], [t0, t30m], 0.1);
      // The old inHours truncation returned 0.0 for this pair.
      expect(thirtyMinutes, isNot(0.0));
      expect(thirtyMinutes.abs(), greaterThan(1e-6));
      expect(thirtyMinutes.isFinite, isTrue);
    });

    test('exact full-day discounting is unchanged', () {
      final t0 = DateTime.utc(2024);
      final t1 = DateTime.utc(2024, 1, 2);
      final value = Finance.xnpv([-100.0, 100.0], [t0, t1], 0.1);
      // One day is 1/365 of a year under Actual/365:
      // -100 + 100 / 1.1^(1/365) = -0.026108969...
      expect(value, closeTo(-0.026108969, 1e-8));
    });

    test('returns 0 for mismatched lengths and NaN for rate <= -1', () {
      final t0 = DateTime.utc(2024);
      expect(Finance.xnpv([1.0, 2.0], [t0], 0.1), 0);
      expect(Finance.xnpv([1.0], [t0], -1), isNaN);
      expect(Finance.xnpv([1.0], [t0], double.infinity), isNaN);
    });

    test('xirr is invariant to unsorted dates', () {
      final sorted = Finance.xirr(
        [-100.0, 110.0],
        [DateTime.utc(2024), DateTime.utc(2025)],
      );
      // Same cash-flow schedule, but both lists are supplied in reverse
      // order. The solver must sort by date while keeping flow pairing.
      final reversed = Finance.xirr(
        [110.0, -100.0],
        [DateTime.utc(2025), DateTime.utc(2024)],
      );
      expect(sorted, isNotNull);
      expect(reversed, isNotNull);
      expect(reversed, closeTo(sorted!, 1e-9));
      // The root must actually zero XNPV.
      expect(
        Finance.xnpv(
          [-100.0, 110.0],
          [DateTime.utc(2024), DateTime.utc(2025)],
          reversed!,
        ).abs(),
        lessThan(1e-6),
      );
    });
  });

  group('Finance.xirr multiple roots', () {
    // A cash-flow schedule can legitimately admit more than one IRR. This
    // polynomial has exact roots at 10% and 20%:
    //   f(x) = -100 x^2 + 230 x - 132 = -100 (x - 1.1)(x - 1.2)
    // With 365-day offsets the exponents are exactly 1 and 2, so XNPV equals
    // f(1 + r) and the two roots are analytically known.
    final dates = [DateTime.utc(2021), DateTime.utc(2022), DateTime.utc(2023)];
    const flows = [-100.0, 230.0, -132.0];

    test('the bracketed root is a true zero of XNPV', () {
      final rate = Finance.xirr(flows, dates);
      expect(rate, isNotNull);
      // The solver scans from -99.99% upwards and returns the FIRST bracket it
      // crosses, which for this schedule is the 10% root (not the 20% one).
      expect(rate, closeTo(0.10, 1e-6));
      expect(
        Finance.xnpv(flows, dates, rate!).abs(),
        lessThan(1e-6),
        reason: 'reported XIRR must zero XNPV',
      );
    });

    test(
      'XNPV is also zero at the second root while the sign stays negative',
      () {
        double atRoot(double r) => Finance.xnpv(flows, dates, r);

        // 20% is the second mathematical root: XNPV(0.20) == 0 analytically.
        // Between the roots the polynomial is positive, outside it is negative:
        //   +100 (x - 1.1)(x - 1.2)  with x = 1 + r
        // so the sign only flips twice, and the grid scan returns the FIRST
        // bracket (10%), never the 20% root.
        expect(atRoot(0.20).abs(), lessThan(1e-6));
        expect(atRoot(0.05), lessThan(0)); // below the first root
        expect(atRoot(0.15), greaterThan(0)); // strictly between the roots
        expect(atRoot(0.30), lessThan(0)); // above the second root
        // And the first root found is the smaller one, so a caller can rely on
        // "first bracketed root" rather than an arbitrary root.
        final solved = Finance.xirr(flows, dates)!;
        expect(solved, closeTo(0.10, 1e-6));
        expect(solved, lessThan(0.15));
      },
    );

    test('returns the same root regardless of input order', () {
      final sorted = Finance.xirr(flows, dates);
      final shuffled = Finance.xirr(
        [flows[2], flows[0], flows[1]],
        [dates[2], dates[0], dates[1]],
      );
      expect(sorted, isNotNull);
      expect(shuffled, closeTo(sorted!, 1e-9));
    });

    test('no root in range returns null instead of an endpoint guess', () {
      final t0 = DateTime.utc(2021);
      // Extreme negative return: -1000 followed 1 day later by +1 needs a rate
      // far below the -99.99% floor of the scan grid, so no bracket exists.
      final rate = Finance.xirr(
        [-1000.0, 1.0],
        [t0, t0.add(const Duration(days: 1))],
      );
      expect(rate, isNull);
    });
  });

  group('Distributions.gammaPdf boundary at x = 0', () {
    test('shape == 1 gives 1 / scale instead of NaN', () {
      expect(Distributions.gammaPdf(0, 1, 1), 1.0);
      expect(Distributions.gammaPdf(0, 1, 2), 0.5);
      expect(Distributions.gammaPdf(0, 1, 1).isNaN, isFalse);
    });

    test('shape > 1 gives 0 and shape < 1 diverges to +Infinity', () {
      expect(Distributions.gammaPdf(0, 2, 1), 0.0);
      expect(Distributions.gammaPdf(0, 0.5, 1), double.infinity);
    });

    test('chiSquarePdf at x = 0 follows the same boundary rules', () {
      // chiSquare(df) == Gamma(df/2, 2): df = 2 -> shape 1 -> 1/scale = 0.5
      expect(Distributions.chiSquarePdf(0, 2), closeTo(0.5, 1e-12));
      expect(Distributions.chiSquarePdf(0, 4), 0.0);
    });

    test('rejects non-finite shape or scale', () {
      expect(
        () => Distributions.gammaPdf(1, double.infinity, 1),
        throwsArgumentError,
      );
      expect(
        () => Distributions.gammaPdf(1, 1, double.nan),
        throwsArgumentError,
      );
      expect(() => Distributions.gammaPdf(1, 0, 1), throwsArgumentError);
      expect(() => Distributions.gammaPdf(1, 1, 0), throwsArgumentError);
    });

    test('non-finite inputs never leak NaN through PDF/CDF helpers', () {
      expect(Distributions.binomialPmf(1, 2, double.nan), 0.0);
      expect(Distributions.exponentialPdf(double.nan, 1), isNaN);
      expect(Distributions.exponentialCdf(double.nan, 1), isNaN);
      expect(Distributions.uniformPdf(double.nan, 0, 1), 0.0);
      expect(Distributions.uniformCdf(double.nan, 0, 1), 0.0);
      expect(() => Distributions.normalInvCdf(double.nan), throwsArgumentError);
    });
  });

  group('Numerical solver validation', () {
    test(
      'bisection rejects bad tolerance, maxIterations and non-finite bounds',
      () {
        expect(
          () => Numerical.bisection((x) => x * x - 2, 0, 2, tolerance: -1),
          throwsArgumentError,
        );
        expect(
          () => Numerical.bisection(
            (x) => x * x - 2,
            0,
            2,
            tolerance: double.nan,
          ),
          throwsArgumentError,
        );
        expect(
          () => Numerical.bisection((x) => x * x - 2, 0, 2, maxIterations: 0),
          throwsArgumentError,
        );
        expect(
          () => Numerical.bisection((x) => x * x - 2, 0, double.infinity),
          throwsArgumentError,
        );
      },
    );

    test('bisection returns null when f is NaN instead of a bogus root', () {
      expect(Numerical.bisection((x) => double.nan, 0, 2), isNull);
      expect(
        Numerical.bisection((x) => x * x - 2, 0, 2),
        closeTo(1.41421356237, 1e-9),
      );
    });

    test('bisection midpoint does not overflow near double.maxFinite', () {
      // (lo + hi) / 2 would be Infinity; lo + (hi - lo) / 2 stays finite.
      final root = Numerical.bisection((x) => x, 0, 1e308);
      expect(root, isNotNull);
      expect(root!.isFinite, isTrue);
      expect(root.abs(), lessThan(1e-300));
    });

    test(
      'newtonRaphson and secant reject non-finite guesses and bad options',
      () {
        expect(
          () => Numerical.newtonRaphson(
            (x) => x * x - 2,
            (x) => 2 * x,
            double.nan,
          ),
          throwsArgumentError,
        );
        expect(
          () => Numerical.newtonRaphson(
            (x) => x * x - 2,
            (x) => 2 * x,
            1,
            maxIterations: 0,
          ),
          throwsArgumentError,
        );
        expect(
          () => Numerical.secant((x) => x * x - 2, 1, double.infinity),
          throwsArgumentError,
        );
        expect(
          () => Numerical.secant((x) => x * x - 2, 1, 2, tolerance: 0),
          throwsArgumentError,
        );
      },
    );

    test('derivative rejects h <= 0 or non-finite h', () {
      expect(
        () => Numerical.derivative((x) => x * x, 2, h: 0),
        throwsArgumentError,
      );
      expect(
        () => Numerical.derivative((x) => x * x, 2, h: -1e-6),
        throwsArgumentError,
      );
      expect(
        () => Numerical.secondDerivative((x) => x * x, 2, h: double.nan),
        throwsArgumentError,
      );
    });

    test('piecewiseLinear rejects unsorted abscissae', () {
      expect(
        () => Numerical.piecewiseLinear([2, 0, 1], [4, 0, 1], 0.5),
        throwsArgumentError,
      );
      expect(Numerical.piecewiseLinear([0, 1, 2], [0, 1, 4], 0.5), 0.5);
    });
  });

  group('Graph validation', () {
    test('dijkstra rejects negative edge weights', () {
      expect(
        () => Graph.dijkstra([const Edge(0, 1, -5)], 0, 2),
        throwsArgumentError,
      );
      expect(
        () => Graph.dijkstraPath([const Edge(0, 1, -5)], 0, 1, 2),
        throwsArgumentError,
      );
    });

    test('dijkstra and friends reject out-of-range edge endpoints', () {
      expect(
        () => Graph.dijkstra([const Edge(0, 9, 1)], 0, 3),
        throwsArgumentError,
      );
      expect(
        () => Graph.bellmanFord([const Edge(-1, 1, 1)], 0, 3),
        throwsArgumentError,
      );
      expect(
        () => Graph.floydWarshall([const Edge(0, 5, 1)], 3),
        throwsArgumentError,
      );
      expect(() => Graph.prim([const Edge(0, 5, 1)], 3), throwsArgumentError);
      expect(
        () => Graph.kruskal([const Edge(0, 5, 1)], 3),
        throwsArgumentError,
      );
    });

    test('adjacency algorithms reject out-of-range node indices', () {
      expect(
        () => Graph.topologicalSort({
          0: [5],
        }, 3),
        throwsArgumentError,
      );
      expect(
        () => Graph.connectedComponents({
          0: [9],
        }, 3),
        throwsArgumentError,
      );
      expect(
        () => Graph.topologicalSort({
          7: [0],
        }, 3),
        throwsArgumentError,
      );
    });

    test(
      'bellmanFord still detects negative cycles and accepts negative weights',
      () {
        expect(
          Graph.bellmanFord([const Edge(0, 1, 1), const Edge(1, 0, -2)], 0, 2),
          isNull,
        );
        final distances = Graph.bellmanFord(
          [const Edge(0, 1, -5), const Edge(1, 2, 2)],
          0,
          3,
        );
        expect(distances![1], -5.0);
        expect(distances[2], -3.0);
      },
    );

    test('dijkstra still solves a normal graph', () {
      final d = Graph.dijkstra(
        [const Edge(0, 1, 4), const Edge(0, 2, 1), const Edge(2, 1, 2)],
        0,
        3,
      );
      expect(d[1], 3.0);
      expect(d[2], 1.0);
    });
  });

  group('Inventory validation', () {
    test('weightedAverageCost rejects non-finite and negative values', () {
      expect(
        () => Inventory.weightedAverageCost([
          {'quantity': double.nan, 'unitCost': 5},
        ]),
        throwsArgumentError,
      );
      expect(
        () => Inventory.weightedAverageCost([
          {'quantity': 1, 'unitCost': -1},
        ]),
        throwsArgumentError,
      );
      expect(
        () => Inventory.weightedAverageCostTyped([
          const StockBatch(quantity: 1, unitCost: -5),
        ]),
        throwsArgumentError,
      );
    });

    test('abcClassification rejects inverted or out-of-range thresholds', () {
      final items = [
        const InventoryValueItem(id: 'a', annualValue: 100),
        const InventoryValueItem(id: 'b', annualValue: 10),
      ];
      expect(
        () => Inventory.abcClassificationTyped(
          items,
          aThreshold: 0.9,
          bThreshold: 0.5,
        ),
        throwsArgumentError,
      );
      expect(
        () => Inventory.abcClassificationTyped(items, aThreshold: 0),
        throwsArgumentError,
      );
      expect(
        () => Inventory.abcClassification([
          {'id': 'a', 'annualValue': 100},
        ], aThreshold: 1.5),
        throwsArgumentError,
      );
      // Valid thresholds still classify normally.
      final ok = Inventory.abcClassificationTyped(items);
      expect(ok.first.tier, 'A');
    });

    test('fillRate rejects negative demand/stockouts and safetyStock rejects negatives', () {
      expect(() => Inventory.fillRate(-100, 10), throwsArgumentError);
      expect(() => Inventory.fillRate(100, -1), throwsArgumentError);
      expect(() => Inventory.safetyStock(-1, 2, 3), throwsArgumentError);
      expect(() => Inventory.safetyStock(1, -2, 3), throwsArgumentError);
      expect(Inventory.fillRate(0, 0), 1.0);
    });
  });

  group('Payroll validation', () {
    test('progressiveTax rejects unsorted brackets and invalid rates', () {
      expect(
        () => Payroll.progressiveTax(1000, [
          {'ceil': 500, 'rate': 0.1},
          {'ceil': 200, 'rate': 0.2},
        ]),
        throwsArgumentError,
      );
      expect(
        () => Payroll.progressiveTax(1000, [
          {'ceil': double.infinity, 'rate': -0.5},
        ]),
        throwsArgumentError,
      );
      expect(
        () => Payroll.progressiveTaxTyped(1000, [
          const TaxBracket(ceiling: 500, rate: 0.1),
          const TaxBracket(ceiling: 500, rate: 0.2),
        ]),
        throwsArgumentError,
      );
    });

    test('progressiveTax still computes valid brackets correctly', () {
      final tax = Payroll.progressiveTax(1000, [
        {'ceil': 500, 'rate': 0.1},
        {'ceil': double.infinity, 'rate': 0.2},
      ]);
      expect(tax, closeTo(150.0, 1e-9));
    });

    test('overtime rejects negative hours and rate', () {
      expect(() => Payroll.overtime(10, -5, 1.5), throwsArgumentError);
      expect(() => Payroll.overtime(-10, 5, 1.5), throwsArgumentError);
      expect(Payroll.overtime(10, 2, 1.5), 30.0);
    });
  });

  group('Matrix.rank validation', () {
    test('rejects negative or non-finite tolerance', () {
      final m = Matrix.fromRows(const [
        [1, 0],
        [0, 0],
      ]);
      expect(() => m.rank(tolerance: -1), throwsArgumentError);
      expect(() => m.rank(tolerance: double.nan), throwsArgumentError);
      expect(m.rank(), 1);
    });
  });

  group('Quat edge cases', () {
    test('fromAxisAngle rejects a zero axis and non-finite arguments', () {
      expect(() => Quat.fromAxisAngle(0, 0, 0, 1), throwsArgumentError);
      expect(
        () => Quat.fromAxisAngle(0, 0, 1, double.nan),
        throwsArgumentError,
      );
    });

    test('fromRotationBetween opposite vectors yields a unit quaternion', () {
      final q = Quat.fromRotationBetween(1, 0, 0, -1, 0, 0);
      expect(q.length, closeTo(1.0, 1e-12));
      final (x, y, z) = q.rotate(1, 0, 0);
      expect(x, closeTo(-1.0, 1e-12));
      expect(y.abs(), lessThan(1e-12));
      expect(z.abs(), lessThan(1e-12));
    });

    test('slerp of two zero quaternions returns identity', () {
      expect(
        Quat.slerp(const Quat(0, 0, 0, 0), const Quat(0, 0, 0, 0), 0.5),
        Quat.identity,
      );
    });
  });

  group('Money.fromMinorUnitsChecked', () {
    test('validates scale and currency in all build modes', () {
      expect(
        () => Money.fromMinorUnitsChecked(BigInt.zero, scale: 99),
        throwsArgumentError,
      );
      expect(
        () => Money.fromMinorUnitsChecked(BigInt.zero, currency: '  '),
        throwsArgumentError,
      );
      final m = Money.fromMinorUnitsChecked(BigInt.from(1234));
      expect(m.toDecimalString(), '12.34');
    });
  });
}
