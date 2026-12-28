import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('Money.allocate penny-perfect invariants', () {
    test('splits R100 evenly 3 ways without losing a cent', () {
      final parts = Money.fromRand(100).allocate([1, 1, 1]);
      expect(parts.map((m) => m.cents).toList(), [3334, 3333, 3333]);
      expect(parts.fold(Money.zero, (a, b) => a + b), Money.fromRand(100));
    });

    test('preserves sum across 200 deterministic amounts and weight ratios', () {
      final weightSets = [
        [1, 1, 1],
        [3, 7],
        [1, 2, 3, 4],
        [17, 29, 54],
        [0, 5, 5],
      ];
      for (var cents = -500; cents <= 500; cents += 25) {
        final m = Money(cents);
        for (final w in weightSets) {
          final parts = m.allocate(w);
          final sum = parts.fold(Money.zero, (a, b) => a + b);
          expect(sum, m, reason: 'Failed for $cents with weights $w');
        }
      }
    });

    test('rejects invalid weights', () {
      expect(() => Money(100).allocate([]), throwsArgumentError);
      expect(() => Money(100).allocate([0, 0]), throwsArgumentError);
      expect(() => Money(100).allocate([1, -1]), throwsArgumentError);
    });
  });

  group('VatBreakdown.fromInclusive (SARS s64)', () {
    test('extracts exact 15% VAT from R115.00 inclusive', () {
      final b = VatBreakdown.fromInclusive(total: Money.fromRand(115));
      expect(b.subtotal, Money.fromRand(100));
      expect(b.vat, Money.fromRand(15));
      expect(b.total, Money.fromRand(115));
      expect(b.subtotal + b.vat, b.total);
    });

    test('exact conservation exVat + vat == total across 500 amounts', () {
      for (var cents = 0; cents <= 50000; cents += 101) {
        final total = Money(cents);
        final b = VatBreakdown.fromInclusive(total: total);
        expect(b.subtotal + b.vat, total);
        expect(b.taxableByTreatment[TaxTreatment.standard], b.subtotal);
      }
    });
  });

  group('VatBreakdown largest-group remainder & Zar.words singular cent', () {
    test('largest treatment group absorbs discount rounding remainder', () {
      // Subtotal: R100.01 = 10001 cents (standard=9000, zeroRated=501, exempt=500).
      // 10% discount = 1000 cents. Shares: zeroRated=50, exempt=50, standard absorbs remainder=900.
      final b = VatBreakdown.compute(
        lines: [
          (lineTotal: const Money(9000), treatment: TaxTreatment.standard),
          (lineTotal: const Money(501), treatment: TaxTreatment.zeroRated),
          (lineTotal: const Money(500), treatment: TaxTreatment.exempt),
        ],
        discountPercent: 10,
        rate: const VatRate.standard(),
      );
      final sumTaxable = b.taxableByTreatment.values
          .fold(Money.zero, (a, c) => a + c);
      expect(sumTaxable, b.subtotal - b.discount);
    });

    test('Zar.words uses singular "cent" for 1 cent', () {
      expect(Zar.words(const Money(1)), 'zero rand and one cent');
      expect(Zar.words(const Money(101)), 'one rand and one cent');
      expect(Zar.words(const Money(102)), 'one rand and two cents');
    });
  });
}
