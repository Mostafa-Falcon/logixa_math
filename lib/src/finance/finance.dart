import 'dart:math';

import 'package:meta/meta.dart';

/// Immutable row in a loan amortization schedule.
@immutable
class AmortizationEntry {
  /// Creates an amortization schedule entry for [period].
  const AmortizationEntry({
    required this.period,
    required this.payment,
    required this.principal,
    required this.interest,
    required this.remainingBalance,
  });

  /// 1-indexed payment period.
  final int period;

  /// Total scheduled payment for this period.
  final double payment;

  /// Portion of [payment] reducing loan principal.
  final double principal;

  /// Portion of [payment] paying accrued interest.
  final double interest;

  /// Principal balance remaining after this payment.
  final double remainingBalance;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AmortizationEntry &&
          runtimeType == other.runtimeType &&
          period == other.period &&
          payment == other.payment &&
          principal == other.principal &&
          interest == other.interest &&
          remainingBalance == other.remainingBalance;

  @override
  int get hashCode =>
      Object.hash(period, payment, principal, interest, remainingBalance);

  @override
  String toString() =>
      'AmortizationEntry(period: $period, payment: $payment, '
      'principal: $principal, interest: $interest, balance: $remainingBalance)';
}

/// Financial calculations: time-value-of-money, loans, returns, taxes, and depreciation.
class Finance {
  /// Profit = `revenue - cost`.
  static double profit(double revenue, double cost) => revenue - cost;

  /// Profit margin = `(revenue - cost) / revenue`. Returns `0` if [revenue] is `0`.
  static double margin(double revenue, double cost) =>
      revenue == 0 ? 0 : (revenue - cost) / revenue;

  /// Markup = `(price - cost) / cost`. Returns `0` if [cost] is `0`.
  static double markup(double cost, double price) =>
      cost == 0 ? 0 : (price - cost) / cost;

  /// Return on investment = `gain / investment`. Returns `0` if [investment] is `0`.
  static double roi(double gain, double investment) =>
      investment == 0 ? 0 : gain / investment;

  /// Break-even units = `fixedCost / (price - varCost)`.
  ///
  /// Returns `double.infinity` when contribution margin `price - varCost == 0`.
  static double breakEven(double fixedCost, double price, double varCost) {
    final denom = price - varCost;
    return denom == 0 ? double.infinity : fixedCost / denom;
  }

  /// Percentage change from [oldValue] to [newValue] as a decimal fraction.
  ///
  /// Returns `0` when [oldValue] is `0`.
  static double percentageChange(double oldValue, double newValue) =>
      oldValue == 0 ? 0 : (newValue - oldValue) / oldValue;

  /// Discount amount for [price] at [discountRate] (e.g., `0.15` for 15%).
  static double discountAmount(double price, double discountRate) =>
      price * discountRate;

  /// Final price after applying [discountRate] to [price].
  static double discountedPrice(double price, double discountRate) =>
      price * (1 - discountRate);

  /// Adds tax (e.g., VAT) to a net [amount]: `amount * (1 + taxRate)`.
  static double addTax(double amount, double taxRate) => amount * (1 + taxRate);

  /// Extracts the tax portion from a tax-inclusive [grossAmount].
  static double extractTax(double grossAmount, double taxRate) =>
      taxRate <= -1 ? 0 : grossAmount - netFromGrossTax(grossAmount, taxRate);

  /// Extracts the net pre-tax amount from a tax-inclusive [grossAmount].
  static double netFromGrossTax(double grossAmount, double taxRate) =>
      taxRate == -1 ? 0 : grossAmount / (1 + taxRate);

  /// Compound interest future value: `p * (1 + r/n)^(n*t)`.
  ///
  /// Returns [p] if compounding frequency [n] <= 0 or time [t] <= 0.
  static double compoundInterest(double p, double r, int n, int t) {
    if (n <= 0 || t <= 0) return p;
    return p * pow(1 + r / n, n * t);
  }

  /// Continuous compounding future value: `principal * e^(rate * years)`.
  static double continuousCompoundInterest(
    double principal,
    double rate,
    double years,
  ) => principal * exp(rate * years);

  /// Effective Annual Rate (EAR) from [nominalRate] compounded [periodsPerYear] times.
  static double effectiveAnnualRate(double nominalRate, int periodsPerYear) {
    if (periodsPerYear <= 0) return nominalRate;
    return pow(1 + nominalRate / periodsPerYear, periodsPerYear) - 1;
  }

