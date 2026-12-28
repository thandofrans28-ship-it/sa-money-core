import 'money.dart';
import 'vat.dart';

/// A single line item on a South African SARS-compliant tax invoice.
class InvoiceLineItem {
  const InvoiceLineItem({
    required this.description,
    required this.unitPrice,
    this.quantity = 1.0,
    this.discountFraction = 0.0,
    this.treatment = TaxTreatment.standard,
  });

  final String description;
  final Money unitPrice;
  final double quantity;
  final double discountFraction;
  final TaxTreatment treatment;

  /// Net ex-VAT line total in exact integer cents after quantity and discount.
  Money get netExVat {
    if (quantity < 0) {
      throw ArgumentError.value(quantity, 'quantity', 'Cannot be negative');
    }
    if (discountFraction < 0.0 || discountFraction > 1.0) {
      throw ArgumentError.value(discountFraction, 'discountFraction', 'Must be in [0.0, 1.0]');
    }
    final gross = unitPrice * quantity;
    return gross * (1.0 - discountFraction);
  }
}

/// Complete invoice totals with exact-cent conservation: `netExVat + vat == total`.
class InvoiceSummary {
  const InvoiceSummary({
    required this.lineCount,
    required this.breakdown,
    required this.balanceDue,
  });

  final int lineCount;
  final VatBreakdown breakdown;
  final Money balanceDue;

  Money get subtotal => breakdown.subtotal;
  Money get discount => breakdown.discount;
  Money get exVat => breakdown.subtotal - breakdown.discount;
  Money get vat => breakdown.vat;
  Money get total => breakdown.total;
  bool get isPaidInFull => balanceDue.cents <= 0;
}

/// Invoice & budget-variance calculation engine built on `Money` and `VatBreakdown`.
abstract final class InvoiceCalculator {
  /// Compute SARS-compliant invoice totals across mixed VAT-treatment line items.
  static InvoiceSummary compute({
    required List<InvoiceLineItem> items,
    VatRate rate = const VatRate.standard(),
    double invoiceDiscountPercent = 0.0,
    List<Money> paymentsApplied = const [],
  }) {
    final vatLines = items
        .map<VatLine>((item) => (lineTotal: item.netExVat, treatment: item.treatment))
        .toList(growable: false);
    final breakdown = VatBreakdown.compute(
      lines: vatLines,
      discountPercent: invoiceDiscountPercent,
      rate: rate,
    );
    final paid = paymentsApplied.fold<Money>(Money.zero, (a, b) => a + b);
    final due = breakdown.total - paid;
    return InvoiceSummary(
      lineCount: items.length,
      breakdown: breakdown,
      balanceDue: due,
    );
  }

  /// Budget variance (`actual - planned`) and percentage variance.
  static ({Money variance, double variancePct, bool overBudget}) budgetVariance({
    required Money planned,
    required Money actual,
  }) {
    final diff = actual - planned;
    final pct = planned.cents == 0 ? 0.0 : (diff.cents / planned.cents) * 100.0;
    return (variance: diff, variancePct: pct, overBudget: diff.cents > 0);
  }
}
