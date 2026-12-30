import 'package:meta/meta.dart';

/// Immutable progressive income-tax bracket with upper [ceiling] and [rate].
@immutable
class TaxBracket {
  /// Creates a progressive tax bracket.
  const TaxBracket({required this.ceiling, required this.rate});

  /// Inclusive upper income threshold (use `double.infinity` for the top slab).
  final double ceiling;

  /// Marginal tax rate for income falling in this bracket (for example `0.15`).
  final double rate;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaxBracket &&
          runtimeType == other.runtimeType &&
          ceiling == other.ceiling &&
          rate == other.rate;

  @override
  int get hashCode => Object.hash(ceiling, rate);
}

/// Detailed breakdown of an employee's end-of-service gratuity calculation.
@immutable
class GratuityBreakdown {
  /// Creates an end-of-service gratuity breakdown.
  const GratuityBreakdown({
    required this.totalGratuity,
    required this.firstFiveYearsAmount,
    required this.subsequentYearsAmount,
    required this.appliedMultiplier,
    required this.yearsOfService,
  });

  /// Final payable gratuity amount after any resignation scaling.
  final double totalGratuity;

  /// Base gratuity accrued for up to the first 5 years (0.5 month/year).
  final double firstFiveYearsAmount;

  /// Base gratuity accrued for service beyond 5 years (1.0 month/year).
  final double subsequentYearsAmount;

  /// Multiplier applied (`1.0` for termination; scaled for resignation).
  final double appliedMultiplier;

  /// Total years of service evaluated.
  final double yearsOfService;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GratuityBreakdown &&
          runtimeType == other.runtimeType &&
          totalGratuity == other.totalGratuity &&
          firstFiveYearsAmount == other.firstFiveYearsAmount &&
          subsequentYearsAmount == other.subsequentYearsAmount &&
          appliedMultiplier == other.appliedMultiplier &&
          yearsOfService == other.yearsOfService;

  @override
  int get hashCode => Object.hash(
    totalGratuity,
    firstFiveYearsAmount,
    subsequentYearsAmount,
    appliedMultiplier,
    yearsOfService,
  );
}

/// HR and payroll calculations for ERP systems.
class Payroll {
  /// Net salary = `gross - deductions`.
  static double netSalary(double gross, double deductions) =>
      gross - deductions;

  /// Gross from net: `net + deductions`.
  static double grossFromNet(double net, double deductions) => net + deductions;

  /// Flat tax = `gross * rate`.
  static double tax(double gross, double rate) => gross <= 0 ? 0 : gross * rate;

  /// Progressive tax across [brackets] (`{ceil, rate}` in ascending `ceil` order).
  ///
  /// Returns `0` when [gross] <= 0 or [brackets] is empty.
  /// Throws [ArgumentError] when [gross] is not finite, when [brackets] are
  /// not in ascending ceiling order, or when any rate is not finite or outside
  /// `[0, 1]`.
  static double progressiveTax(
    double gross,
    List<Map<String, double>> brackets,
  ) {
    if (!gross.isFinite) {
      throw ArgumentError.value(gross, 'gross', 'Must be finite.');
    }
    if (gross <= 0 || brackets.isEmpty) return 0;
    var remaining = gross;
    var totalTax = 0.0;
    var prevCeil = 0.0;
    for (final b in brackets) {
      final ceil = b['ceil']!;
      final rate = b['rate']!;
      _validateBracket(prevCeil, ceil, rate);
      final slab = ceil - prevCeil;
      if (slab <= 0) continue;
      if (remaining <= slab) {
        return totalTax + remaining * rate;
      }
      totalTax += slab * rate;
      remaining -= slab;
      prevCeil = ceil;
    }
    return totalTax;
  }

  /// Progressive tax across typed [brackets] in ascending [TaxBracket.ceiling] order.
  ///
  /// Throws [ArgumentError] when [gross] is not finite, when [brackets] are
  /// not in ascending [TaxBracket.ceiling] order, or when any
  /// [TaxBracket.rate] is not finite or outside `[0, 1]`.
  static double progressiveTaxTyped(double gross, List<TaxBracket> brackets) {
    if (!gross.isFinite) {
      throw ArgumentError.value(gross, 'gross', 'Must be finite.');
    }
    if (gross <= 0 || brackets.isEmpty) return 0;
    var remaining = gross;
    var totalTax = 0.0;
    var prevCeil = 0.0;
    for (final b in brackets) {
      _validateBracket(prevCeil, b.ceiling, b.rate);
      final slab = b.ceiling - prevCeil;
      if (slab <= 0) continue;
      if (remaining <= slab) {
        return totalTax + remaining * b.rate;
      }
      totalTax += slab * b.rate;
      remaining -= slab;
      prevCeil = b.ceiling;
    }
    return totalTax;
  }

  /// Validates one tax bracket against the previous ceiling.
  static void _validateBracket(double prevCeil, double ceil, double rate) {
    if (ceil.isNaN || ceil <= prevCeil) {
      throw ArgumentError(
        'Tax brackets must be in strictly ascending ceiling order '
        '($prevCeil -> $ceil).',
      );
    }
    if (!rate.isFinite || rate < 0 || rate > 1) {
      throw ArgumentError.value(rate, 'rate', 'Must be finite and in [0, 1].');
    }
  }