  /// Nominal annual rate equivalent to [effectiveRate] compounded [periodsPerYear] times.
  static double nominalRate(double effectiveRate, int periodsPerYear) {
    if (periodsPerYear <= 0) return effectiveRate;
    return periodsPerYear * (pow(1 + effectiveRate, 1 / periodsPerYear) - 1);
  }

  /// Simple interest: `p * r * t`.
  static double simpleInterest(double p, double r, double t) => p * r * t;

  /// Net present value of [cashFlows] at [rate] (`index 0 = period 0`).
  static double npv(List<double> cashFlows, double rate) {
    if (cashFlows.isEmpty) return 0;
    if (rate <= -1) return double.nan;
    var total = 0.0;
    for (var i = 0; i < cashFlows.length; i++) {
      total += cashFlows[i] / pow(1 + rate, i);
    }
    return total;
  }

  /// Net present value of irregular [cashFlows] occurring at [dates] discounted
  /// at annual [rate] (`Actual/365`).
  ///
  /// Returns `0` when [cashFlows] is empty or does not match [dates] in
  /// length. Returns `NaN` when [rate] is not finite or `<= -1`.
  ///
  /// Day fractions are computed from the full sub-day duration in
  /// microseconds (`inMicroseconds / Duration.microsecondsPerDay`) divided by
  /// `365`, i.e. the `Actual/365` year fraction used by the XIRR convention.
  /// Sub-day precision is preserved (whole hours are not truncated), so cash
  /// flows that are minutes apart are discounted accurately.
  static double xnpv(
    List<double> cashFlows,
    List<DateTime> dates,
    double rate,
  ) {
    if (cashFlows.isEmpty || cashFlows.length != dates.length) return 0;
    if (!rate.isFinite || rate <= -1) return double.nan;
    final t0 = dates.first;
    var total = 0.0;
    for (var i = 0; i < cashFlows.length; i++) {
      // Actual/365 year fraction: full sub-day duration in days, annualised.
      final days =
          dates[i].difference(t0).inMicroseconds /
          Duration.microsecondsPerDay /
          365.0;
      total += cashFlows[i] / pow(1 + rate, days);
    }
    return total;
  }

  /// Internal Rate of Return for irregular cash flows (`XIRR`, `Actual/365`).
  ///
  /// Returns `null` if inputs are mismatched, lack both positive and negative
  /// cash flows, or no root can be bracketed. Dates do not need to be sorted:
  /// the earliest date is used as the discounting origin so every time offset
  /// is non-negative, and the result is independent of the input order.
  ///
  /// The search scans a grid of candidate rates from `-99.99%` up to `1000%`
  /// and bisects the first interval whose endpoints straddle zero, so a
  /// non-bracketing interval is never bisected (which would silently converge
  /// to an endpoint instead of a root).
  static double? xirr(List<double> cashFlows, List<DateTime> dates) {
    if (cashFlows.length < 2 || cashFlows.length != dates.length) return null;
    final hasPositive = cashFlows.any((c) => c > 0);
    final hasNegative = cashFlows.any((c) => c < 0);
    if (!hasPositive || !hasNegative) return null;

    // Sort by date (keeping cash-flow pairing) so `xnpv` discounts from the
    // earliest date instead of assuming the first element is the earliest.
    final indices = List<int>.generate(dates.length, (i) => i)
      ..sort((a, b) => dates[a].compareTo(dates[b]));
    final sortedFlows = [for (final i in indices) cashFlows[i]];
    final sortedDates = [for (final i in indices) dates[i]];

    // Normalize so the earliest flow is negative. `xnpv` keeps the sign of the
    // earliest cash flow, so this makes the function start negative just above
    // -1 and guarantees the search below is direction-consistent.
    final flip = sortedFlows.first > 0 ? -1.0 : 1.0;
    final flows = [for (final c in sortedFlows) c * flip];

    // Candidate rates covering the practical XIRR domain. The grid is dense
    // near -1 (where discount factors blow up) and coarse in the high range.
    const grid = <double>[
      -0.9999,
      -0.999,
      -0.99,
      -0.95,
      -0.9,
      -0.8,
      -0.7,
      -0.6,
      -0.5,
      -0.4,
      -0.3,
      -0.2,
      -0.1,
      -0.05,
      0,
      0.05,
      0.1,
      0.15,
      0.2,
      0.3,
      0.4,
      0.5,
      0.75,
      1,
      1.5,
      2,
      3,
      5,
      10,
      100,
      1000,
    ];

    var lo = grid.first;
    var hi = grid.first;
    var flo = xnpv(flows, sortedDates, lo);

    // Find the first adjacent pair of grid points whose values straddle zero
    // (or hit it exactly). Skip pairs where either value is not finite.
    var bracketed = false;
    for (var i = 1; i < grid.length; i++) {
      final next = grid[i];
      final fnext = xnpv(flows, sortedDates, next);
      if (!flo.isFinite || !fnext.isFinite) {
        lo = next;
        flo = fnext;
        continue;
      }
      if (flo == 0) return lo;
      if (fnext == 0) return next;
      if (flo.sign != fnext.sign) {
        hi = next;
        bracketed = true;
        break;
      }
      lo = next;
      flo = fnext;
    }
    if (!bracketed) return null;

    for (var i = 0; i < 120; i++) {
      final mid = lo + (hi - lo) / 2;
      final fmid = xnpv(flows, sortedDates, mid);
      if (fmid.abs() < 1e-11 || (hi - lo) / 2 < 1e-12) return mid;
      if (flo * fmid <= 0) {
        hi = mid;
      } else {
        lo = mid;
        flo = fmid;
      }
    }
    return (lo + hi) / 2;
  }

