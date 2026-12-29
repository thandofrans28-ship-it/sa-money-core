import 'money.dart';
import 'sa_business_days.dart';

/// How a scheduled payment date falling on a weekend or South African public
/// holiday is adjusted.
enum BusinessDayConvention {
  /// Leave the calendar date unchanged.
  unadjusted,

  /// Roll forward to the next South African business day.
  following,

  /// Roll backward to the previous South African business day.
  preceding,
}

/// One instalment entry in a recurring South African payment schedule.
class ScheduledPayment {
  const ScheduledPayment({
    required this.index,
    required this.nominalDate,
    required this.effectiveDate,
    required this.amount,
  });

  final int index;
  final DateTime nominalDate;
  final DateTime effectiveDate;
  final Money amount;
}

/// Generates recurring monthly payment schedules with exact-cent total
/// conservation and automatic South African public-holiday adjustment.
abstract final class PaymentSchedule {
  /// Splits [totalAmount] across [instalments] monthly payments starting on
  /// [firstDate], adjusting each debit date according to [convention].
  ///
  /// Uses [Money.allocate] so `sum(payment.amount) == totalAmount` with zero
  /// cent drift even when [totalAmount] is not divisible by [instalments].
  static List<ScheduledPayment> monthly({
    required Money totalAmount,
    required int instalments,
    required DateTime firstDate,
    BusinessDayConvention convention = BusinessDayConvention.following,
  }) {
    if (instalments <= 0) {
      throw ArgumentError.value(instalments, 'instalments', 'Must be positive');
    }
    final weights = List<int>.filled(instalments, 1);
    final amounts = totalAmount.allocate(weights);
    final result = <ScheduledPayment>[];

    for (var i = 0; i < instalments; i++) {
      final nominal = _addMonthsClamped(firstDate, i);
      final effective = switch (convention) {
        BusinessDayConvention.unadjusted => nominal,
        BusinessDayConvention.following =>
          SaBusinessDays.isBusinessDay(nominal)
              ? nominal
              : SaBusinessDays.nextBusinessDay(nominal),
        BusinessDayConvention.preceding =>
          SaBusinessDays.isBusinessDay(nominal)
              ? nominal
              : SaBusinessDays.previousBusinessDay(nominal),
      };
      result.add(ScheduledPayment(
        index: i + 1,
        nominalDate: nominal,
        effectiveDate: effective,
        amount: amounts[i],
      ));
    }
    return result;
  }

  static DateTime _addMonthsClamped(DateTime base, int monthsToAdd) {
    final totalMonths = (base.year * 12 + (base.month - 1)) + monthsToAdd;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final lastDayOfMonth = DateTime.utc(targetYear, targetMonth + 1, 0).day;
    final clampedDay = base.day > lastDayOfMonth ? lastDayOfMonth : base.day;
    return DateTime.utc(targetYear, targetMonth, clampedDay);
  }
}
