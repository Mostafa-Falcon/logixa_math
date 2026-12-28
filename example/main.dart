import 'dart:io';

import 'package:logixa_math/logixa_math.dart';

void main() {
  // 1. Core numbers & complex arithmetic
  stdout
    ..writeln('GCD(48, 18) = ${Numbers.gcd(48, 18)}')
    ..writeln('25! = ${Numbers.factorialBig(25)}');
  const z1 = Complex(3, 4);
  const z2 = Complex(1, -2);
  stdout.writeln('z1 * z2 = ${z1 * z2}, |z1| = ${z1.magnitude}');

  // 2. Linear algebra: solving A * x = b
  final a = Matrix.fromRows(const [
    [2, 1],
    [5, 3],
  ]);
  final b = Vector(const [4, 11]);
  final solution = a.solve(b);
  stdout.writeln('Solution x = $solution');

  // 3. Numerical calculus
  final root = Numerical.bisection((x) => x * x - 2, 1, 2);
  final integral = Numerical.simpson((x) => x * x, 0, 3);
  stdout.writeln('sqrt(2) ≈ $root, integral(x^2, 0..3) ≈ $integral');

  // 4. Geodesy (WGS-84 Vincenty & Haversine)
  const cairo = GeoPoint(30.0444, 31.2357);
  const alex = GeoPoint(31.2001, 29.9187);
  final distKm = Distance.vincenty(cairo.lat, cairo.lon, alex.lat, alex.lon);
  stdout.writeln(
    'Cairo -> Alexandria (WGS-84): ${Numbers.roundTo(distKm, 2)} km',
  );

  // 5. Finance, HR Payroll, and ERP Inventory
  final npv = Finance.npv([-10000, 3500, 4500, 5000], 0.1);
  final irr = Finance.irr([-10000, 3500, 4500, 5000]);
  final gratuity = Payroll.endOfServiceGratuity(
    monthlySalary: 12000,
    yearsOfService: 7,
  );
  final eoq = Inventory.eoq(12000, 150, 4);
  stdout.writeln(
    'NPV=${Numbers.roundTo(npv, 2)}, IRR=${Numbers.roundTo((irr ?? 0) * 100, 2)}%, '
    'Gratuity=${gratuity.totalGratuity}, EOQ=${Numbers.roundTo(eoq, 1)}',
  );

  // 6. Statistics & regression
  final model = Regression.simpleLinear(
    [1, 2, 3, 4, 5],
    [2.1, 4.0, 5.9, 8.1, 9.9],
  );
  stdout.writeln(
    'Linear fit: y = ${Numbers.roundTo(model['intercept']!, 2)} + '
    '${Numbers.roundTo(model['slope']!, 2)}x (R²=${Numbers.roundTo(model['rSquared']!, 4)})',
  );
}
