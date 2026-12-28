import 'package:sa_money_core/sa_money_core.dart';

/// Reproducible integration example for Kwota (SARS invoicing) and Stokvela (group savings).
void main() {
  // 1. Kwota: Mixed standard-rated & zero-rated SARS invoice
  final invoice = InvoiceCalculator.compute(
    items: [
      InvoiceLineItem(
        description: '5 kVA Hybrid Inverter + Installation',
        unitPrice: Money.fromRand(28500),
        quantity: 1,
        treatment: TaxTreatment.standard,
      ),
      InvoiceLineItem(
        description: 'Zero-rated export documentation',
        unitPrice: Money.fromRand(1200),
        quantity: 1,
        treatment: TaxTreatment.zeroRated,
      ),
    ],
    paymentsApplied: [Money.fromRand(15000)],
  );
  print('Kwota Invoice Total: ${Zar.format(invoice.total)} | Balance Due: ${Zar.format(invoice.balanceDue)}');

  // 2. Stokvela: 12-month group savings projection + penny-perfect split
  final fund = CashFlowCalculator.savingsFutureValue(
    principal: Money.fromRand(10000),
    monthlyContribution: Money.fromRand(5000),
    annualRate: 0.085,
    months: 12,
  );
  final shares = fund.allocate([1, 1, 1, 1, 1, 1, 1, 1, 1, 1]);
  print('Stokvela 12m Fund: ${Zar.format(fund)} | Member #1 Share: ${Zar.format(shares.first)}');
}
