import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('Property-based monetary & statutory invariants', () {
    test('Money addition is commutative and associative across 50 deterministic triples', () {
      for (var i = 1; i <= 50; i++) {
        final a = Money(i * 137 - 500);
        final b = Money(i * 251 + 19);
        final c = Money(i * 89 - 1000);
        expect(a + b, equals(b + a));
        expect((a + b) + c, equals(a + (b + c)));
        expect((a + b) - b, equals(a));
        expect(a + (-a), equals(Money.zero));
      }
    });

    test('Money.allocate conserves exact cents across prime denominators (1..1000 cents)', () {
      const weightSets = [
        [1, 1, 1],
        [1, 2, 3, 4],
        [7, 11, 13],
        [1, 1, 1, 1, 1, 1, 1],
        [50, 30, 15, 5],
        [1, 0, 2],
      ];
      for (final cents in [0, 1, 2, 7, 100, 333, 999, 10000, -100, -777]) {
        final total = Money(cents);
        for (final w in weightSets) {
          final shares = total.allocate(w);
          expect(shares.length, equals(w.length));
          final sum = shares.fold<Money>(Money.zero, (acc, m) => acc + m);
          expect(sum, equals(total), reason: 'Conservation failed for $cents with weights $w');
        }
      }
    });

    test('SARS VAT s64 fromInclusive preserves subtotal + vat == total for 100 amounts', () {
      for (var cents = 0; cents <= 10000; cents += 101) {
        final total = Money(cents);
        final b = VatBreakdown.fromInclusive(total: total);
        expect(b.subtotal + b.vat, equals(total));
        expect(b.total, equals(total));
        expect(b.discount, equals(Money.zero));
        expect(b.vat.cents, greaterThanOrEqualTo(0));
      }
    });

    test('LoanCalculator amortisation closes to exact R0.00 across 15 rate/term combinations', () {
      final rates = [0.0, 0.05, 0.1125, 0.18, 0.24];
      final terms = [6, 12, 36];
      final principal = Money.fromRand(100000);
      for (final r in rates) {
        for (final m in terms) {
          final sched = LoanCalculator.amortisationSchedule(
            principal: principal,
            annualRate: r,
            months: m,
          );
          expect(sched.length, equals(m));
          expect(sched.last.remainingBalance, equals(Money.zero));
          final principalPaid = sched.fold<Money>(
            Money.zero,
            (acc, row) => acc + row.principal,
          );
          expect(principalPaid, equals(principal));
          for (final row in sched) {
            expect(row.principal + row.interest, equals(row.payment));
          }
        }
      }
    });

    test('MoneyRounding floor <= halfEven/halfUp <= ceiling for 40 fractional amounts', () {
      for (var i = -20; i <= 20; i++) {
        final rand = i * 0.003 + 0.005;
        final fl = MoneyRounding.fromRand(rand, mode: FinancialRoundingMode.floor);
        final ce = MoneyRounding.fromRand(rand, mode: FinancialRoundingMode.ceiling);
        final hu = MoneyRounding.fromRand(rand, mode: FinancialRoundingMode.halfUp);
        final he = MoneyRounding.fromRand(rand, mode: FinancialRoundingMode.halfEven);
        expect(fl <= hu, isTrue);
        expect(hu <= ce, isTrue);
        expect(fl <= he, isTrue);
        expect(he <= ce, isTrue);
      }
    });

    test('SaBusinessDays nextBusinessDay and previousBusinessDay always land on business days (2025-2027)', () {
      for (var year = 2025; year <= 2027; year++) {
        final holidays = SaBusinessDays.publicHolidays(year);
        expect(holidays.length, greaterThanOrEqualTo(12));
        for (final h in holidays) {
          expect(SaBusinessDays.isBusinessDay(h), isFalse);
          final next = SaBusinessDays.nextBusinessDay(h);
          final prev = SaBusinessDays.previousBusinessDay(h);
          expect(SaBusinessDays.isBusinessDay(next), isTrue);
          expect(SaBusinessDays.isBusinessDay(prev), isTrue);
          expect(next.isAfter(h), isTrue);
          expect(prev.isBefore(h), isTrue);
        }
      }
    });
  });
}