  /// Effective tax rate using typed [brackets].
  static double effectiveTaxRateTyped(
    double gross,
    List<TaxBracket> brackets,
  ) => (!gross.isFinite || gross <= 0)
      ? 0
      : progressiveTaxTyped(gross, brackets) / gross;

  /// Effective tax rate (`progressiveTax / gross`). Returns `0` if [gross] <= 0.
  static double effectiveTaxRate(
    double gross,
    List<Map<String, double>> brackets,
  ) => gross <= 0 ? 0 : progressiveTax(gross, brackets) / gross;

  /// Overtime pay = `rate * hours * multiplier`.
  ///
  /// Throws [ArgumentError] when any argument is not finite or is negative.
  static double overtime(double rate, double hours, double multiplier) {
    if (!rate.isFinite || !hours.isFinite || !multiplier.isFinite) {
      throw ArgumentError('overtime arguments must be finite.');
    }
    if (rate < 0 || hours < 0 || multiplier < 0) {
      throw ArgumentError('overtime arguments must be >= 0.');
    }
    return rate * hours * multiplier;
  }

  /// Bonus = `base * percent`.
  static double bonus(double base, double percent) => base * percent;

  /// Simple end-of-service calculation: `salary * years`.
  static double endOfService(double salary, int years) =>
      years <= 0 ? 0 : salary * years;

  /// Progressive end-of-service gratuity calculation.
  ///
  /// Accrues half a month's [monthlySalary] per year for the first 5 years and
  /// a full month's salary per year beyond 5 years. When [isResignation] is
  /// `true`, standard tiered multipliers apply (`<2y: 0`, `2-5y: 1/3`,
  /// `5-10y: 2/3`, `>=10y: 1.0`).
  static GratuityBreakdown endOfServiceGratuity({
    required double monthlySalary,
    required double yearsOfService,
    bool isResignation = false,
  }) {
    if (monthlySalary <= 0 || yearsOfService <= 0) {
      return const GratuityBreakdown(
        totalGratuity: 0,
        firstFiveYearsAmount: 0,
        subsequentYearsAmount: 0,
        appliedMultiplier: 0,
        yearsOfService: 0,
      );
    }

    final firstYears = yearsOfService > 5 ? 5.0 : yearsOfService;
    final extraYears = yearsOfService > 5 ? yearsOfService - 5.0 : 0.0;

    final firstAmount = firstYears * (monthlySalary * 0.5);
    final extraAmount = extraYears * monthlySalary;
    final fullAward = firstAmount + extraAmount;

    var multiplier = 1.0;
    if (isResignation) {
      if (yearsOfService < 2) {
        multiplier = 0.0;
      } else if (yearsOfService < 5) {
        multiplier = 1 / 3;
      } else if (yearsOfService < 10) {
        multiplier = 2 / 3;
      } else {
        multiplier = 1.0;
      }
    }

    return GratuityBreakdown(
      totalGratuity: fullAward * multiplier,
      firstFiveYearsAmount: firstAmount,
      subsequentYearsAmount: extraAmount,
      appliedMultiplier: multiplier,
      yearsOfService: yearsOfService,
    );
  }

  /// Hourly rate from monthly salary: `monthlySalary / (hoursPerWeek * weeksPerMonth)`.
  static double hourlyRate(
    double monthlySalary, {
    double hoursPerWeek = 40,
    double weeksPerMonth = 4.33,
  }) {
    final divisor = hoursPerWeek * weeksPerMonth;
    return divisor == 0 ? 0 : monthlySalary / divisor;
  }

  /// Overtime hourly rate = `baseHourly * multiplier` (default `1.5`).
  static double overtimeHourlyRate(
    double baseHourly, {
    double multiplier = 1.5,
  }) => baseHourly * multiplier;

  /// Prorates [monthlySalary] for [workedDays] out of [totalDaysInMonth].
  static double prorateSalary(
    double monthlySalary,
    double workedDays,
    double totalDaysInMonth,
  ) {
    if (totalDaysInMonth <= 0 || workedDays <= 0) return 0;
    return monthlySalary * (workedDays / totalDaysInMonth);
  }

  /// Calculates social insurance contribution capped at [salaryCap].
  static double socialInsurance(
    double grossSalary, {
    double employeeRate = 0.11,
    double salaryCap = double.infinity,
  }) {
    if (grossSalary <= 0 || employeeRate <= 0) return 0;
    final insurable = grossSalary < salaryCap ? grossSalary : salaryCap;
    return insurable * employeeRate;
  }

  /// Monetary value of [unusedLeaveDays] based on [monthlySalary].
  static double leaveEncashment(
    double monthlySalary,
    double unusedLeaveDays, {
    double daysPerMonth = 30,
  }) {
    if (daysPerMonth <= 0 || unusedLeaveDays <= 0) return 0;
    return (monthlySalary / daysPerMonth) * unusedLeaveDays;
  }

  /// Net pay after progressive tax across [brackets] and fixed [deductions].
  static double netPay(
    double gross,
    List<Map<String, double>> brackets, {
    double deductions = 0,
  }) {
    final taxAmount = progressiveTax(gross, brackets);
    return gross - taxAmount - deductions;
  }
}
