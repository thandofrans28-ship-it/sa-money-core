import 'money.dart';

/// Strategy for distributing a lump-sum payment across multiple open balances.
enum PaymentAllocationStrategy {
  /// Apply sequentially in caller order (e.g. oldest invoice first).
  fifo,

  /// Distribute pro-rata by open balance using exact largest-remainder cents,
  /// never overpaying any single obligation.
  proportional,

  /// Apply to higher-[Obligation.priority] items first (descending priority,
  /// tie-broken by original order) — e.g. statutory fees -> interest -> principal.
  highestPriorityFirst,
}

/// An open invoice, fee, interest, or principal balance eligible for payment.
class Obligation {
  const Obligation({
    required this.id,
    required this.balanceDue,
    this.priority = 0,
  });

  final String id;
  final Money balanceDue;

  /// Higher values are settled first under
  /// [PaymentAllocationStrategy.highestPriorityFirst].
  final int priority;
}

/// Applied payment and residual balance for one [Obligation].
class PaymentAllocationItem {
  const PaymentAllocationItem({
    required this.id,
    required this.balanceBefore,
    required this.applied,
    required this.balanceAfter,
  });

  final String id;
  final Money balanceBefore;
  final Money applied;
  final Money balanceAfter;

  bool get isSettled => balanceAfter.cents == 0;
}

/// Result of allocating a [payment] across a list of [Obligation]s.
///
/// Conservation invariant: `totalApplied + unallocatedRemainder == payment`.
class PaymentAllocationResult {
  const PaymentAllocationResult({
    required this.payment,
    required this.items,
    required this.totalApplied,
    required this.unallocatedRemainder,
  });

  final Money payment;
  final List<PaymentAllocationItem> items;
  final Money totalApplied;
  final Money unallocatedRemainder;
}

/// Exact integer-cent payment allocation engine for invoices, debit orders,
/// and statutory credit waterfalls (e.g. fees -> interest -> principal).
abstract final class PaymentAllocator {
  /// Allocate [payment] across [obligations] using [strategy].
  static PaymentAllocationResult allocate({
    required Money payment,
    required List<Obligation> obligations,
    PaymentAllocationStrategy strategy = PaymentAllocationStrategy.fifo,
  }) {
    if (payment.isNegative) {
      throw ArgumentError.value(payment, 'payment', 'Must be non-negative');
    }
    for (var i = 0; i < obligations.length; i++) {
      if (obligations[i].balanceDue.isNegative) {
        throw ArgumentError.value(
          obligations[i].balanceDue,
          'obligations[$i].balanceDue',
          'Must be non-negative',
        );
      }
    }

    if (obligations.isEmpty) {
      return PaymentAllocationResult(
        payment: payment,
        items: const [],
        totalApplied: Money.zero,
        unallocatedRemainder: payment,
      );
    }

    final appliedCents = List<int>.filled(obligations.length, 0);
    var remaining = payment.cents;

    switch (strategy) {
      case PaymentAllocationStrategy.fifo:
        for (var i = 0; i < obligations.length && remaining > 0; i++) {
          final due = obligations[i].balanceDue.cents;
          final pay = remaining < due ? remaining : due;
          appliedCents[i] = pay;
          remaining -= pay;
        }
      case PaymentAllocationStrategy.highestPriorityFirst:
        final order = List<int>.generate(obligations.length, (i) => i)
          ..sort((a, b) {
            final cmp = obligations[b].priority.compareTo(obligations[a].priority);
            return cmp != 0 ? cmp : a.compareTo(b);
          });
        for (final idx in order) {
          if (remaining <= 0) break;
          final due = obligations[idx].balanceDue.cents;
          final pay = remaining < due ? remaining : due;
          appliedCents[idx] = pay;
          remaining -= pay;
        }
      case PaymentAllocationStrategy.proportional:
        final totalDue = obligations.fold<int>(
          0,
          (sum, o) => sum + o.balanceDue.cents,
        );
        if (totalDue > 0 && remaining > 0) {
          if (remaining >= totalDue) {
            for (var i = 0; i < obligations.length; i++) {
              appliedCents[i] = obligations[i].balanceDue.cents;
            }
            remaining -= totalDue;
          } else {
            final weights = obligations.map((o) => o.balanceDue.cents).toList();
            final shares = Money(remaining).allocate(weights);
            var allocatedSum = 0;
            for (var i = 0; i < obligations.length; i++) {
              final due = obligations[i].balanceDue.cents;
              final capped = shares[i].cents > due ? due : shares[i].cents;
              appliedCents[i] = capped;
              allocatedSum += capped;
            }
            // Redistribute any rare cap overflow deterministically across open balances
            var leftover = remaining - allocatedSum;
            for (var i = 0; i < obligations.length && leftover > 0; i++) {
              final room = obligations[i].balanceDue.cents - appliedCents[i];
              if (room > 0) {
                final add = leftover < room ? leftover : room;
                appliedCents[i] += add;
                leftover -= add;
              }
            }
            remaining = leftover;
          }
        }
    }

    final items = <PaymentAllocationItem>[];
    var totalAppliedCents = 0;
    for (var i = 0; i < obligations.length; i++) {
      final before = obligations[i].balanceDue.cents;
      final app = appliedCents[i];
      totalAppliedCents += app;
      items.add(
        PaymentAllocationItem(
          id: obligations[i].id,
          balanceBefore: Money(before),
          applied: Money(app),
          balanceAfter: Money(before - app),
        ),
      );
    }

    return PaymentAllocationResult(
      payment: payment,
      items: items,
      totalApplied: Money(totalAppliedCents),
      unallocatedRemainder: Money(remaining),
    );
  }
}
