# Changelog

## 1.3.1

- **`Money.zero` validates its arguments.** `Money.zero(scale: -1)` and
  `Money.zero(currency: '')` now throw `ArgumentError` like `Money.fromMajor`
  and `Money.parse`. Previously they reached the `const` constructor and
  surfaced a bare `AssertionError` (debug only), so the failure mode differed
  between factories and disappeared in release builds.
- **`Money.fromMinorUnits` invariant documented.** The constructor stays
  `const` (public API contract) and keeps its `assert` bounds; the doc comment
  now states which validation applies in release builds.
- Added 2 tests in `test/money_precision_test.dart`: invalid scale/currency
  rejected on every factory path, and boundary scales `0` / `12` accepted.
- Total suite: 134/134 passing, `dart analyze --fatal-infos` clean.

## 1.3.0

- **Exact `Money` arithmetic — no `double` in the value path (P1-2).**
  `Money.fromMajor`, `Money.multiply`, `Money.allocate` / `split`, and the
  tax helpers (`addTax`, `extractTax`, `netFromGrossTax`) now convert every
  `num` argument into an exact rational from its shortest decimal
  representation and round with integer `BigInt` arithmetic. Previously
  `multiply` and `allocate` went through `double`, which silently lost
  precision for large amounts (for example 30-digit minor units) and for
  repeating decimals such as `1 / 3`. `toDouble()` remains the only
  `double`-returning API and is documented as display-only.
- `addTax`, `extractTax` and `netFromGrossTax` now accept `num` (previously
  `double`) so integer rates such as `addTax(1)` work directly.
- `allocate` now resolves largest-remainder ties deterministically in favour
  of the lower index and computes all shares on a common `BigInt` denominator.
- Added `test/money_precision_test.dart` (10 tests) covering decimal
  literals, boundary half-away-from-zero values, scientific notation,
  30–50 digit amounts, fractional weights, zero weights, negative amounts
  and the sum invariant.
- README: documented the exact-rational rounding policy and added a large
  amount example. Total suite: 132/132 passing, `dart analyze` clean.

## 1.2.2

- **Isolate-friendly async helpers (`LxMathAsync`).** `matrixMultiply`,
  `matrixSolve` and `fft` now have `Future`-based counterparts that run the
  work on a background isolate once the problem passes a size threshold
  (`kLxMathIsolateMinMatrixSize`, `kLxMathIsolateMinFftLength`) and inline
  below it. Results match the synchronous APIs exactly — including `null`
  for a singular system — and telemetry events carry the real elapsed time.
  A generic `lxCompute` is exposed for custom top-level computations.
- **Documented the `Money` rounding policy.** README now states, per
  operation, that `Money` is fixed-point `BigInt` minor units, that
  `fromMajor` / `parse` / `multiply` / tax helpers round
  half-away-from-zero, that `allocate` / `split` use largest-remainder
  apportionment, and which invalid rates/weights are rejected.
- **README snippet coverage extended.** `readme_examples_test.dart` now also
  compiles and runs the Money and async examples, so the new documentation
  cannot drift from the public API.
- Total suite: 122/122 passing, `dart analyze` clean.

## 1.2.1

- **README correctness pass.** Documented that `Matrix.solve` returns `null`
  for a singular matrix instead of implying a non-null result, and unified
  the author attribution to `Eng. Mostafa Mousa (Abu Raheem)` across the
  whole Logixa ecosystem.
- **Added the standard Logixa badge header, ecosystem table, License and
  Credits footer**, matching the other packages in the ecosystem.
- **Added `test/readme_examples_test.dart`.** Every Dart snippet in the
  README is now compiled and executed by the test suite, so the
  documentation cannot drift from the public API again.
- Total suite: 109/109 passing, `dart analyze` clean.


## [1.2.0] - 2026-12-30

### Added
- **`Quat`** — immutable quaternion math for 3-D rotations: `fromAxisAngle`, `fromEuler`, `fromRotationBetween`, `rotate`, `toEuler`, `slerp`, `conjugate`, `normalized`, `nearlyEquals`.
- **`Numeric`** — compact numeric helpers: bit-packed `primeBitset` / `primesUpTo`, O(n) `rollingMean`, Welford one-pass `welfordStdDev`, deterministic 1-D `kMeans1D` (k-means++ seeding), `kNearest`, radix-2 `fft` / `ifft` with `fftInPlace`, `fft` (auto zero-pad) and `magnitudes`.
- **`Complex`** — `tan`, `sinh`, `cosh`, `tanh`; `reciprocal()`; `log()` of zero now returns `-infinity + 0i` (matches `dart:math`) instead of throwing.
- **`Distributions`** — `studentTPdf`, `gammaPdf`, `chiSquarePdf`, `logGamma` (Lanczos g = 7).
- **Finance** — typed `Loan` description and `Finance.loanSchedule(Loan)` with financing fees, interest-only grace periods and balloon payments.

### Verification
- `dart format` clean, `dart analyze` clean, **104/104** tests passing.


## [1.1.1] - 2026-12-25

### Fixed
- Standardized `LICENSE` file text to match standard OSI-approved MIT License template for Pub.dev automated Pana analyzer recognition.

## [1.1.0] - 2026-12-25

