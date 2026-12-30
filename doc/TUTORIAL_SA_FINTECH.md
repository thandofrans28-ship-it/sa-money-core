# Tutorial: Exact-Cent South African FinTech Workflows with `sa_money_core`

This hands-on tutorial walks through five real-world South African financial calculation patterns using `sa_money_core`'s zero-dependency `extension type const Money(int cents)`. Every calculation conserves cents exactly with zero IEEE 754 floating-point drift.

> **Disclaimer:** `sa_money_core` is a deterministic developer utility library. It does not constitute regulated financial, legal, or tax advice. Always verify statutory tables against current official SARS publications for the active tax year.

---

## 1. Mixed-Treatment SARS 15% VAT Invoicing with Proportional Discount

Under South African VAT rules, a single invoice can mix **standard-rated (15%)**, **zero-rated (0%)**, and **exempt** line items. When an overall percentage discount applies to the invoice, `VatBreakdown.compute` apportions the discount across tax categories using largest-remainder exact-cent allocation so `netSubtotal + vat == total` to the cent.

```dart
import 'package:sa_money_core/sa_money_core.dart';

void invoiceExample() {
  final breakdown = VatBreakdown.compute(
    lines: [
      (lineTotal: Money.fromRand(1250.50), treatment: TaxTreatment.standard),
      (lineTotal: Money.fromRand(399.99), treatment: TaxTreatment.standard),
      (lineTotal: Money.fromRand(185.00), treatment: TaxTreatment.zeroRated),
      (lineTotal: Money.fromRand(450.00), treatment: TaxTreatment.exempt),
    ],
    discountPercent: 5.0,
    rate: const VatRate.standard(), // 15%
  );

  print('Subtotal: ${Zar.format(breakdown.subtotal)}');
  print('Discount: ${Zar.format(breakdown.discount)}');
  print('VAT (15%): ${Zar.format(breakdown.vat)}');
  print('Total:    ${Zar.format(breakdown.total)}'); // R2 406,42
}
```

---

## 2. SARS 2025/2026 Personal Income Tax (PIT) + Section 6A Medical Credits

`SarsTaxYear20252026` encodes the statutory brackets, age rebates (primary / secondary 65+ / tertiary 75+), and Section 6A monthly medical scheme tax credits for the assessment year **1 March 2025 – 28 February 2026**.

```dart
import 'package:sa_money_core/sa_money_core.dart';

void pitExample() {
  final result = SarsTaxYear20252026.calculateAnnualPit(
    taxableIncome: Money.fromRand(650000),
    ageYears: 35,
    medicalBeneficiaries: 3, // main member + 1st dependant + 1 additional
    medicalMonths: 12,
  );

  print('Gross tax:      ${Zar.format(result.grossTax)}');
  print('Rebate + s6A:   ${Zar.format(result.rebateApplied)}');
  print('Net annual PIT: ${Zar.format(result.netTaxPayable)}'); // R141 944,00
  print('Marginal rate:  ${result.marginalRatePercent.toStringAsFixed(1)}%');
  print('Effective rate: ${result.effectiveRatePercent.toStringAsFixed(2)}%');
}
```

---

## 3. Penny-Perfect 50/30/20 Household Budgeting & Variance Reconciliation

`BudgetAllocator.fiftyThirtyTwenty` splits net monthly income using largest-remainder allocation so every cent is accounted for (`needs + wants + savings == netIncome`), and `BudgetAllocator.reconcile` detects both over-budget and unbudgeted categories.

```dart
import 'package:sa_money_core/sa_money_core.dart';

void budgetExample() {
  final planned = BudgetAllocator.fiftyThirtyTwenty(Money.fromRand(28500));
  final report = BudgetAllocator.reconcile(
    planned: planned,
    actual: {
      'needs': Money.fromRand(14800),
      'wants': Money.fromRand(7900),
      'savings': Money.fromRand(5800),
      'emergency_car_repair': Money.fromRand(1200), // unbudgeted category
    },
  );

  print('Over-budget categories: ${report.overBudgetCategories}');
  print('Total remaining:        ${Zar.format(report.totalRemaining)}');
}
```

---

## 4. Statutory Credit Waterfall Payment Allocation

When a borrower makes a partial payment against multiple open balances (insurance, service fees, interest, principal), `PaymentAllocator.allocate` settles obligations strictly in priority order while guaranteeing the conservation invariant `totalApplied + unallocatedRemainder == payment`.

```dart
import 'package:sa_money_core/sa_money_core.dart';

void waterfallExample() {
  final allocation = PaymentAllocator.allocate(
    payment: Money.fromRand(1000),
    strategy: PaymentAllocationStrategy.highestPriorityFirst,
    obligations: const [
      Obligation(id: 'principal', balanceDue: Money(500000), priority: 1),
      Obligation(id: 'interest', balanceDue: Money(42000), priority: 2),
      Obligation(id: 'service_fee', balanceDue: Money(6900), priority: 3),
      Obligation(id: 'credit_life', balanceDue: Money(14500), priority: 4),
    ],
  );

  for (final item in allocation.items) {
    print('${item.id}: applied ${Zar.format(item.applied)}, '
        'remaining ${Zar.format(item.balanceAfter)}');
  }
  assert(
    allocation.totalApplied.cents + allocation.unallocatedRemainder.cents ==
        allocation.payment.cents,
  );
}
```

---

## 5. Exact-Cent 20-Year Home Loan Amortisation & Irregular-Date XIRR

`LoanCalculator.amortisationSchedule` guarantees exact `R0,00` closure on the final instalment without accumulated rounding residue, while `CashFlowCalculator.xirr` solves annualised returns for irregular South African cash-flow dates using Actual/365 day count.

```dart
import 'package:sa_money_core/sa_money_core.dart';

void loanAndXirrExample() {
  final schedule = LoanCalculator.amortisationSchedule(
    principal: Money.fromRand(1500000),
    annualRate: 0.1175, // 11.75% nominal annual
    months: 240,
  );
  print('Instalments: ${schedule.length}, '
      'Final balance: ${Zar.format(schedule.last.remainingBalance)}'); // R0,00

  final rate = CashFlowCalculator.xirr([
    DatedCashFlow(date: DateTime.utc(2025, 1, 15), amount: Money.fromRand(-100000)),
    DatedCashFlow(date: DateTime.utc(2025, 7, 1), amount: Money.fromRand(18000)),
    DatedCashFlow(date: DateTime.utc(2026, 1, 15), amount: Money.fromRand(99000)),
  ]);
  print('Annualised XIRR: ${(rate * 100).toStringAsFixed(2)}%');
}
```

---

## Further Reading

- Run the bundled example directly: `dart run example/kwota_stokvela_example.dart`
- Full Kwota & Stokvela architecture guide: [INTEGRATION_GUIDE.md](INTEGRATION_GUIDE.md)
- Reproducible Dart VM & cross-runtime (Dart vs Python `Decimal`) benchmarks: [../BENCHMARKS.md](../BENCHMARKS.md)
