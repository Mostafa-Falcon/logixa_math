# Changelog

## 1.5.1

- **Web compatibility.** `LxMathAsync` / `lxCompute` no longer import
  `dart:isolate` directly; the background runner is selected through a
  conditional import (`lx_isolate_io.dart` on native platforms,
  `lx_isolate_web.dart` on web). The web build now compiles and the package
  supports all 6 pub.dev platforms. On the web the helpers run inline on the
  main event loop while keeping the same `Future` API.
- **`meta` constraint** raised to `^1.16.0`.

## 1.5.0

- **Multi-root XIRR & Diagnostics (`Finance.xirrAll`,
  `Finance.xirrWithDiagnostics`, `LxXirrResult`):** Schedules with multiple sign
  changes can have multiple internal rates of return. Callers can now inspect
  all bracketed roots cleanly alongside iteration counts and explicit failure
  reasons rather than assuming uniqueness.

## 1.4.1

- **`Money.parse` no longer allocates a `RegExp` per call.** The decimal
  pattern is hoisted to a `static final` field, so parsing money strings in
  loops (ledgers, reconciliation, CSV imports) no longer pays regex
  compilation cost on each value.
- **`_rationalFromNum` scientific-notation detection uses `indexOf`** instead
  of `RegExp('[eE]')`, removing another per-call regex allocation.
- Analysis and tests remain clean (177/177, `dart analyze --fatal-infos`).

## 1.4.0

Correctness and input-validation hardening pass addressing the 1.3.1 audit.

### Fixed

- **`Finance.xnpv` / `Finance.xirr` use a true `Actual/365` year fraction.**
  Day offsets were computed with `difference().inHours / (24 * 365)`, which
  dropped sub-hour durations (a 30-minute gap became `0` years); a first
  regression replaced that with raw days (`inMicroseconds / microsecondsPerDay`)
  without the `/ 365` annualisation, which made the exponent a day count
  instead of a year fraction. Offsets are now
  `inMicroseconds / Duration.microsecondsPerDay / 365` so a 365-day gap is
  exactly one year (a 1-day gap is `1/365`): `xnpv([-100, 100], [t0, t0+1d], 0.1)`
  is `-0.026108969…`, matching `-100 + 100 / 1.1^(1/365)`. `xnpv` also returns
  `NaN` for non-finite or `<= -1` rates and `0` for mismatched lengths.
- **Multi-root XIRR is pinned by tests.** A schedule with an exact 10% / 20%
  double root (`[-100, 230, -132]` at 365-day spacing) verifies that `xirr`
  returns the first bracketed root (10%), that `xnpv` is ~0 at both roots and
  changes sign around each, and that the result is independent of input order.
  A schedule whose only root lies below the `-99.99%` floor returns `null`
  rather than an endpoint guess.
- **`Finance.xirr` is order-independent and never bisects a non-bracketing
  interval.** Dates are sorted while keeping each flow paired with its date,
  and flows are sign-normalized so the earliest flow is negative. The solver
  scans a candidate-rate grid and bisects only the first interval whose
  endpoints straddle zero, returning `null` when no root can be bracketed.
  Previously an unsorted input or an interval with equal-sign endpoints could
  return a bogus rate.
- **`Distributions.gammaPdf` no longer returns `NaN` at `x = 0`.**
  `gammaPdf(0, 1, scale)` now returns `1 / scale` (shape `== 1`), `0` for
  shape `> 1`, and `+Infinity` for shape `< 1`, matching the gamma density
  limit. Non-finite `shape`/`scale` and non-finite `x` are handled explicitly.
- **Distribution helpers validate their inputs.** `studentTPdf` requires a
  finite `df`, `normalInvCdf` rejects non-finite `p`, `binomialPmf` returns
  `0` for `NaN` `p`, and `exponentialPdf`/`exponentialCdf`/`uniformPdf`/
  `uniformCdf` no longer leak `NaN`.
- **Numerical solvers validate their options.** `bisection` throws
  `ArgumentError` for non-finite bounds, `tolerance <= 0` or non-finite, and
  `maxIterations < 1`, uses an overflow-safe midpoint, and returns `null` when
  `f` evaluates to `NaN`. `newtonRaphson`/`secant` validate their initial
  guesses and options and bail out on non-finite iterates. `derivative`/
  `secondDerivative` reject `h <= 0` or non-finite. `piecewiseLinear` rejects
  abscissae that are not strictly ascending.
- **Graph algorithms validate edges and weights.** `dijkstra` and
  `dijkstraPath` now throw `ArgumentError` on negative edge weights instead of
  returning silently wrong distances (use `bellmanFord` for negative weights).
  All graph entry points (`dijkstra`, `dijkstraPath`, `bellmanFord`,
  `floydWarshall`, `prim`, `kruskal`, `topologicalSort`,
  `connectedComponents`) reject out-of-range endpoints, non-finite weights and
  out-of-range adjacency indices.
- **ERP inventory validates inputs.** `weightedAverageCost` and
  `weightedAverageCostTyped` reject non-finite or negative quantity/unit cost,
  `abcClassification`/`abcClassificationTyped` require thresholds in `(0, 1]`
  with `a < b`, `safetyStock` rejects negative or non-finite `zScore`/
  `stdDev`, and `fillRate` rejects negative or non-finite demand/stockouts.
- **Payroll validates inputs.** `progressiveTax`/`progressiveTaxTyped` reject
  non-finite gross and brackets whose ceilings are not strictly ascending or
  whose rate is outside `[0, 1]`; `overtime` rejects negative or non-finite
  arguments.
- **`Matrix.rank` validates its tolerance** (must be finite and non-negative).
- **`Quat` edge cases.** `fromAxisAngle` throws on a zero axis or non-finite
  arguments; `fromRotationBetween` returns a normalized quaternion for
  antipodal vectors instead of one with a residual `w`; `slerp` documents that
  a zero quaternion is treated as identity.

### Added

- **`Money.fromMinorUnitsChecked`** — a non-`const` factory that validates
  `scale` and `currency` in every build mode (the `const Money.fromMinorUnits`
  constructor keeps its `assert` bounds for API compatibility).

### Tests

- Added `test/hardening_1_4_test.dart` (31 regression tests) covering every
  fix above. Total suite: 165/165 passing, `dart analyze --fatal-infos` clean.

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
