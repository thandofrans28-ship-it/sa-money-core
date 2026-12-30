# `sa_money_core` Integration Guide (Flutter / Dart)

`sa_money_core` is a **zero-dependency**, pure-Dart integer-cent financial arithmetic library built for South African ZAR applications (`Kwota`, `Stokvela`, invoicing, micro-lending, and budgeting).

## Why Integer Cents?
Floating-point `double` arithmetic silently loses cents on VAT, discounts, and multi-way splits. `Money` is a Dart `extension type const Money(int cents)` with zero runtime wrapper overhead.

## Core Modules
1. **`Money` (`lib/src/money.dart`):** Exact integer-cent arithmetic, half-up rounding, `Money.parse` (SA space-group / comma-decimal + machine period-decimal), and penny-perfect `allocate(List<int> weights)`.
2. **`VatBreakdown` (`lib/src/vat.dart`):** SARS-compliant 15% `VatRate.standard()` + custom rates, `TaxTreatment` (`standard`, `zeroRated`, `exempt`), proportional discount apportionment, and SARS s64 `fromInclusive`.
3. **`InvoiceCalculator` (`lib/src/invoice.dart`):** Mixed-VAT line-item invoices, per-line discounts, partial payment reconciliation, and budget variance.
4. **`LoanCalculator` (`lib/src/loan.dart`):** Simple/compound interest and penny-perfect monthly `amortisationSchedule` whose final period absorbs sub-cent residuals so `sum(principal) == originalPrincipal`.
5. **`CashFlowCalculator` (`lib/src/cashflow.dart`):** `effectiveAnnualRate`, `netPresentValue`, safeguarded `internalRateOfReturn`, irregular-date Actual/365 `xnpv()`/`xirr()`, `savingsFutureValue`, and `inflationAdjustedRealValue`.
6. **`Zar` (`lib/src/zar.dart`):** South African currency formatting (`R 1 234,56`) and exact English words (`one rand and one cent`).
7. **`MoneyRounding` (`lib/src/rounding.dart`):** Explicit commercial `halfUp`, banker's `halfEven`, `floor`, and `ceiling` rounding policies with IEEE 754 half-cent epsilon protection.
8. **`SaBusinessDays` (`lib/src/sa_business_days.dart`):** Statutory South African public holidays (Public Holidays Act 36 of 1994, including Sunday-to-Monday observance and computus Easter).
9. **`StokvelLedger` (`lib/src/stokvel.dart`):** Exact-cent proportional year-end stokvel dividend distribution, rotational ROSCA payout schedules, and capped late-contribution penalties.
10. **`PaymentSchedule` (`lib/src/schedule.dart`):** Recurring monthly payment schedules with month-end clamping, exact-cent conservation, and automatic SA business-day roll (`following`/`preceding`).
11. **`BudgetAllocator` & `PaymentAllocator` (`lib/src/budget.dart`, `lib/src/payment_allocation.dart`):** Exact-cent ratio & 50/30/20 budgeting, variance reconciliation, and FIFO / priority-waterfall / pro-rata payment allocation with strict penny conservation.
12. **`SarsTaxYear20252026` & `ProgressiveTaxCalculator` (`lib/src/tax_brackets.dart`):** Official SARS 2025/2026 7-bracket PIT tables, age rebates, thresholds, and Section 6A monthly medical scheme tax credits.

## Quick Start & Benchmarks
See [`example/kwota_stokvela_example.dart`](../example/kwota_stokvela_example.dart), [`example/budget_and_tax_example.dart`](../example/budget_and_tax_example.dart), and [`BENCHMARKS.md`](../BENCHMARKS.md):
```bash
dart run example/kwota_stokvela_example.dart
dart run example/budget_and_tax_example.dart
dart run tool/benchmark.dart
dart test -r expanded
```
