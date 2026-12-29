import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('PaymentSchedule', () {
    test('conserves exact cents across non-divisible monthly instalments and clamps month-end', () {
      // R100.00 / 3 = R33.34, R33.33, R33.33; Jan 31 -> Feb 28 (2026) -> Mar 31
      final sched = PaymentSchedule.monthly(
        totalAmount: Money.fromRand(100),
        instalments: 3,
        firstDate: DateTime.utc(2026, 1, 31),
        convention: BusinessDayConvention.unadjusted,
      );
      expect(sched.length, equals(3));
      expect(sched[1].nominalDate, equals(DateTime.utc(2026, 2, 28)));
      expect(sched[2].nominalDate, equals(DateTime.utc(2026, 3, 31)));
      final sum = sched.fold<Money>(Money.zero, (a, p) => a + p.amount);
      expect(sum, equals(Money.fromRand(100)));
    });

    test('shifts debit dates off SA public holidays and weekends using following convention', () {
      // 2026-08-09 is Women's Day (Sunday) -> observed Monday Aug 10 -> effective Tuesday Aug 11
      final sched = PaymentSchedule.monthly(
        totalAmount: Money.fromRand(3000),
        instalments: 3,
        firstDate: DateTime.utc(2026, 7, 9),
        convention: BusinessDayConvention.following,
      );
      expect(sched[1].nominalDate, equals(DateTime.utc(2026, 8, 9)));
      expect(sched[1].effectiveDate, equals(DateTime.utc(2026, 8, 11)));
      for (final p in sched) {
        expect(SaBusinessDays.isBusinessDay(p.effectiveDate), isTrue);
      }
    });
  });
}
