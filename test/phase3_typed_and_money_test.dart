import 'package:logixa_math/logixa_math.dart';
import 'package:test/test.dart';

void main() {
  group('Money fixed-point arithmetic', () {
    test('parse, decimal formatting, and floating-point drift immunity', () {
      final a = Money.parse('0.10', currency: 'EGP');
      final b = Money.parse('0.20', currency: 'EGP');
      expect((a + b).toDecimalString(), '0.30');
      expect(a + b, Money.parse('0.30', currency: 'EGP'));

      final kwd = Money.parse('12.345', scale: 3, currency: 'KWD');
      expect(kwd.minorUnits, BigInt.from(12345));
      expect(kwd.toDecimalString(), '12.345');

      expect(() => a + kwd, throwsA(isA<ArgumentError>()));
      expect(() => Money.parse('abc'), throwsA(isA<FormatException>()));
    });

    test('VAT add/extract/net and exact penny-safe allocation', () {
      final net = Money.parse('100.00', currency: 'SAR');
      final gross = net.addTax(0.15);
      expect(gross.toDecimalString(), '115.00');
      expect(gross.netFromGrossTax(0.15).toDecimalString(), '100.00');
      expect(gross.extractTax(0.15).toDecimalString(), '15.00');

      final total = Money.parse('100.00', currency: 'EGP');
      final thirds = total.split(3);
      expect(thirds.map((m) => m.toDecimalString()).toList(), [
        '33.34',
        '33.33',
        '33.33',
      ]);
      final sum = thirds.reduce((acc, v) => acc + v);
      expect(sum, total);

      final weighted = Money.parse('10.00').allocate([1, 2, 1]);
      expect(weighted.reduce((acc, v) => acc + v), Money.parse('10.00'));
    });
  });

  group('Finance XNPV & XIRR', () {
    test('computes XNPV and XIRR on irregular dates', () {
      final dates = [
        DateTime.utc(2026),
        DateTime.utc(2026, 7, 2),
        DateTime.utc(2027),
      ];
      final flows = [-1000.0, 500.0, 600.0];
      final xirr = Finance.xirr(flows, dates);
      expect(xirr, isNotNull);
      expect(Finance.xnpv(flows, dates, xirr!), closeTo(0, 1e-6));
      expect(Finance.xirr([100.0, 200.0], dates.sublist(0, 2)), isNull);
    });
  });

  group('Typed Payroll, Inventory & Geospatial APIs', () {
    test('TaxBracket, StockBatch, and AbcClassifiedItem work safely', () {
      const brackets = [
        TaxBracket(ceiling: 1000, rate: 0),
        TaxBracket(ceiling: 3000, rate: 0.1),
        TaxBracket(ceiling: double.infinity, rate: 0.2),
      ];
      expect(Payroll.progressiveTaxTyped(2500, brackets), 150);
      expect(
        Payroll.effectiveTaxRateTyped(2500, brackets),
        closeTo(0.06, 1e-9),
      );

      const batches = [
        StockBatch(quantity: 10, unitCost: 100),
        StockBatch(quantity: 20, unitCost: 130),
      ];
      expect(Inventory.weightedAverageCostTyped(batches), 120);

      final abc = Inventory.abcClassificationTyped(const [
        InventoryValueItem(id: 'Bolt', annualValue: 500),
        InventoryValueItem(id: 'Engine', annualValue: 8500),
        InventoryValueItem(id: 'Wheel', annualValue: 1000),
      ]);
      expect(abc.first.id, 'Engine');
      expect(abc.first.tier, 'A');
      expect(abc[1].tier, 'B');
      expect(abc[2].tier, 'C');
    });

    test('Typed Geo helpers, WGS-84 area, pointToSegmentMeters, and Douglas-Peucker', () {
      const cairo = GeoPoint(30.0444, 31.2357);
      final dest = Bearing.destinationPoint(cairo, 90, 100);
      expect(
        Distance.haversine(cairo.lat, cairo.lon, dest.lat, dest.lon),
        closeTo(100, 1e-6),
      );
      final mid = Bearing.midpointGeo(
        const GeoPoint(0, 0),
        const GeoPoint(0, 10),
      );
      expect(mid.lat, closeTo(0, 1e-6));
      expect(mid.lon, closeTo(5, 1e-6));

      final wgsArea = Polygon.geodesicAreaWgs84(const [
        GeoPoint(0, 0),
        GeoPoint(0, 0.01),
        GeoPoint(0.01, 0.01),
        GeoPoint(0.01, 0),
      ]);
      expect(wgsArea, greaterThan(1e6));

      const segStart = GeoPoint(0, 0);
      const segEnd = GeoPoint(0, 0.02);
      const offPoint = GeoPoint(0.01, 0.01);
      final segDist = Distance.pointToSegmentMeters(offPoint, segStart, segEnd);
      expect(
        segDist,
        closeTo(Distance.haversineMeters(0.01, 0.01, 0, 0.01), 10),
      );

      final simplified = Distance.simplifyDouglasPeucker(const [
        GeoPoint(0, 0),
        GeoPoint(0.00001, 0.01), // almost collinear (~1m deviation)
        GeoPoint(0, 0.02),
        GeoPoint(0.02, 0.02), // sharp turn (~2.2km)
      ], 50);
      expect(simplified.length, 3);
      expect(simplified.first, const GeoPoint(0, 0));
      expect(simplified.last, const GeoPoint(0.02, 0.02));
    });
  });
}