  /// Discovers real XIRR roots across `(-0.9999, 1000]` for schedules with
  /// multiple sign changes (such as `[-100, 230, -132]`).
  ///
  /// This is a numerical grid search: roots that fall inside the sampled
  /// intervals are detected, but the method is not a mathematical guarantee
  /// to discover every possible root for arbitrary schedules.
  ///
  /// Roots are deduplicated within `1e-6` and returned in ascending order.
  static List<double> xirrAll(List<double> cashFlows, List<DateTime> dates) =>
      xirrWithDiagnostics(cashFlows, dates).roots;

  /// Computes XIRR together with full multi-root and solver diagnostics.
  ///
  /// Returns every bracketed root in [LxXirrResult.roots] so callers can
  /// detect non-unique IRR schedules instead of silently assuming uniqueness.
  static LxXirrResult xirrWithDiagnostics(
    List<double> cashFlows,
    List<DateTime> dates,
  ) {
    if (cashFlows.length < 2 || cashFlows.length != dates.length) {
      return const LxXirrResult(
        roots: <double>[],
        iterations: 0,
        failureReason: 'Mismatched or insufficient cash flow entries.',
      );
    }
    if (cashFlows.any((c) => !c.isFinite)) {
      return const LxXirrResult(
        roots: <double>[],
        iterations: 0,
        failureReason: 'Cash flows must be finite numbers.',
      );
    }
    final hasPositive = cashFlows.any((c) => c > 0);
    final hasNegative = cashFlows.any((c) => c < 0);
    if (!hasPositive || !hasNegative) {
      return const LxXirrResult(
        roots: <double>[],
        iterations: 0,
        failureReason:
            'Cash flows must contain both positive and negative values.',
      );
    }

    final indices = List<int>.generate(dates.length, (i) => i)
      ..sort((a, b) => dates[a].compareTo(dates[b]));
    final sortedFlows = [for (final i in indices) cashFlows[i]];
    final sortedDates = [for (final i in indices) dates[i]];
    final flip = sortedFlows.first > 0 ? -1.0 : 1.0;
    final flows = [for (final c in sortedFlows) c * flip];

    // Build an adaptive dense grid across (-0.9999, 1000]:
    // - 0.002 resolution in [-0.5, 0.5] so close double roots (e.g. 10% & 11%)
    //   have opposite signs at intermediate sample points,
    // - 0.02 resolution in (0.5, 2.0] and 0.01 resolution in [-0.95, -0.5),
    // - a coarse tail above 200% up to 1000.
    // The sub-ranges are contiguous (no gap at the 0.5 / 2.0 boundaries):
    // a root that falls inside a gap would never be bracketed and XIRR would
    // report "no root" for a valid schedule.
    final grid = <double>[
      -0.9999,
      -0.999,
      -0.995,
      -0.99,
      -0.98,
      for (var i = 0; i <= 45; i++) -0.95 + i * 0.01,
      for (var i = 0; i <= 500; i++) -0.50 + i * 0.002,
      for (var i = 0; i <= 75; i++) 0.51 + i * 0.02,
      3,
      5,
      10,
      25,
      50,
      100,
      250,
      1000,
    ];
    // Keep the endpoint explicit even if a future edit changes the loop count.
    if (!grid.contains(2)) {
      final insertAt = grid.indexWhere((rate) => rate > 2);
      grid.insert(insertAt == -1 ? grid.length : insertAt, 2);
    }
    final absoluteFlowSum = flows.fold<double>(
      0,
      (sum, value) => sum + value.abs(),
    );

    final roots = <double>[];
    var totalIterations = 0;

    void addRoot(double candidate) {
      if (!candidate.isFinite) return;
      for (final existing in roots) {
        if ((existing - candidate).abs() < 1e-6) return;
      }
      roots.add(candidate);
    }

    var lo = grid.first;
    var flo = xnpv(flows, sortedDates, lo);
    var prevSlopeSign = 0;

    for (var i = 1; i < grid.length; i++) {
      final hi = grid[i];
      final fhi = xnpv(flows, sortedDates, hi);
      if (!flo.isFinite || !fhi.isFinite) {
        lo = hi;
        flo = fhi;
        prevSlopeSign = 0;
        continue;
      }
      if (flo.abs() < 1e-11) addRoot(lo);
      if (fhi.abs() < 1e-11) addRoot(hi);
      if (flo.sign != fhi.sign) {
        var bLo = lo;
        var bHi = hi;
        var bFlo = flo;
        for (var iter = 0; iter < 120; iter++) {
          totalIterations++;
          final mid = bLo + (bHi - bLo) / 2;
          final fmid = xnpv(flows, sortedDates, mid);
          if (!fmid.isFinite) break;
          if (fmid.abs() < 1e-11 || (bHi - bLo) / 2 < 1e-12) {
            addRoot(mid);
            break;
          }
          if (bFlo * fmid <= 0) {
            bHi = mid;
          } else {
            bLo = mid;
            bFlo = fmid;
          }
        }
      } else {
        // Golden-section minimization inside same-sign intervals around a slope
        // reversal to catch even-multiplicity (tangent) roots such as (r - 0.1)^2 = 0.
        final diff = fhi - flo;
        final slopeSign = diff == 0 ? 0 : (diff > 0 ? 1 : -1);
        if (prevSlopeSign != 0 &&
            slopeSign != 0 &&
            slopeSign != prevSlopeSign) {
          const invPhi = 0.6180339887498949;
          var gLo = grid[i - 2];
          var gHi = hi;
          var x1 = gHi - invPhi * (gHi - gLo);
          var x2 = gLo + invPhi * (gHi - gLo);
          var f1 = xnpv(flows, sortedDates, x1).abs();
          var f2 = xnpv(flows, sortedDates, x2).abs();
          for (var iter = 0; iter < 90; iter++) {
            totalIterations++;
            if ((gHi - gLo) < 1e-12) break;
            if (f1 < f2) {
              gHi = x2;
              x2 = x1;
              f2 = f1;
              x1 = gHi - invPhi * (gHi - gLo);
              f1 = xnpv(flows, sortedDates, x1).abs();
            } else {
              gLo = x1;
              x1 = x2;
              f1 = f2;
              x2 = gLo + invPhi * (gHi - gLo);
              f2 = xnpv(flows, sortedDates, x2).abs();
            }
          }
          final bestRate = (gLo + gHi) / 2;
          final bestVal = xnpv(flows, sortedDates, bestRate);
          final residual = absoluteFlowSum == 0
              ? double.infinity
              : bestVal.abs() / absoluteFlowSum;
          if (bestVal.isFinite && residual < 1e-10) {
            addRoot(bestRate);
          }
        }
        if (slopeSign != 0) {
          prevSlopeSign = slopeSign;
        }
      }
      lo = hi;
      flo = fhi;
    }

    roots.sort();
    return LxXirrResult(
      roots: List<double>.unmodifiable(roots),
      iterations: totalIterations,
      failureReason: roots.isEmpty
          ? 'No root bracketed across search grid.'
          : null,
    );
  }

