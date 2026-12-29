import 'money.dart';

/// A single member's standing in a South African stokvel (savings club / ROSCA).
class StokvelMember {
  const StokvelMember({
    required this.id,
    required this.contributed,
  });

  final String id;
  final Money contributed;
}

/// Exact integer-cent rotational payout and proportional year-end dividend
/// calculator for South African stokvels (ROSCA / ASCA savings groups).
///
/// Uses largest-remainder cent allocation so every dividend distribution sums
/// to the exact pool balance with zero lost or invented cents.
abstract final class StokvelLedger {
  /// Distributes [totalPool] (contributions + accrued interest - bank fees)
  /// proportionally to each member's verified contribution.
  static Map<String, Money> distributeDividends({
    required List<StokvelMember> members,
    required Money totalPool,
  }) {
    if (members.isEmpty) {
      throw ArgumentError.value(members, 'members', 'At least one member required');
    }
    final weights = [for (final m in members) m.contributed.cents];
    final shares = totalPool.allocate(weights);
    return {
      for (var i = 0; i < members.length; i++) members[i].id: shares[i],
    };
  }

  /// Generates a rotational payout schedule where each member contributes
  /// [monthlyContribution] per cycle and one member receives the pot each cycle.
  ///
  /// Returns `(cycleIndex, recipientId, potAmount)` records for a full rotation.
  static List<({int cycle, String recipientId, Money pot})> rotationalSchedule({
    required List<String> memberOrder,
    required Money monthlyContribution,
  }) {
    if (memberOrder.isEmpty) {
      throw ArgumentError.value(memberOrder, 'memberOrder', 'Must not be empty');
    }
    if (monthlyContribution.cents <= 0) {
      throw ArgumentError.value(
        monthlyContribution,
        'monthlyContribution',
        'Must be positive',
      );
    }
    final pot = Money(monthlyContribution.cents * memberOrder.length);
    return [
      for (var i = 0; i < memberOrder.length; i++)
        (cycle: i + 1, recipientId: memberOrder[i], pot: pot),
    ];
  }

  /// Computes a capped late-contribution penalty in exact integer cents.
  static Money latePenalty({
    required Money missedAmount,
    required double penaltyPercent,
    Money? maxCap,
  }) {
    if (missedAmount.isNegative || penaltyPercent < 0) {
      throw ArgumentError('missedAmount and penaltyPercent must be non-negative');
    }
    final raw = Money((missedAmount.cents * penaltyPercent / 100.0).round());
    if (maxCap != null && raw > maxCap) {
      return maxCap;
    }
    return raw;
  }
}
