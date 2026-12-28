import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('LoanCalculator', () {
    test('simpleInterest computes exact cents', () {
      final interest = LoanCalculator.simpleInterest(
        principal: Money.fromRand(10000),
        annualRate: 0.115,
        years: 2,
      );
      expect(interest.cents, 230000); // R 2,300.00
    });

    test('compoundAmount computes monthly compounding accurately', () {
      final amount = LoanCalculator.compoundAmount(
        principal: Money.fromRand(10000),
        annualRate: 0.12,
        periodsPerYear: 12,
        years: 1,
      );
      // 10000 * (1.01)^12 = 11268.2503... -> 1126825 cents
      expect(amount.cents, 1126825);
    });

    test('amortisationSchedule closes balance to exact zero cent', () {
      final principal = Money.fromRand(150000); // R 150,000.00 SA vehicle/solar loan
      final schedule = LoanCalculator.amortisationSchedule(
        principal: principal,
        annualRate: 0.1175,
        months: 60,
      );
      expect(schedule.length, 60);
      expect(schedule.last.remainingBalance.cents, 0);

      final sumPrincipal = schedule.fold<int>(0, (acc, r) => acc + r.principal.cents);
      expect(sumPrincipal, principal.cents);

      for (final row in schedule) {
        expect(row.payment.cents, row.principal.cents + row.interest.cents);
        expect(row.remainingBalance.cents, greaterThanOrEqualTo(0));
      }
    });

    test('zero-interest amortisation splits principal with zero cent loss', () {
      final principal = const Money(10000); // R 100.00 over 3 months
      final schedule = LoanCalculator.amortisationSchedule(
        principal: principal,
        annualRate: 0.0,
        months: 3,
      );
      expect(schedule.last.remainingBalance.cents, 0);
      final sumPrincipal = schedule.fold<int>(0, (acc, r) => acc + r.principal.cents);
      expect(sumPrincipal, 10000);
    });
  });
}