  /// Profitability index: `PV(future cash flows) / |initial investment|`.
  ///
  /// Expects `cashFlows[0]` to be the negative initial outlay. Returns `0` if invalid.
  static double profitabilityIndex(List<double> cashFlows, double rate) {
    if (cashFlows.length < 2 || cashFlows.first == 0) return 0;
    var pvFuture = 0.0;
    for (var i = 1; i < cashFlows.length; i++) {
      pvFuture += cashFlows[i] / pow(1 + rate, i);
    }
    return pvFuture / cashFlows.first.abs();
  }

  /// Present value of a future amount [fv] at [rate] over [periods].
  static double presentValue(double fv, double rate, int periods) {
    final denom = pow(1 + rate, periods);
    return denom == 0 ? 0 : fv / denom;
  }

  /// Future value of [pv] at [rate] over [periods].
  static double futureValue(double pv, double rate, int periods) =>
      pv * pow(1 + rate, periods);

  /// Present value of an ordinary annuity: `pmt * (1 - (1+r)^-n) / r`.
  static double annuityPV(double pmt, double rate, int periods) {
    if (rate == 0) return pmt * periods;
    return pmt * (1 - pow(1 + rate, -periods)) / rate;
  }

  /// Future value of an ordinary annuity: `pmt * ((1+r)^n - 1) / r`.
  static double annuityFV(double pmt, double rate, int periods) {
    if (rate == 0) return pmt * periods;
    return pmt * (pow(1 + rate, periods) - 1) / rate;
  }

