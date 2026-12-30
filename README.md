# logixa_math

<!-- LOGIXA:BADGES -->
[![pub.dev](https://img.shields.io/pub/v/logixa_math.svg)](https://pub.dev/packages/logixa_math)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Dart](https://img.shields.io/badge/Dart-%5E3.13.0-0175C2?logo=dart)](https://dart.dev)
[![Logixa Digital Systems](https://img.shields.io/badge/Logixa-Digital%20Systems-111827?logo=github)](https://logixa-ds.vercel.app/)
<!-- /LOGIXA:BADGES -->

<!-- LOGIXA:COMPANY -->
Built and maintained by **Logixa Digital Systems** — Lead Architect: Eng. Mostafa Mousa (أبو رحيم / Abu Raheem).

A comprehensive, production-grade mathematical, statistical, financial, ERP, geodesic, and algorithmic library for Dart and Flutter.

> [logixa-ds.vercel.app](https://logixa-ds.vercel.app/)  ·  MIT licensed  ·  Dart ^3.13.0
<!-- /LOGIXA:COMPANY -->

A comprehensive, production-grade mathematical, statistical, financial, ERP, geodesic, and algorithmic library for **Dart and Flutter**.

Built and maintained by **Eng. Mostafa Mousa (Abu Raheem)** — **[Logixa Digital Systems](https://logixa-ds.vercel.app/)**.

Designed with strict static analysis (`very_good_analysis`), full Dartdoc coverage, zero unnecessary dependencies, numerical stability, and practical real-world defaults for ERP systems, HR/payroll engines, logistics & location-aware apps, and scientific computation.

---

## Features at a Glance

| Module | Classes | Highlights |
| --- | --- | --- |
| **Core Numbers** | `Numbers` | Rounding (half-away, banker's, sig-figs), `BigInt` factorial & binomial, GCD/LCM, extended GCD, modular inverse & `modPow`, Euler's totient, Sieve of Eratosthenes, divisors, Fibonacci, Catalan, lerp/remap |
| **Complex Numbers** | `Complex` | Immutable `a + bi`, polar construction, arithmetic (`+ - * /`), conjugate, `reciprocal`, `pow`, `exp`, `sqrt`, `log`, `sin`, `cos`, `tan`, `sinh`, `cosh`, `tanh` |
| **Quaternions** | `Quat` | 3-D rotations: axis-angle, Euler, `fromRotationBetween`, `rotate`, `toEuler`, `slerp`, `conjugate`, `normalized` — no gimbal lock |
| **Numeric** | `Numeric` | Bit-packed prime sieve, O(n) rolling mean, Welford one-pass stdDev, 1-D k-means++, k-nearest neighbours, radix-2 FFT/IFFT with magnitude spectrum |
| **Linear Algebra** | `Vector`, `Matrix` | N-D vectors, L1/L2/L-inf norms, dot & 3D cross product, cosine similarity, projection; Matrix multiply, transpose, trace, Frobenius norm, LU determinant, Gauss-Jordan inverse, `solve(Ax = b)`, rank |
| **Numerical Calculus** | `Numerical` | Root finding (Bisection, Newton-Raphson, Secant), Trapezoidal & Simpson integration, central-difference derivatives, Lagrange & piecewise linear interpolation, `smoothstep` / `smootherstep` |
| **Statistics** | `Stats` | Mean, weighted/geometric/harmonic mean, median, mode, population & sample variance/stdDev, MAD, CV, SEM, Z-scores, percentiles (nearest-rank & R-7 linear), IQR outlier detection, skewness, kurtosis, Pearson & Spearman correlation, SMA & EMA |
| **Distributions** | `Distributions` | Normal PDF/CDF & high-precision inverse CDF (`normalInvCdf` / Acklam probit), log-space overflow-safe Poisson & Binomial PMF/CDF, Exponential & Uniform distributions, `studentTPdf`, `gammaPdf`, `chiSquarePdf`, `logGamma` (Lanczos), `erf`, Z-score |
| **Regression & Errors** | `Regression` | Simple linear regression, least-squares polynomial regression, Horner evaluation, MAE, MSE, RMSE |
| **Finance** | `Finance`, `AmortizationEntry` | Profit/margin/markup/ROI/break-even, VAT/discount helpers, compound & continuous interest, EAR/nominal rates, NPV, IRR, MIRR, profitability index, payback & discounted payback, CAGR, WACC, loan PMT, remaining balance, full amortization schedule, `Loan` + `loanSchedule` (grace periods, fees, balloon), SL/DB/DDB/SYD depreciation |
| **HR & Payroll** | `Payroll`, `GratuityBreakdown` | Net/gross conversions, progressive tax brackets & effective tax rate, overtime, prorated salary, social insurance with salary cap, leave encashment, progressive end-of-service gratuity |
| **ERP & Inventory** | `Inventory` | Reorder point, EOQ, orders/year & cycle days, total annual inventory cost, turnover & DSI, safety stock, GMROII, sell-through & shrinkage rates, Weighted Average Cost (WAC), non-mutating ABC Pareto classification |
| **Geodesy & Geometry** | `Distance`, `Bearing`, `Polygon`, `GeoPoint`, `Point2D`, `GeoBoundingBox` | Haversine & WGS-84 Vincenty ellipsoidal distance, bounding box, polyline length, Minkowski/Chebyshev/Cosine distances, initial/final/rhumb bearings, cross-track & along-track distances, shoelace area, centroid, perimeter, convexity, ray-casting containment, geodesic polygon area |
| **Algorithms** | `Sort`, `Search`, `Graph`, `DisjointSet`, `Strings`, `DynamicProgramming`, `Bit`, `Heap` | Quicksort, merge/insertion/heap/counting sort; binary, exponential & jump search + lower/upper bounds; BFS, DFS, Dijkstra + path reconstruction, Bellman-Ford, Floyd-Warshall, Prim, Kruskal, Kahn topological sort, cycle detection, connected components, Union-Find; KMP, Rabin-Karp, Z-algorithm, Levenshtein, Jaro & Jaro-Winkler; 0/1 Knapsack, Coin Change, Rod Cutting, LCS, LIS; 64-bit safe Bit ops; Min/Max `Heap` |

---

## Installation

```yaml
dependencies:
  logixa_math: ^1.4.1
```

```dart
import 'package:logixa_math/logixa_math.dart';
```

---

## Quick Examples

### Linear Algebra & Calculus

```dart
final a = Matrix.fromRows([
  [2, 1],
  [5, 3],
]);
final b = Vector([4, 11]);
final x = a.solve(b); // Vector([1.0, 2.0]) — null when the matrix is singular

final root = Numerical.newtonRaphson((v) => v * v - 2, (v) => 2 * v, 1.5);
final area = Numerical.simpson((v) => v * v, 0, 3); // ≈ 9.0
```

### Geodesy (WGS-84)

```dart
final km = Distance.vincenty(30.0444, 31.2357, 31.2001, 29.9187);
final areaSqMeters = Polygon.geodesicArea([
  {'lat': 30.0444, 'lon': 31.2357},
  {'lat': 30.0444, 'lon': 31.2457},
  {'lat': 30.0544, 'lon': 31.2457},
  {'lat': 30.0544, 'lon': 31.2357},
]);
```

### Finance, HR & ERP

```dart
final schedule = Finance.amortizationSchedule(100000, 0.06 / 12, 12);
final gratuity = Payroll.endOfServiceGratuity(
  monthlySalary: 10000,
  yearsOfService: 7,
);
final abc = Inventory.abcClassification([
  {'name': 'SKU-A', 'annualValue': 80000},
  {'name': 'SKU-B', 'annualValue': 15000},
  {'name': 'SKU-C', 'annualValue': 5000},
]);
```

### Statistics & Distributions

```dart
final z95 = Distributions.normalInvCdf(0.95); // ≈ 1.64485
final safety = Inventory.safetyStock(z95, 12.5, 4);
final poly = Regression.polynomial([0, 1, 2, 3], [1, 3, 7, 13], 2);
```

### 3-D rotations, FFT & typed loans (1.2.0)

```dart
// Quaternion rotation — no gimbal lock, smooth SLERP between poses.
final q = Quat.fromAxisAngle(0, 0, 1, math.pi / 2);
final (x, y, z) = q.rotate(1, 0, 0); // ≈ (0, 1, 0)
final halfway = Quat.slerp(Quat.identity, q, 0.5);

// FFT / IFFT round trip (zero-pads to the next power of two).
final (re, im) = Numeric.fft([1, 2, 3, 4]);
final spectrum = Numeric.magnitudes(re, im);

// Typed loan with interest-only grace periods and a balloon payment.
const loan = Loan(
  principal: 120000,
  annualRate: 0.18,
  years: 5,
  gracePeriods: 3,
  balloon: 20000,
);
final schedule = Finance.loanSchedule(loan);
```

### Money rounding policy

`Money` is a fixed-point amount backed by `BigInt` minor units (cents, fils,
…), so addition and subtraction are exact and never accumulate IEEE-754 drift.
Every operation that has to round follows one documented rule:

| Operation | Rounding rule |
| --- | --- |
| `Money.fromMajor(amount)` | Half-away-from-zero to the currency's `scale` (for example `1.005` → `1.01`, `-1.005` → `-1.01`). |
| `Money.parse('12.345')` | Half-away-from-zero, applied to the first dropped digit. |
| `Money.multiply(factor)` | Half-away-from-zero, computed with exact `BigInt`/rational arithmetic (no `double` in the value path). |
| `Money.addTax(rate)` | `this + multiply(rate)` — half-away-from-zero on the tax part only. |
| `Money.extractTax(rate)` / `netFromGrossTax(rate)` | Half-away-from-zero on the exact rational net part (`rate / (1 + rate)` with no `double` division). |
| `Money.allocate(weights)` / `split(parts)` | **Largest-remainder** (Hamilton) apportionment: each share is floored, then leftover minor units go to the shares with the largest remainders (ties broken by lower index), so the shares always sum exactly to the original amount. |

Every value-producing operation converts its `num` argument to an exact
rational from the shortest decimal representation (`0.15` → `3/20`,
`1 / 3` → `3333333333333333 / 10^16`) and then rounds with integer arithmetic.
`double` is only used by `toDouble()` for display and charts, so huge amounts
and repeating decimals never lose precision. For example:

```dart
// 10^30 cents * 0.15 is exact, even though a double cannot represent it.
final huge = Money.fromMinorUnits(BigInt.parse('1${'0' * 30}'));
huge.multiply(0.15).minorUnits; // 150000000000000000000000000000
```

Invalid rates are rejected up front: `addTax` requires a finite rate `>= 0`,
`netFromGrossTax` / `extractTax` require a finite rate `> -1`, and
`allocate` requires finite, non-negative weights with a positive sum. All of
these throw `ArgumentError` rather than returning a silently wrong amount.

```dart
final price = Money.fromMajor(10.005);            // 10.01 USD
final vat = price.addTax(0.15);                   // 11.51 USD
final parts = Money.fromMajor(100).allocate([1, 1, 1]); // 33.34, 33.33, 33.33
```

### Running heavy computations off the UI isolate

`LxMathAsync` mirrors the three heaviest operations with `Future`-based
equivalents that hop to a background isolate once the problem is large enough.
Small inputs run inline (the isolate hop would cost more than the work), and
the results are identical to the synchronous `a * b`, `a.solve(b)` and
`Numeric.fft(signal)` calls. For any other heavy custom computation, use
`lxCompute(computation, message)` with a top-level or static function.

```dart
final product = await LxMathAsync.matrixMultiply(a, b);
final solution = await LxMathAsync.matrixSolve(a, b); // null when singular
final (re, im) = await LxMathAsync.fft(signal);
```

### Telemetry for heavy operations

`Matrix * Matrix`, `Matrix.solve` and `Numeric.fft` emit an `LxMathEvent`
through the opt-in `LxMathTelemetry.onEvent` hook. It is `null` by default:
when no sink is installed, no event is allocated and the calculation pays
nothing. The library never imports `logixa_logger` — forward the event from
your app:

```dart
import 'package:logixa_logger/logixa_logger.dart';
import 'package:logixa_math/logixa_math.dart';

void installMathTelemetry(LogixaLogger log) {
  final telemetry = LxTelemetryBridge(log);
  LxMathTelemetry.onEvent = (event) {
    telemetry.emit(
      event.name,
      level: event.error != null ? LogLevel.error : LogLevel.info,
      context: event.toStructuredMap(),
      error: event.error,
    );
  };
}
```

> `installMathTelemetry` takes a `LogixaLogger` (for example
> `pipeline.module('math')`); `logixa_logger` stays a host-app dependency, not
> a dependency of this package.

Each event carries `operation`, `name` (for example `LxMath.matrixMultiply`),
`elapsedUs` and a `context` map (`dims`, `n`, `signalLength`). With
`logixa_ecosystem`, `LxMathTelemetryAdapter` raises operations slower than
16 ms to `warn` and failures to `error`. See the
[ecosystem guide](https://github.com/Mostafa-Falcon/logixa_ecosystem#readme).

---

<!-- LOGIXA:ECOSYSTEM -->
## Part of the Logixa ecosystem

Every Logixa package is **standalone by default** — adopt only what you
need. They are also designed to compose: no package depends on another,
so you can mix and match freely without version lock-in.

| Package | Use it for |
| :--- | :--- |
| [`logixa_design_system`](https://pub.dev/packages/logixa_design_system) | UI kit, theming and ERP widgets |
| [`logixa_state`](https://pub.dev/packages/logixa_state) | Signals, BLoC, commands and Arabic i18n |
| [`logixa_db_sync`](https://pub.dev/packages/logixa_db_sync) | Offline-first SQLite to Supabase sync |
| **`logixa_math`** (this package) | ERP, payroll, finance and geodesy math |
| [`logixa_logger`](https://pub.dev/packages/logixa_logger) | Structured, privacy-redacting telemetry |
| [`logixa_router`](https://pub.dev/packages/logixa_router) | Typed pure-Dart routing and navigation |
| [`logixa_cli`](https://pub.dev/packages/logixa_cli) | Developer CLI: diagnostics, compatibility and codegen |
| [`logixa_ecosystem`](https://pub.dev/packages/logixa_ecosystem) | Integration guide and verification suite |

Integrations are opt-in and live in the host app, not in the libraries:
bridge `logixa_state` to `logixa_logger` through `LxStateEngine.observer`,
and feed `logixa_db_sync` (`SyncTelemetry.onEvent` / `SyncConfig.logger`),
`logixa_math` (`LxMathTelemetry.onEvent`) and `logixa_router`
(route/guard events) into `logixa_logger` with `LxTelemetryBridge`. See the
[ecosystem guide](https://github.com/Mostafa-Falcon/logixa_ecosystem#readme)
for end-to-end wiring, including the `LogPipeline.minLevel` gotcha that
silently drops `debug` records.

<!-- /LOGIXA:ECOSYSTEM -->

<!-- LOGIXA:FOOTER -->
## License & changelog

MIT — see the [LICENSE](LICENSE) file and the [CHANGELOG](CHANGELOG.md) for release history.

## Credits

Developed by **Logixa Digital Systems** — Lead Architect:
Eng. Mostafa Mousa (أبو رحيم / Abu Raheem).

- **Official showcase**: [logixa-ds.vercel.app](https://logixa-ds.vercel.app/)
- **pub.dev**: [pub.dev/packages/logixa_math](https://pub.dev/packages/logixa_math)
- **Source**: [github.com/Mostafa-Falcon/logixa_math](https://github.com/Mostafa-Falcon/logixa_math)

<!-- /LOGIXA:FOOTER -->