### Added
- **Complex Numbers (`Complex`):** Immutable complex arithmetic, polar form, `pow`, `exp`, `sqrt`, `log`, `sin`, and `cos`.
- **Linear Algebra (`Vector`, `Matrix`):** N-dimensional vectors (norms, dot/cross product, projection, cosine similarity) and matrices (multiplication, transpose, trace, Frobenius norm, LU determinant, Gauss-Jordan inverse, linear solver `Ax = b`, numerical rank).
- **Numerical Calculus (`Numerical`):** Bisection, Newton-Raphson, Secant root finders, Trapezoidal & Simpson integration, central finite-difference derivatives, Lagrange & piecewise linear interpolation, `smoothstep` and `smootherstep`.
- **Geodesy & Geometry (`GeoPoint`, `Point2D`, `GeoBoundingBox`):** WGS-84 ellipsoidal `Distance.vincenty`, `haversineMeters`, `pathLength`, `boundingBox`, `chebyshev`, `minkowski`, `euclidean3D`, `cosineDistance`; `Bearing.crossTrackDistance`, `alongTrackDistance`, `rhumbBearing`, `rhumbDistance`; `Polygon.perimeter`, `centroid`, `isConvex`, `geodesicArea`.
- **Finance (`AmortizationEntry`):** `amortizationSchedule`, `remainingBalance`, `effectiveAnnualRate`, `nominalRate`, `continuousCompoundInterest`, `profitabilityIndex`, VAT/tax helpers (`addTax`, `extractTax`, `netFromGrossTax`), discount helpers, `percentageChange`.
- **HR & Payroll (`GratuityBreakdown`):** `endOfServiceGratuity`, `effectiveTaxRate`, `prorateSalary`, `socialInsurance`, `leaveEncashment`.
- **ERP Inventory:** `ordersPerYear`, `daysBetweenOrders`, `totalAnnualCost`, `weightedAverageCost`, `gmroii`, `sellThroughRate`, `shrinkageRate`.
- **Statistics & Regression:** `weightedMean`, `geometricMean`, `harmonicMean`, `standardError`, `coefficientOfVariation`, `medianAbsoluteDeviation`, `zScores`, `percentileLinear`, `outliersIqr`, `spearmanCorrelation`, `movingAverage`, `exponentialMovingAverage`; Acklam `normalInvCdf`, `normalPdfWith`, `normalCdfWith`, `exponentialPdf/Cdf`, `uniformPdf/Cdf`; polynomial regression (`Regression.polynomial`, `predictPolynomial`), `mae`, `mse`, `rmse`.
- **Algorithms (`DisjointSet`):** Union-Find data structure; `Sort.insertionSort`, `heapSort`, `countingSort`, `isSorted`; `Search.exponentialSearch`, `jumpSearch`; `Graph.dijkstraPath`, `bellmanFord`, `floydWarshall`, `kruskal`, `topologicalSort`, `hasCycle`, `connectedComponents`; `Strings.zAlgorithm`, `normalizedLevenshtein`, `jaroSimilarity`, `jaroWinklerSimilarity`; `DynamicProgramming.rodCutting`, `longestIncreasingSubsequence`; `Bit.hammingDistance`, `parity`; `Heap.max`, `clear`, `contains`, `toList`.
- **Package Quality:** Strict `analysis_options.yaml` (`very_good_analysis` with `public_member_api_docs: true`), `.gitignore`, `.pubignore`, and comprehensive unit test suite across all modules.

### Fixed
- `Numbers`: Fixed `extendedGcd` sign when `a < 0` and `b == 0`, non-negative `lcm`, IEEE-754 decimal rounding precision and `-0.0`/non-finite handling, exact integer `isqrt` via Newton's method, and `modPow` argument validation.
- `Distance.haversine`: Clamped intermediate `a` to `[0, 1]` to prevent `NaN` on antipodal coordinates.
- `Polygon.contains`: Now accurately handles points lying directly on polygon edges/vertices.
- `Finance`: Guarded `irr` against invalid/single-sign cash flows, `mirr` against `< 2` flows, `depreciationDDB` against `cost <= salvage`, and `compoundInterest` against non-positive compounding frequency.
- `Payroll.progressiveTax`: Guarded against non-positive gross income and empty brackets.
- `Inventory.abcClassification`: Eliminated in-place mutation of caller input maps and fixed dominant-item classification when the first item exceeds the `A` threshold.
- `Distributions`: Rewrote `poissonPmf` and `binomialPmf` in log-space to avoid integer factorial overflow for large inputs.
- `Graph.bfs`: Replaced `List.removeAt(0)` with `dart:collection`'s `Queue` for true `O(V + E)` time complexity.
- `Bit.nextPowerOfTwo`: Extended bit propagation to 64 bits.
- `pubspec.yaml`: Removed unused `collection` dependency and added `topics`.

## [1.0.5] - 2026-12-25

- Fixed dangling library doc comments
- Removed generated doc/ from package
- README updated with examples

## [1.0.4] - 2026-12-25

- Added example/main.dart
- Added CI workflow
- Fixed lint issues (curly braces, imports)
- Added dartdoc for Bearing, Bit, Distance
- Bumped version

## [1.0.3] - 2026-12-25

- README.md rewritten in English for global audience
- LICENSE with MIT license under logixa digital systems — Engineer Mustafa
- pubspec.yaml updated with company website: https://logixa-lx.vercel.app/
- Version bumped to 1.0.3