  /// Loan periodic payment (PMT): `P * r / (1 - (1+r)^-n)`.
  ///
  /// Returns `0` if [periods] <= 0.
  static double payment(double principal, double rate, int periods) {
    if (periods <= 0) return 0;
    if (rate == 0) return principal / periods;
    return principal * rate / (1 - pow(1 + rate, -periods));
  }

  /// Remaining loan balance after [paymentsMade] out of [totalPeriods] payments
  /// at periodic interest [rate].
  static double remainingBalance(
    double principal,
    double rate,
    int totalPeriods,
    int paymentsMade,
  ) {
    if (totalPeriods <= 0 || paymentsMade <= 0) return principal;
    if (paymentsMade >= totalPeriods) return 0;
    if (rate == 0) {
      return principal * (1 - paymentsMade / totalPeriods);
    }
    final factorN = pow(1 + rate, totalPeriods);
    final factorK = pow(1 + rate, paymentsMade);
    return principal * (factorN - factorK) / (factorN - 1);
  }

  /// Generates a complete loan amortization schedule.
  ///
  /// [periodicRate] is the interest rate per period (e.g., `annualRate / 12` for
  /// monthly loans). Returns an empty list if [periods] <= 0 or [principal] <= 0.
  static List<AmortizationEntry> amortizationSchedule(
    double principal,
    double periodicRate,
    int periods,
  ) {
    if (periods <= 0 || principal <= 0) return const [];
    final pmt = payment(principal, periodicRate, periods);
    var balance = principal;
    final entries = <AmortizationEntry>[];
    for (var period = 1; period <= periods; period++) {
      final interest = balance * periodicRate;
      var principalPaid = pmt - interest;
      if (period == periods || principalPaid > balance) {
        principalPaid = balance;
      }
      balance = max(0, balance - principalPaid);
      entries.add(
        AmortizationEntry(
          period: period,
          payment: principalPaid + interest,
          principal: principalPaid,
          interest: interest,
          remainingBalance: balance,
        ),
      );
    }
    return entries;
  }

  /// Internal Rate of Return (IRR) for [cashFlows] using bracketed bisection.
  ///
  /// Returns `null` if [cashFlows] has fewer than 2 entries, lacks both positive
  /// and negative cash flows, or does not converge within the bracket.
  static double? irr(List<double> cashFlows) {
    if (cashFlows.length < 2) return null;
    final hasPositive = cashFlows.any((c) => c > 0);
    final hasNegative = cashFlows.any((c) => c < 0);
    if (!hasPositive || !hasNegative) return null;

    var lo = -0.9999;
    var hi = 1000.0;
    var flo = npv(cashFlows, lo);
    final fhi = npv(cashFlows, hi);
    if (flo == 0) return lo;
    if (fhi == 0) return hi;
    if (flo.isNaN || fhi.isNaN || flo * fhi > 0) return null;

    for (var i = 0; i < 120; i++) {
      final mid = (lo + hi) / 2;
      final fmid = npv(cashFlows, mid);
      if (fmid.abs() < 1e-11 || (hi - lo) / 2 < 1e-12) return mid;
      if (flo * fmid <= 0) {
        hi = mid;
      } else {
        lo = mid;
        flo = fmid;
      }
    }
    return (lo + hi) / 2;
  }

