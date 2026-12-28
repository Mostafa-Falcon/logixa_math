import 'dart:math';

import 'package:logixa_math/logixa_math.dart';
import 'package:test/test.dart';

void main() {
  group('Numbers (Extended)', () {
    test('rounding edge cases and negative-zero normalization', () {
      expect(Numbers.roundTo(1.005, 2), 1.01);
      expect(Numbers.roundTo(-0.001, 2), 0.0);
      expect(Numbers.roundTo(double.infinity, 2), double.infinity);
      expect(Numbers.roundTo(double.nan, 2).isNaN, isTrue);
      expect(Numbers.bankersRoundTo(-2.5, 0), -2);
      expect(Numbers.bankersRoundTo(-3.5, 0), -4);
    });

    test(
      'big factorial, binomialBig, totient, sieve, divisors, extendedGcd',
      () {
        expect(
          Numbers.factorialBig(25).toString(),
          '15511210043330985984000000',
        );
        expect(Numbers.binomialBig(50, 25), BigInt.parse('126410606437752'));
        expect(Numbers.sieveOfEratosthenes(20), [2, 3, 5, 7, 11, 13, 17, 19]);
        expect(Numbers.divisors(28), [1, 2, 4, 7, 14, 28]);
        expect(Numbers.eulerTotient(9), 6);
        expect(Numbers.isCoprime(14, 15), isTrue);
        expect(Numbers.lcm(-12, 18), 36);

        final eg = Numbers.extendedGcd(-35, 0);
        expect(eg['gcd'], 35);
        expect(-35 * eg['x']! + 0 * eg['y']!, 35);
        expect(() => Numbers.modPow(2, 3, 0), throwsArgumentError);
        expect(() => Numbers.modPow(2, -1, 5), throwsArgumentError);
      },
    );

    test('interpolation, angle conversion, and product', () {
      expect(Numbers.lerp(10, 20, 0.25), 12.5);
      expect(Numbers.inverseLerp(10, 20, 12.5), 0.25);
      expect(Numbers.remap(5, 0, 10, 100, 200), 150);
      expect(Numbers.degToRad(180), closeTo(pi, 1e-12));
      expect(Numbers.radToDeg(pi), closeTo(180, 1e-12));
      expect(Numbers.product([2, 3, 4]), 24);
      expect(Numbers.nearlyEqual(0.1 + 0.2, 0.3), isTrue);
    });
  });

  group('Complex', () {
    test('arithmetic, polar, conjugate, sqrt, exp, log', () {
      const a = Complex(3, 4);
      const b = Complex(1, -2);
      expect(a + b, const Complex(4, 2));
      expect(a - b, const Complex(2, 6));
      expect(a * b, const Complex(11, -2));
      expect((a / b).nearlyEquals(const Complex(-1, 2)), isTrue);
      expect(a.magnitude, 5);
      expect(a.conjugate, const Complex(3, -4));

      final polar = Complex.fromPolar(2, pi / 3);
      expect(polar.magnitude, closeTo(2, 1e-12));
      expect(polar.phase, closeTo(pi / 3, 1e-12));

      expect(const Complex(-1).sqrt().nearlyEquals(Complex.i), isTrue);
      expect(
        const Complex(0, pi).exp().nearlyEquals(const Complex(-1)),
        isTrue,
      );
      expect(Complex.one.log(), Complex.zero);
      expect(() => Complex.zero / Complex.zero, throwsArgumentError);
    });
  });

  group('Vector & Matrix', () {
    test('Vector operations, cross product, projection, similarity', () {
      final v1 = Vector.from3D(1, 0, 0);
      final v2 = Vector.from3D(0, 1, 0);
      expect(v1.dot(v2), 0);
      expect(v1.cross(v2), Vector.from3D(0, 0, 1));
      expect(v1.angleTo(v2), closeTo(pi / 2, 1e-12));
      expect(Vector(const [3, 4]).magnitude, 5);
      expect(Vector(const [3, 4]).normalized().magnitude, closeTo(1, 1e-12));
      expect(
        Vector(const [3, 4]).projectOnto(Vector(const [1, 0])),
        Vector(const [3, 0]),
      );
      expect(
        Vector(const [1, 2]).lerp(Vector(const [3, 6]), 0.5),
        Vector(const [2, 4]),
      );
    });

    test('Matrix determinant, inverse, solve, rank, multiplication', () {
      final a = Matrix.fromRows(const [
        [2, 1],
        [5, 3],
      ]);
      expect(a.determinant(), closeTo(1, 1e-9));
      expect(a.trace, 5);
      final inv = a.inverse()!;
      expect((a * inv).nearlyEquals(Matrix.identity(2)), isTrue);

      final b = Vector(const [4, 11]);
      final x = a.solve(b)!;
      expect(x.nearlyEquals(Vector(const [1, 2])), isTrue);
      expect(a.multiplyVector(x).nearlyEquals(b), isTrue);

      final singular = Matrix.fromRows(const [
        [1, 2],
        [2, 4],
      ]);
      expect(singular.determinant(), 0);
      expect(singular.inverse(), isNull);
      expect(singular.solve(Vector(const [3, 6])), isNull);
      expect(singular.rank(), 1);
    });
  });

  group('Numerical', () {
    test('root finding, integration, differentiation, interpolation', () {
      final bisectionRoot = Numerical.bisection((x) => x * x - 2, 1, 2)!;
      expect(bisectionRoot, closeTo(sqrt2, 1e-9));

      final newtonRoot = Numerical.newtonRaphson(
        (x) => x * x - 2,
        (x) => 2 * x,
        1.5,
      )!;
      expect(newtonRoot, closeTo(sqrt2, 1e-9));

      final secantRoot = Numerical.secant((x) => x * x - 2, 1, 2)!;
      expect(secantRoot, closeTo(sqrt2, 1e-9));

      expect(Numerical.trapezoidal((x) => x * x, 0, 3), closeTo(9, 1e-4));
      expect(Numerical.simpson((x) => x * x * x, 0, 2), closeTo(4, 1e-9));
      expect(Numerical.derivative((x) => x * x, 3), closeTo(6, 1e-6));
      expect(Numerical.secondDerivative((x) => x * x, 3), closeTo(2, 1e-4));

      expect(
        Numerical.lagrangeInterpolate([0, 1, 2], [1, 3, 7], 1.5),
        closeTo(4.75, 1e-9),
      );
      expect(Numerical.piecewiseLinear([0, 10], [0, 100], 2.5), 25);
      expect(Numerical.smoothstep(0, 1, 0.5), 0.5);
      expect(Numerical.smootherstep(0, 1, 0.5), 0.5);
    });
  });

  group('Geo (Distance, Bearing, Polygon)', () {
    test('Distance: haversine, vincenty, boundingBox, pathLength, norms', () {
      // Cairo to Alexandria ~178-180 km
      final hav = Distance.haversine(30.0444, 31.2357, 31.2001, 29.9187);
      final vin = Distance.vincenty(30.0444, 31.2357, 31.2001, 29.9187);
      expect(hav, inInclusiveRange(175, 185));
      expect(vin, inInclusiveRange(175, 185));
      expect(Distance.haversine(0, 0, 0, 180).isNaN, isFalse);

      final box = Distance.boundingBox(30.0444, 31.2357, 10);
      expect(box.contains(const GeoPoint(30.0444, 31.2357)), isTrue);
      expect(box.contains(const GeoPoint(35, 31.2357)), isFalse);

      expect(
        Distance.pathLength(const [
          GeoPoint(0, 0),
          GeoPoint(0, 1),
          GeoPoint(0, 2),
        ]),
        closeTo(2 * Distance.haversine(0, 0, 0, 1), 1e-9),
      );
      expect(Distance.chebyshev([1, 5], [4, 1]), 4);
      expect(Distance.minkowski([0, 0], [3, 4], 2), closeTo(5, 1e-9));
      expect(Distance.cosineDistance([1, 0], [1, 0]), closeTo(0, 1e-9));
    });

    test(
      'Bearing: initial, final, destination, midpoint, crossTrack, rhumb',
      () {
        final brg = Bearing.initialBearing(30, 31, 31, 31);
        expect(brg, closeTo(0, 1e-6));
        final dest = Bearing.destination(30, 31, 90, 100);
        expect(
          Distance.haversine(30, 31, dest['lat']!, dest['lon']!),
          closeTo(100, 1e-6),
        );

        final mid = Bearing.midpoint(0, 0, 0, 10);
        expect(mid['lat'], closeTo(0, 1e-6));
        expect(mid['lon'], closeTo(5, 1e-6));

        final xt = Bearing.crossTrackDistance(1, 5, 0, 0, 0, 10);
        expect(xt.abs(), closeTo(Distance.haversine(0, 5, 1, 5), 0.5));
        expect(Bearing.rhumbBearing(0, 0, 0, 10), closeTo(90, 1e-6));
        expect(
          Bearing.rhumbDistance(0, 0, 0, 10),
          closeTo(Distance.haversine(0, 0, 0, 10), 1),
        );
      },
    );

    test(
      'Polygon: area, perimeter, centroid, contains, isConvex, geodesicArea',
      () {
        final square = [
          {'x': 0.0, 'y': 0.0},
          {'x': 4.0, 'y': 0.0},
          {'x': 4.0, 'y': 4.0},
          {'x': 0.0, 'y': 4.0},
        ];
        expect(Polygon.area(square), 16);
        expect(Polygon.perimeter(square), 16);
        expect(Polygon.centroid(square), {'x': 2.0, 'y': 2.0});
        expect(Polygon.isConvex(square), isTrue);
        expect(Polygon.contains(square, {'x': 2.0, 'y': 2.0}), isTrue);
        expect(
          Polygon.contains(square, {'x': 0.0, 'y': 2.0}),
          isTrue,
        ); // on edge
        expect(Polygon.contains(square, {'x': 5.0, 'y': 2.0}), isFalse);

        final areaSqM = Polygon.geodesicArea([
          {'lat': 0.0, 'lon': 0.0},
          {'lat': 0.0, 'lon': 0.01},
          {'lat': 0.01, 'lon': 0.01},
          {'lat': 0.01, 'lon': 0.0},
        ]);
        expect(areaSqM, greaterThan(1e6));

        // Typed GeoPoint polygon API & antimeridian (±180°) wrap safety
        const geoRect = [
          GeoPoint(0, 179.995),
          GeoPoint(0, -179.995),
          GeoPoint(0.01, -179.995),
          GeoPoint(0.01, 179.995),
        ];
        expect(
          Polygon.geodesicAreaPoints(geoRect),
          closeTo(areaSqM, areaSqM * 0.01),
        );
        expect(
          Polygon.containsGeo(const [
            GeoPoint(0, 0),
            GeoPoint(0, 1),
            GeoPoint(1, 1),
            GeoPoint(1, 0),
          ], const GeoPoint(0.5, 0.5)),
          isTrue,
        );
      },
    );

    test(
      'Geo edge cases: antimeridian boundingBox, coordinate validation, poles',
      () {
        final wrapBox = Distance.boundingBox(0, 179.9, 50);
        expect(wrapBox.crossesAntimeridian, isTrue);
        expect(wrapBox.contains(const GeoPoint(0, 179.95)), isTrue);
        expect(wrapBox.contains(const GeoPoint(0, -179.95)), isTrue);
        expect(wrapBox.contains(const GeoPoint(0, 0)), isFalse);

        expect(const GeoPoint(30, 31).isValid, isTrue);
        expect(const GeoPoint(95, 0).isValid, isFalse);
        expect(const GeoPoint(0, double.nan).isValid, isFalse);

        expect(
          () => Distance.haversine(91, 0, 0, 0),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => Distance.vincenty(0, 181, 0, 0),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => Distance.boundingBox(0, double.nan, 10),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => Distance.boundingBox(0, 0, -5),
          throwsA(isA<ArgumentError>()),
        );

        expect(Bearing.rhumbBearing(90, 0, 89, 10).isFinite, isTrue);
        expect(Bearing.rhumbDistance(90, 0, 89, 10).isFinite, isTrue);
      },
    );
  });

  group('Finance', () {
    test('TVM, NPV, IRR, MIRR, loans, amortization, taxes, depreciation', () {
      expect(Finance.npv([-1000, 300, 400, 500], 0.1), closeTo(-21.0368, 1e-3));
      final irr = Finance.irr([-1000, 300, 400, 500])!;
      expect(Finance.npv([-1000, 300, 400, 500], irr), closeTo(0, 1e-6));
      expect(Finance.irr([100, 200, 300]), isNull);
      expect(Finance.irr([0, 0]), isNull);

      expect(Finance.mirr([-1000, 400, 500, 600], 0.1, 0.12), isNotNull);
      expect(Finance.mirr([-1000], 0.1, 0.1), isNull);

      final schedule = Finance.amortizationSchedule(12000, 0.01, 12);
      expect(schedule.length, 12);
      expect(schedule.last.remainingBalance, closeTo(0, 1e-9));
      expect(
        Finance.remainingBalance(12000, 0.01, 12, 6),
        closeTo(schedule[5].remainingBalance, 1e-6),
      );

      expect(Finance.addTax(100, 0.15), closeTo(115, 1e-9));
      expect(Finance.extractTax(115, 0.15), closeTo(15, 1e-9));
      expect(Finance.netFromGrossTax(115, 0.15), closeTo(100, 1e-9));
      expect(Finance.depreciationSL(10000, 1000, 9), 1000);
      expect(Finance.depreciationDDB(1000, 2000, 5, 1), 0);
      expect(Finance.effectiveAnnualRate(0.12, 12), closeTo(0.126825, 1e-5));
    });
  });

  group('Payroll & Inventory', () {
    test('Payroll progressive tax, gratuity, prorate, social insurance', () {
      final brackets = [
        {'ceil': 1000.0, 'rate': 0.0},
        {'ceil': 3000.0, 'rate': 0.1},
        {'ceil': double.infinity, 'rate': 0.2},
      ];
      expect(Payroll.progressiveTax(2500, brackets), 150);
      expect(Payroll.progressiveTax(-500, brackets), 0);
      expect(Payroll.effectiveTaxRate(2500, brackets), closeTo(0.06, 1e-9));
      expect(Payroll.prorateSalary(3000, 15, 30), 1500);
      expect(
        Payroll.socialInsurance(20000, employeeRate: 0.1, salaryCap: 15000),
        1500,
      );

      final gratuity = Payroll.endOfServiceGratuity(
        monthlySalary: 10000,
        yearsOfService: 7,
      );
      expect(gratuity.totalGratuity, 45000); // 5 * 5000 + 2 * 10000
      final resignGratuity = Payroll.endOfServiceGratuity(
        monthlySalary: 10000,
        yearsOfService: 3,
        isResignation: true,
      );
      expect(resignGratuity.totalGratuity, closeTo(5000, 1e-9));
    });

    test('Inventory EOQ, WAC, non-mutating ABC classification', () {
      expect(Inventory.eoq(1000, 50, 2), closeTo(sqrt(50000), 1e-9));
      expect(
        Inventory.weightedAverageCost([
          {'quantity': 10, 'unitCost': 100},
          {'quantity': 20, 'unitCost': 130},
        ]),
        120,
      );

      final input = [
        {'name': 'Bolt', 'annualValue': 500},
        {'name': 'Engine', 'annualValue': 8500},
        {'name': 'Wheel', 'annualValue': 1000},
      ];
      final classified = Inventory.abcClassification(input);
      // Caller maps must NOT be mutated
      expect(input.first.containsKey('class'), isFalse);
      // Dominant item (>70%) must still be classified as 'A'
      expect(classified.first['name'], 'Engine');
      expect(classified.first['class'], 'A');
      expect(classified[1]['class'], 'B');
      expect(classified[2]['class'], 'C');
    });
  });

  group('Stats, Distributions & Regression (Extended)', () {
    test('Stats advanced metrics, moving averages, Spearman, outliers', () {
      expect(Stats.geometricMean([2, 8]), closeTo(4, 1e-9));
      expect(Stats.harmonicMean([2, 6]), closeTo(3, 1e-9));
      expect(Stats.weightedMean([80, 100], [1, 3]), 95);
      expect(Stats.percentileLinear([10, 20, 30, 40], 25), 17.5);
      expect(Stats.movingAverage([1, 2, 3, 4, 5], 3), [2, 3, 4]);
      expect(Stats.exponentialMovingAverage([10, 20], 0.5), [10, 15]);
      expect(
        Stats.spearmanCorrelation([1, 2, 3, 4], [10, 40, 90, 160]),
        closeTo(1, 1e-9),
      );
      expect(Stats.outliersIqr([1, 2, 3, 4, 5, 100]), [100]);
    });

    test('Distributions normalInvCdf & large-n overflow safety', () {
      expect(Distributions.normalInvCdf(0.95), closeTo(1.644853627, 1e-6));
      expect(Distributions.normalInvCdf(0.5), 0);
      expect(
        Distributions.normalCdf(Distributions.normalInvCdf(0.975)),
        closeTo(0.975, 1e-7),
      );
      // Previously overflowed for k > 20 / n > 62
      expect(Distributions.poissonPmf(50, 50), greaterThan(0));
      expect(Distributions.binomialPmf(50, 100, 0.5), greaterThan(0));
    });

    test('Polynomial regression & error metrics', () {
      // y = 1 + 2x + x^2
      final x = [0.0, 1.0, 2.0, 3.0, 4.0];
      final y = [1.0, 4.0, 9.0, 16.0, 25.0];
      final coeffs = Regression.polynomial(x, y, 2);
      expect(coeffs[0], closeTo(1, 1e-8));
      expect(coeffs[1], closeTo(2, 1e-8));
      expect(coeffs[2], closeTo(1, 1e-8));
      expect(Regression.predictPolynomial(coeffs, 5), closeTo(36, 1e-7));
      expect(Regression.rmse([1, 2], [1, 4]), closeTo(sqrt(2), 1e-9));
    });
  });

  group('Algorithms (Extended)', () {
    test('Sort, Search, DisjointSet, Graph, Strings, DP, Bit, Heap', () {
      expect(Sort.insertionSort([4, 2, 3, 1]), [1, 2, 3, 4]);
      expect(Sort.heapSort([4, 2, 3, 1]), [1, 2, 3, 4]);
      expect(Sort.countingSort([4, -2, 0, -2, 3]), [-2, -2, 0, 3, 4]);
      expect(Sort.isSorted([1, 2, 2, 5]), isTrue);

      expect(Search.exponentialSearch([1, 3, 5, 7, 9], 7), 3);
      expect(Search.jumpSearch([1, 3, 5, 7, 9], 7), 3);

      final dsu = DisjointSet(4);
      expect(dsu.componentCount, 4);
      expect(dsu.union(0, 1), isTrue);
      expect(dsu.union(0, 1), isFalse);
      expect(dsu.connected(0, 1), isTrue);
      expect(dsu.componentCount, 3);

      final edges = [
        const Edge(0, 1, 4),
        const Edge(0, 2, 1),
        const Edge(2, 1, 2),
        const Edge(1, 3, 1),
      ];
      expect(Graph.dijkstraPath(edges, 0, 3, 4), [0, 2, 1, 3]);
      expect(Graph.bellmanFord(edges, 0, 4)![3], 4);
      expect(Graph.kruskal(edges, 4)!.length, 3);
      expect(
        Graph.topologicalSort({
          0: [1, 2],
          1: [3],
          2: [3],
        }, 4),
        [0, 1, 2, 3],
      );
      expect(
        Graph.hasCycle({
          0: [1],
          1: [0],
        }, 2),
        isTrue,
      );

      expect(Strings.zAlgorithm('ababa', 'aba'), [0, 2]);
      expect(
        Strings.jaroWinklerSimilarity('MARTHA', 'MARHTA'),
        closeTo(0.961, 1e-3),
      );
      expect(Strings.normalizedLevenshtein('abc', 'abc'), 1.0);

      expect(DynamicProgramming.rodCutting([1, 5, 8, 9], 4), 10);
      expect(
        DynamicProgramming.longestIncreasingSubsequence([
          10,
          9,
          2,
          5,
          3,
          7,
          101,
          18,
        ]),
        [2, 3, 7, 18],
      );

      expect(Bit.hammingDistance(1, 4), 2);
      expect(Bit.parity(3), isFalse);
      final maxHeap = Heap<int>.max()
        ..push(1)
        ..push(9)
        ..push(4);
      expect(maxHeap.pop(), 9);
    });
  });
}
