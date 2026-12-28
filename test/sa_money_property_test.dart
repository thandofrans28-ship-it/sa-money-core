import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('Large integer & Dart web JS-safe precision bounds', () {
    test('handles R100 billion (10^13 cents) cleanly below JS 2^53-1 limit', () {
      const hundredBillion = Money(10000000000000); // R100,000,000,000.00
      expect(hundredBillion.cents < 9007199254740991, isTrue);
      expect(Zar.format(hundredBillion, groupSeparator: ' '), 'R100 000 000 000,00');
      expect(Money.parse(Zar.format(hundredBillion)), hundredBillion);
    });
  });

  group('Negative amounts, refunds & credit-note VAT symmetry', () {
    test('full refund credit note cancels original VAT breakdown to zero', () {
      final orig = VatBreakdown.compute(
        lines: [
          (lineTotal: Money.fromRand(1250.50), treatment: TaxTreatment.standard),
          (lineTotal: Money.fromRand(400.00), treatment: TaxTreatment.zeroRated),
        ],
        discountPercent: 5,
        rate: const VatRate.standard(),
      );
      final refund = VatBreakdown.compute(
        lines: [
          (lineTotal: -Money.fromRand(1250.50), treatment: TaxTreatment.standard),
          (lineTotal: -Money.fromRand(400.00), treatment: TaxTreatment.zeroRated),
        ],
        discountPercent: 5,
        rate: const VatRate.standard(),
      );
      expect(orig.subtotal + refund.subtotal, Money.zero);
      expect(orig.discount + refund.discount, Money.zero);
      expect(orig.vat + refund.vat, Money.zero);
      expect(orig.total + refund.total, Money.zero);
    });
  });

  group('Format <-> Parse round-trip & 12-month installment schedules', () {
    test('Zar.format -> Money.parse round-trips exactly across 200 amounts', () {
      for (var c = -100000; c <= 100000; c += 1003) {
        final m = Money(c);
        final formatted = Zar.format(m);
        expect(Money.parse(formatted), m);
      }
    });

    test('12-month equal installment allocation preserves exact total', () {
      final loan = Money.fromRand(241500.00);
      final schedule = loan.allocate(List<int>.filled(12, 1));
      expect(schedule.length, 12);
      expect(schedule.fold(Money.zero, (a, b) => a + b), loan);
    });
  });
}
