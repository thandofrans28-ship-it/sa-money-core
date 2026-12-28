import 'dart:math' as math;

import 'money.dart';

/// A single period entry in an integer-cent loan amortisation schedule.
class AmortisationRow {
  const AmortisationRow({
    required this.period,
    required this.payment,
    required this.principal,
    required this.interest,
    required this.remainingBalance,
  });

  final int period;
  final Money payment;
  final Money principal;
  final Money interest;
  final Money remainingBalance;
}

/// Exact integer-cent interest and penny-perfect loan amortisation utilities.
///
/// Every instalment rounds to exact cents and the final period absorbs any
/// sub-cent residual so `sum(principal) == originalPrincipal` with zero drift.
abstract final class LoanCalculator {
  /// Simple interest: `P * r * years`, rounded half-up to the nearest cent.
  static Money simpleInterest({
    required Money principal,
    required double annualRate,
    required double years,
  }) {
    if (principal.isNegative || annualRate < 0 || years < 0) {
      throw ArgumentError('principal, annualRate, and years must be non-negative');
    }
    return Money((principal.cents * annualRate * years).round());
  }

  /// Compound interest future value: `P * (1 + r/n)^(n*t)`, rounded to cents.
  static Money compoundAmount({
    required Money principal,
    required double annualRate,
    required int periodsPerYear,
    required double years,
  }) {
    if (principal.isNegative || annualRate < 0 || periodsPerYear <= 0 || years < 0) {
      throw ArgumentError('Invalid compound interest parameters');
    }
    final factor = math.pow(1.0 + annualRate / periodsPerYear, periodsPerYear * years);
    return Money((principal.cents * factor).round());
  }

  /// Level monthly amortisation schedule with exact-cent final balance closure.
  static List<AmortisationRow> amortisationSchedule({
    required Money principal,
    required double annualRate,
    required int months,
  }) {
    if (principal.cents <= 0 || annualRate < 0 || months <= 0) {
      throw ArgumentError('principal > 0, annualRate >= 0, months > 0 required');
    }

    final monthlyRate = annualRate / 12.0;
    final int levelPaymentCents;
    if (monthlyRate == 0.0) {
      levelPaymentCents = (principal.cents / months).round();
    } else {
      final factor = math.pow(1.0 + monthlyRate, months).toDouble();
      levelPaymentCents = (principal.cents * (monthlyRate * factor) / (factor - 1.0)).round();
    }

    var balance = principal.cents;
    final rows = <AmortisationRow>[];

    for (var m = 1; m <= months; m++) {
      final interest = (balance * monthlyRate).round();
      final int principalPaid;
      final int payment;
      if (m == months) {
        // Final period absorbs exact remaining balance so sum(principal) == original principal
        principalPaid = balance;
        payment = principalPaid + interest;
      } else {
        payment = levelPaymentCents;
        principalPaid = math.min(balance, math.max(0, payment - interest));
      }
      balance -= principalPaid;
      rows.add(
        AmortisationRow(
          period: m,
          payment: Money(payment),
          principal: Money(principalPaid),
          interest: Money(interest),
          remainingBalance: Money(balance),
        ),
      );
    }

    return rows;
  }
}
