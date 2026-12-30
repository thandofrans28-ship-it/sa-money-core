import 'money.dart';

/// Variance breakdown for a single budget category.
class BudgetVariance {
  const BudgetVariance({
    required this.category,
    required this.planned,
    required this.actual,
    required this.remaining,
    required this.utilizationPercent,
  });

  final String category;
  final Money planned;
  final Money actual;

  /// `planned - actual` (negative when overspent).
  final Money remaining;

  /// Percentage of [planned] spent (`double.infinity` when `planned == 0` and
  /// `actual > 0`, or `0.0` when both are zero).
  final double utilizationPercent;

  /// Whether actual spending exceeded the planned allocation.
  bool get isOverBudget => actual.cents > planned.cents;
}

/// Complete planned-vs-actual budget reconciliation report.
class BudgetReport {
  const BudgetReport({
    required this.items,
    required this.totalPlanned,
    required this.totalActual,
    required this.totalRemaining,
  });

  final List<BudgetVariance> items;
  final Money totalPlanned;
  final Money totalActual;
  final Money totalRemaining;

  /// Categories whose actual spending exceeded their planned budget.
  List<String> get overBudgetCategories =>
      items.where((i) => i.isOverBudget).map((i) => i.category).toList();

  /// Whether total actual spend is within total planned budget.
  bool get isWithinTotalBudget => totalActual.cents <= totalPlanned.cents;
}

/// Deterministic integer-cent budget allocation and planned-vs-actual variance
/// engine with exact penny conservation.
abstract final class BudgetAllocator {
  /// Allocate [income] across named categories proportional to [weights] using
  /// largest-remainder cent distribution so allocations sum exactly to [income].
  static Map<String, Money> allocateByRatio({
    required Money income,
    required Map<String, num> weights,
  }) {
    if (income.isNegative) {
      throw ArgumentError.value(income, 'income', 'Must be non-negative');
    }
    if (weights.isEmpty) {
      throw ArgumentError.value(weights, 'weights', 'Must not be empty');
    }
    final keys = weights.keys.toList(growable: false);
    final rawWeights = <int>[];
    for (final key in keys) {
      final w = weights[key]!;
      if (w.isNaN || w.isInfinite || w < 0) {
        throw ArgumentError.value(w, 'weights[$key]', 'Must be finite and >= 0');
      }
      // Scale to fixed micro-units to preserve fractional percentage weights (e.g. 12.5%)
      rawWeights.add((w * 10000).round());
    }
    final sumW = rawWeights.fold<int>(0, (a, b) => a + b);
    if (sumW <= 0) {
      throw ArgumentError.value(weights, 'weights', 'At least one weight must be > 0');
    }

    final parts = income.allocate(rawWeights);
    final result = <String, Money>{};
    for (var i = 0; i < keys.length; i++) {
      result[keys[i]] = parts[i];
    }
    return result;
  }

  /// Classic 50% needs / 30% wants / 20% savings integer-cent budget split.
  static Map<String, Money> fiftyThirtyTwenty(Money income) => allocateByRatio(
        income: income,
        weights: const {'needs': 50, 'wants': 30, 'savings': 20},
      );

  /// Compare [planned] category budgets against [actual] category spend.
  ///
  /// Categories present only in [actual] are included as unbudgeted spend
  /// (`planned = Money.zero`).
  static BudgetReport reconcile({
    required Map<String, Money> planned,
    required Map<String, Money> actual,
  }) {
    final orderedKeys = <String>[
      ...planned.keys,
      ...actual.keys.where((k) => !planned.containsKey(k)),
    ];

    final items = <BudgetVariance>[];
    var totalPlannedCents = 0;
    var totalActualCents = 0;

    for (final key in orderedKeys) {
      final p = planned[key] ?? Money.zero;
      final a = actual[key] ?? Money.zero;
      if (p.isNegative) {
        throw ArgumentError.value(p, 'planned[$key]', 'Must be non-negative');
      }
      if (a.isNegative) {
        throw ArgumentError.value(a, 'actual[$key]', 'Must be non-negative');
      }
      final rem = Money(p.cents - a.cents);
      final util = p.cents == 0
          ? (a.cents == 0 ? 0.0 : double.infinity)
          : (a.cents / p.cents) * 100.0;
      items.add(
        BudgetVariance(
          category: key,
          planned: p,
          actual: a,
          remaining: rem,
          utilizationPercent: util,
        ),
      );
      totalPlannedCents += p.cents;
      totalActualCents += a.cents;
    }

    return BudgetReport(
      items: items,
      totalPlanned: Money(totalPlannedCents),
      totalActual: Money(totalActualCents),
      totalRemaining: Money(totalPlannedCents - totalActualCents),
    );
  }
}
