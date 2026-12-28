# logixa_math

A comprehensive, production-grade mathematical, statistical, financial, ERP, geodesic, and algorithmic library for **Dart and Flutter**.

Built and maintained by **Engineer Mustafa Moussa (Abu Rahim)** — **[logixa digital systems](https://logixa-ds.vercel.app/)**.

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
  logixa_math: ^1.2.0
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
final x = a.solve(b); // Vector([1.0, 2.0])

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

---

## Like it? Get in touch

If `logixa_math` helps your project, please give the package a **like on pub.dev** — it supports the team and helps other developers find it.

- **Like on pub.dev**: [pub.dev/packages/logixa_math](https://pub.dev/packages/logixa_math)
- **Comments, issues or ideas**: [github.com/Mostafa-Falcon/logixa_math/issues](https://github.com/Mostafa-Falcon/logixa_math/issues)
- **Contact the team**: [logixa-ds.vercel.app](https://logixa-ds.vercel.app/)

Feedback is always welcome — report a bug, request a feature, or tell us how you use the package.

## License

MIT — see the [LICENSE](LICENSE) file.

Developed and maintained by **Engineer Mustafa Moussa (Abu Rahim)** — **[logixa digital systems](https://logixa-ds.vercel.app/)**
