import 'dart:math';

import 'package:meta/meta.dart';

/// Immutable stock batch used by [Inventory.weightedAverageCostTyped].
@immutable
class StockBatch {
  /// Creates a stock batch with [quantity] units at [unitCost].
  const StockBatch({required this.quantity, required this.unitCost});

  /// Number of units in this batch.
  final double quantity;

  /// Cost per unit.
  final double unitCost;
}

/// Immutable item input for [Inventory.abcClassificationTyped].
@immutable
class InventoryValueItem {
  /// Creates an inventory valuation item.
  const InventoryValueItem({required this.id, required this.annualValue});

  /// SKU or item identifier.
  final String id;

  /// Total annual consumption value (`annualUnits * unitCost`).
  final double annualValue;
}

/// Immutable ABC Pareto classification output.
@immutable
class AbcClassifiedItem {
  /// Creates a classified ABC inventory record.
  const AbcClassifiedItem({
    required this.id,
    required this.annualValue,
    required this.tier,
  });

  /// SKU or item identifier.
  final String id;

  /// Annual consumption value.
  final double annualValue;

  /// Assigned Pareto tier (`'A'`, `'B'`, or `'C'`).
  final String tier;
}

/// Inventory and supply-chain calculations for ERP systems.
class Inventory {
  /// Reorder point = `avgDemand * leadTime + safetyStock`.
  static double reorderPoint(
    double avgDemand,
    double leadTime,
    double safetyStock,
  ) => avgDemand * leadTime + safetyStock;

  /// Economic Order Quantity (EOQ): `sqrt(2 * demand * orderCost / holdingCost)`.
  ///
  /// Returns `0` when [holdingCost] <= 0 or [demand] <= 0 or [orderCost] <= 0.
  static double eoq(double demand, double orderCost, double holdingCost) {
    if (holdingCost <= 0 || demand <= 0 || orderCost <= 0) return 0;
    return sqrt(2 * demand * orderCost / holdingCost);
  }

  /// Expected number of replenishment orders per year (`demand / orderQuantity`).
  static double ordersPerYear(double demand, double orderQuantity) =>
      orderQuantity <= 0 ? 0 : demand / orderQuantity;

  /// Average days between orders (`daysPerYear / ordersPerYear`).
  static double daysBetweenOrders(
    double demand,
    double orderQuantity, {
    int daysPerYear = 365,
  }) {
    final orders = ordersPerYear(demand, orderQuantity);
    return orders <= 0 ? double.infinity : daysPerYear / orders;
  }

  /// Total annual inventory cost: purchasing + ordering + holding costs.
  ///
  /// Uses [eoq] if [orderQuantity] is omitted.
  static double totalAnnualCost({
    required double demand,
    required double orderCost,
    required double holdingCost,
    double? orderQuantity,
    double unitCost = 0,
  }) {
    final q = orderQuantity ?? eoq(demand, orderCost, holdingCost);
    if (q <= 0) return demand * unitCost;
    final purchasing = demand * unitCost;
    final ordering = (demand / q) * orderCost;
    final holding = (q / 2) * holdingCost;
    return purchasing + ordering + holding;
  }

  /// Inventory turnover = `cogs / avgInventory`. Returns `0` if [avgInventory] <= 0.
  static double turnover(double cogs, double avgInventory) =>
      avgInventory <= 0 ? 0 : cogs / avgInventory;

  /// Days sales of inventory = `365 / turnover`.
  static double daysSalesInventory(double cogs, double avgInventory) {
    final t = turnover(cogs, avgInventory);
    return t == 0 ? double.infinity : 365 / t;
  }