  /// Modified Internal Rate of Return (MIRR).
  ///
  /// [financeRate] discounts negative cash flows and [reinvestRate] compounds
  /// positive cash flows. Returns `null` if [cashFlows] has fewer than 2 entries
  /// or lacks both positive and negative flows.
  static double? mirr(
    List<double> cashFlows,
    double financeRate,
    double reinvestRate,
  ) {
    if (cashFlows.length < 2) return null;
    final n = cashFlows.length;
    var pvNegatives = 0.0;
    var fvPositives = 0.0;
    for (var i = 0; i < n; i++) {
      if (cashFlows[i] < 0) {
        pvNegatives += cashFlows[i] / pow(1 + financeRate, i);
      } else if (cashFlows[i] > 0) {
        fvPositives += cashFlows[i] * pow(1 + reinvestRate, n - 1 - i);
      }
    }
    if (pvNegatives >= 0 || fvPositives <= 0) return null;
    return pow(fvPositives / -pvNegatives, 1 / (n - 1)) - 1;
  }

  /// Undiscounted payback period (in periods/years) for [cashFlows].
  ///
  /// Returns `null` if cumulative cash flows never recover to >= 0.
  static double? paybackPeriod(List<double> cashFlows) {
    var cumulative = 0.0;
    for (var i = 0; i < cashFlows.length; i++) {
      cumulative += cashFlows[i];
      if (cumulative >= 0) {
        if (i == 0) return 0;
        final prev = cumulative - cashFlows[i];
        return cashFlows[i] == 0
            ? i.toDouble()
            : (i - 1) + (0 - prev) / cashFlows[i];
      }
    }
    return null;
  }

  /// Discounted payback period (in periods/years) at discount [rate].
  static double? discountedPaybackPeriod(List<double> cashFlows, double rate) {
    final discounted = <double>[];
    for (var i = 0; i < cashFlows.length; i++) {
      discounted.add(cashFlows[i] / pow(1 + rate, i));
    }
    return paybackPeriod(discounted);
  }

  /// Compound Annual Growth Rate: `(end / start)^(1 / years) - 1`.
  ///
  /// Returns `0` if [years] <= 0 or [start] <= 0 or [end] < 0.
  static double cagr(double start, double end, int years) {
    if (years <= 0 || start <= 0 || end < 0) return 0;
    return pow(end / start, 1 / years) - 1;
  }

  /// Weighted Average Cost of Capital: `(E/V)*Re + (D/V)*Rd*(1 - Tc)`.
  static double wacc(
    double equity,
    double debt,
    double costEquity,
    double costDebt,
    double taxRate,
  ) {
    final v = equity + debt;
    if (v == 0) return 0;
    return (equity / v) * costEquity + (debt / v) * costDebt * (1 - taxRate);
  }

  /// Straight-line depreciation per year: `(cost - salvage) / life`.
  static double depreciationSL(double cost, double salvage, int life) =>
      life <= 0 ? 0 : (cost - salvage) / life;

  /// Declining balance depreciation for a given 1-indexed [year].
  static double depreciationDB(double cost, double rate, int year) {
    if (year < 1) return 0;
    var bookValue = cost;
    for (var i = 1; i < year; i++) {
      bookValue -= bookValue * rate;
    }
    return bookValue * rate;
  }

  /// Double-declining balance depreciation for a given 1-indexed [year],
  /// capped so book value never falls below [salvage].
  static double depreciationDDB(
    double cost,
    double salvage,
    int life,
    int year,
  ) {
    if (life <= 0 || year < 1 || cost <= salvage) return 0;
    final rate = 2 / life;
    var bookValue = cost;
    for (var i = 1; i < year; i++) {
      final dep = min(bookValue * rate, bookValue - salvage);
      bookValue -= dep;
      if (bookValue <= salvage) return 0;
    }
    final dep = bookValue * rate;
    return bookValue - dep < salvage ? bookValue - salvage : dep;
  }

