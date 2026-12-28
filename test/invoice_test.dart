import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('InvoiceCalculator', () {
    test('computes mixed standard, zero-rated, and exempt SARS invoice accurately', () {
      final summary = InvoiceCalculator.compute(
        items: [
          InvoiceLineItem(
            description: 'Solar inverter installation (15% VAT)',
            unitPrice: Money.fromRand(10000),
            quantity: 1,
            treatment: TaxTreatment.standard,
          ),
          InvoiceLineItem(
            description: 'Zero-rated export component',
            unitPrice: Money.fromRand(2000),
            quantity: 2,
            treatment: TaxTreatment.zeroRated,
          ),
          InvoiceLineItem(
            description: 'Exempt residential levy',
            unitPrice: Money.fromRand(500),
            quantity: 1,
            treatment: TaxTreatment.exempt,
          ),
        ],
      );

      expect(summary.lineCount, 3);
      expect(summary.exVat.cents, 1450000); // R 14,500.00
      expect(summary.vat.cents, 150000); // 15% of R 10,000 = R 1,500.00
      expect(summary.total.cents, 1600000); // R 16,000.00
      expect(summary.exVat.cents + summary.vat.cents, summary.total.cents);
      expect(summary.isPaidInFull, isFalse);
    });

    test('applies per-line discount and partial payments to exact cent', () {
      final summary = InvoiceCalculator.compute(
        items: [
          InvoiceLineItem(
            description: 'Consulting hours',
            unitPrice: Money.fromRand(1000),
            quantity: 2.5,
            discountFraction: 0.10, // R 2,500 -> R 2,250.00 ex VAT
          ),
        ],
        paymentsApplied: [Money.fromRand(1000), Money.fromRand(1587.50)],
      );

      expect(summary.exVat.cents, 225000);
      expect(summary.vat.cents, 33750); // 15% of R 2,250 = R 337.50
      expect(summary.total.cents, 258750); // R 2,587.50
      expect(summary.balanceDue.cents, 0);
      expect(summary.isPaidInFull, isTrue);
    });

    test('rejects invalid negative quantity or out-of-range discount', () {
      expect(
        () => InvoiceLineItem(description: 'Bad', unitPrice: Money.fromRand(100), quantity: -1).netExVat,
        throwsArgumentError,
      );
      expect(
        () => InvoiceLineItem(description: 'Bad', unitPrice: Money.fromRand(100), discountFraction: 1.5).netExVat,
        throwsArgumentError,
      );
    });

    test('budgetVariance flags over-budget and under-budget accurately', () {
      final over = InvoiceCalculator.budgetVariance(
        planned: Money.fromRand(5000),
        actual: Money.fromRand(5500),
      );
      expect(over.overBudget, isTrue);
      expect(over.variance.cents, 50000);
      expect(over.variancePct, closeTo(10.0, 1e-9));

      final under = InvoiceCalculator.budgetVariance(
        planned: Money.fromRand(5000),
        actual: Money.fromRand(4500),
      );
      expect(under.overBudget, isFalse);
      expect(under.variance.cents, -50000);
    });
  });
}