  /// Safety stock using service-level z-score: `zScore * stdDev * sqrt(leadTime)`.
  ///
  /// Throws [ArgumentError] when [zScore], [stdDev] or [leadTime] is not
  /// finite, or when [zScore] or [stdDev] is negative (a negative safety
  /// stock is not meaningful).
  static double safetyStock(double zScore, double stdDev, double leadTime) {
    if (!zScore.isFinite || !stdDev.isFinite || !leadTime.isFinite) {
      throw ArgumentError('safetyStock arguments must be finite.');
    }
    if (zScore < 0) {
      throw ArgumentError.value(zScore, 'zScore', 'Must be >= 0.');
    }
    if (stdDev < 0) {
      throw ArgumentError.value(stdDev, 'stdDev', 'Must be >= 0.');
    }
    if (leadTime <= 0 || stdDev <= 0) return 0;
    return zScore * stdDev * sqrt(leadTime);
  }

  /// Reorder quantity considering EOQ and [currentStock].
  static double reorderQuantity(
    double demand,
    double orderCost,
    double holdingCost,
    double currentStock,
  ) {
    final q = eoq(demand, orderCost, holdingCost);
    return (q - currentStock) > 0 ? q - currentStock : 0;
  }

  /// Fill rate = `1 - (stockouts / demand)`. Returns `1` if [demand] == 0.
  ///
  /// Throws [ArgumentError] when [demand] or [stockouts] is not finite or is
  /// negative (a negative demand/stockout has no physical meaning and used to
  /// silently clamp to `1`).
  static double fillRate(double demand, double stockouts) {
    if (!demand.isFinite || !stockouts.isFinite) {
      throw ArgumentError('fillRate arguments must be finite.');
    }
    if (demand < 0) {
      throw ArgumentError.value(demand, 'demand', 'Must be >= 0.');
    }
    if (stockouts < 0) {
      throw ArgumentError.value(stockouts, 'stockouts', 'Must be >= 0.');
    }
    return demand == 0 ? 1 : (1 - stockouts / demand).clamp(0.0, 1.0);
  }

  /// Gross Margin Return on Inventory Investment (`grossMargin / avgInventoryCost`).
  static double gmroii(double grossMargin, double avgInventoryCost) =>
      avgInventoryCost <= 0 ? 0 : grossMargin / avgInventoryCost;

  /// Sell-through rate (`unitsSold / unitsReceived`).
  static double sellThroughRate(double unitsSold, double unitsReceived) =>
      unitsReceived <= 0 ? 0 : unitsSold / unitsReceived;

  /// Inventory shrinkage rate (`(recordedInventory - actualInventory) / recordedInventory`).
  static double shrinkageRate(
    double recordedInventory,
    double actualInventory,
  ) => recordedInventory <= 0
      ? 0
      : (recordedInventory - actualInventory) / recordedInventory;

  /// Weighted Average Cost (WAC) across typed [batches].
  ///
  /// Batches with non-finite or non-positive quantity, or non-finite or
  /// negative unit cost, are rejected with [ArgumentError] instead of being
  /// silently skipped.
  static double weightedAverageCostTyped(List<StockBatch> batches) {
    var totalQty = 0.0;
    var totalValue = 0.0;
    for (final batch in batches) {
      if (!batch.quantity.isFinite || !batch.unitCost.isFinite) {
        throw ArgumentError('StockBatch quantity and unitCost must be finite.');
      }
      if (batch.quantity < 0) {
        throw ArgumentError.value(batch.quantity, 'quantity', 'Must be >= 0.');
      }
      if (batch.unitCost < 0) {
        throw ArgumentError.value(batch.unitCost, 'unitCost', 'Must be >= 0.');
      }
      if (batch.quantity > 0) {
        totalQty += batch.quantity;
        totalValue += batch.quantity * batch.unitCost;
      }
    }
    return totalQty <= 0 ? 0 : totalValue / totalQty;
  }

