# Changelog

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