  /// Sum-of-years-digits depreciation for a given 1-indexed [year].
  static double depreciationSYD(
    double cost,
    double salvage,
    int life,
    int year,
  ) {
    if (life <= 0 || year < 1 || year > life) return 0;
    final sum = life * (life + 1) ~/ 2;
    final remaining = life - year + 1;
    return (cost - salvage) * remaining / sum;
  }

  /// Schedules a [loan] and returns the full amortization table.
  ///
  /// Convenience wrapper around `amortizationSchedule` that accepts a typed
  /// [Loan] description (annual rate, payment frequency, fees and grace
  /// periods) and returns every installment in order.
  static List<AmortizationEntry> loanSchedule(Loan loan) {
    final periodicRate = loan.periodicRate;
    final n = loan.periods;
    if (n <= 0 || loan.principal <= 0) return const [];
    final entries = <AmortizationEntry>[];
    var balance = loan.principal + loan.financingFees;
    final pmt = loan.balloon > 0
        ? payment(max(0, balance - loan.balloon), periodicRate, n)
        : payment(balance, periodicRate, n);
    for (var period = 1; period <= n; period++) {
      final interest = balance * periodicRate;
      if (period <= loan.gracePeriods) {
        // Interest-only grace period: payment covers interest only.
        final payment = interest;
        balance = max(0, balance);
        entries.add(
          AmortizationEntry(
            period: period,
            payment: payment,
            principal: 0,
            interest: interest,
            remainingBalance: balance,
          ),
        );
        continue;
      }
      final last = period == n;
      var principalPaid = last ? balance : pmt - interest;
      if (principalPaid > balance) principalPaid = balance;
      balance = max(0, balance - principalPaid);
      entries.add(
        AmortizationEntry(
          period: period,
          payment: principalPaid + interest + (last ? loan.balloon : 0),
          principal: principalPaid,
          interest: interest,
          remainingBalance: balance,
        ),
      );
    }
    return entries;
  }
}

/// Typed loan description used by [Finance.loanSchedule].
class Loan {
  /// Creates a loan description.
  ///
  /// [annualRate] is a decimal rate (e.g. `0.12` for 12%).
  /// [paymentsPerYear] defaults to 12 (monthly installments).
  const Loan({
    required this.principal,
    required this.annualRate,
    required this.years,
    this.paymentsPerYear = 12,
    this.financingFees = 0,
    this.gracePeriods = 0,
    this.balloon = 0,
  });

  /// Borrowed amount.
  final double principal;

  /// Nominal annual interest rate as a decimal.
  final double annualRate;

  /// Loan term in years.
  final int years;

  /// Number of installments per year (12 monthly, 4 quarterly, ...).
  final int paymentsPerYear;

  /// Upfront fees rolled into the financed balance.
  final double financingFees;

  /// Leading periods that are interest-only.
  final int gracePeriods;

  /// Remaining balance due at the last installment.
  final double balloon;

  /// Interest rate per installment.
  double get periodicRate => annualRate / paymentsPerYear;

  /// Total number of installments.
  int get periods => years * paymentsPerYear;

  /// Regular installment amount (excluding the final balloon).
  double get installment => Finance.payment(
    max(0, principal + financingFees - (balloon > 0 ? balloon : 0)),
    periodicRate,
    periods,
  );
}

/// Diagnostic report returned by [Finance.xirrWithDiagnostics].
class LxXirrResult {
  /// Creates an immutable XIRR solver diagnostic snapshot.
  const LxXirrResult({
    required this.roots,
    required this.iterations,
    this.failureReason,
  });

  /// All distinct roots discovered in ascending order.
  final List<double> roots;

  /// Total bisection iterations performed across bracketed intervals.
  final int iterations;

  /// Reason solving did not produce a root, when [roots] is empty.
  final String? failureReason;

  /// Whether at least one root converged.
  bool get hasRoot => roots.isNotEmpty;

  /// Whether multiple real roots exist for the cash flow schedule.
  bool get hasMultipleRoots => roots.length > 1;

  /// Lowest-magnitude / primary root, or `null` when [roots] is empty.
  double? get primaryRate => roots.isEmpty ? null : roots.first;
}