  /// Type-safe ABC Pareto classification returning immutable [AbcClassifiedItem]s.
  ///
  /// Throws [ArgumentError] when [aThreshold] or [bThreshold] is outside
  /// `(0, 1]` or `aThreshold >= bThreshold`.
  static List<AbcClassifiedItem> abcClassificationTyped(
    List<InventoryValueItem> items, {
    double aThreshold = 0.7,
    double bThreshold = 0.9,
  }) {
    _validateAbcThresholds(aThreshold, bThreshold);
    if (items.isEmpty) return const [];
    final sorted = List<InventoryValueItem>.from(items)
      ..sort((a, b) => b.annualValue.compareTo(a.annualValue));
    final total = sorted.fold<double>(0, (s, item) => s + item.annualValue);
    var cumulative = 0.0;
    final output = <AbcClassifiedItem>[];
    for (var i = 0; i < sorted.length; i++) {
      final item = sorted[i];
      final prevShare = total <= 0 ? 0.0 : cumulative / total;
      cumulative += item.annualValue;
      final tier = total <= 0
          ? 'C'
          : (i == 0 || prevShare < aThreshold)
          ? 'A'
          : prevShare < bThreshold
          ? 'B'
          : 'C';
      output.add(
        AbcClassifiedItem(
          id: item.id,
          annualValue: item.annualValue,
          tier: tier,
        ),
      );
    }
    return output;
  }

  /// Weighted Average Cost (WAC) across stock [batches] (`{quantity, unitCost}`).
  ///
  /// Throws [ArgumentError] when any `quantity` or `unitCost` is non-finite or
  /// negative, instead of silently skipping the row.
  static double weightedAverageCost(List<Map<String, double>> batches) {
    var totalQty = 0.0;
    var totalValue = 0.0;
    for (final batch in batches) {
      final qty = batch['quantity'] ?? 0;
      final cost = batch['unitCost'] ?? 0;
      if (!qty.isFinite || !cost.isFinite) {
        throw ArgumentError('Batch quantity and unitCost must be finite.');
      }
      if (qty < 0) {
        throw ArgumentError.value(qty, 'quantity', 'Must be >= 0.');
      }
      if (cost < 0) {
        throw ArgumentError.value(cost, 'unitCost', 'Must be >= 0.');
      }
      if (qty > 0) {
        totalQty += qty;
        totalValue += qty * cost;
      }
    }
    return totalQty <= 0 ? 0 : totalValue / totalQty;
  }

  /// ABC classification: sorts items by `annualValue` descending and assigns
  /// `'A'`, `'B'`, or `'C'` without mutating the input maps.
  ///
  /// Uses cumulative share before adding the current item so a single dominant
  /// item exceeding [aThreshold] is still properly classified as `'A'`.
  /// Throws [ArgumentError] when thresholds are out of range or unordered.
  static List<Map<String, dynamic>> abcClassification(
    List<Map<String, dynamic>> items, {
    double aThreshold = 0.7,
    double bThreshold = 0.9,
  }) {
    _validateAbcThresholds(aThreshold, bThreshold);
    if (items.isEmpty) return [];
    final sorted = items.map(Map<String, dynamic>.from).toList()
      ..sort(
        (a, b) => (b['annualValue'] as num).compareTo(a['annualValue'] as num),
      );
    final total = sorted.fold<double>(
      0,
      (s, i) => s + (i['annualValue'] as num).toDouble(),
    );
    var cumulative = 0.0;
    for (var i = 0; i < sorted.length; i++) {
      final item = sorted[i];
      final prevShare = total == 0 ? 0.0 : cumulative / total;
      cumulative += (item['annualValue'] as num).toDouble();
      if (total == 0) {
        item['class'] = 'C';
      } else if (i == 0 || prevShare < aThreshold) {
        item['class'] = 'A';
      } else if (prevShare < bThreshold) {
        item['class'] = 'B';
      } else {
        item['class'] = 'C';
      }
    }
    return sorted;
  }

  /// Validates ABC thresholds: both must lie in `(0, 1]` and `a < b`.
  static void _validateAbcThresholds(double a, double b) {
    if (!a.isFinite || a <= 0 || a > 1) {
      throw ArgumentError.value(a, 'aThreshold', 'Must be in (0, 1].');
    }
    if (!b.isFinite || b <= 0 || b > 1) {
      throw ArgumentError.value(b, 'bThreshold', 'Must be in (0, 1].');
    }
    if (a >= b) {
      throw ArgumentError('aThreshold ($a) must be < bThreshold ($b).');
    }
  }
}
