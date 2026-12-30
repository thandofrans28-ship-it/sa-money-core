# sa_money_core

Zero-dependency pure-Dart South African integer-cent monetary arithmetic, SARS VAT, loan amortisation, cash-flow analysis, South African public-holiday business days, stokvel ledgers, recurring schedules, deterministic FX snapshots, and progressive tax brackets.

## Why Integer Cents?

Floating-point `double` arithmetic silently loses cents on VAT, discounts, and multi-way splits. `sa_money_core` represents money as `extension type const Money(int cents)` with zero runtime wrapper overhead.

## Core Modules

- **`Money`** — exact integer-cent arithmetic, SA & machine string parsing (`R1 234,56`, `1234.56`), and penny-perfect largest-remainder `allocate()`.
- **`VatBreakdown` & `InvoiceCalculator`** — SARS 15% standard & custom VAT rates, `TaxTreatment` (`standard`, `zeroRated`, `exempt`), proportional discount apportionment, and SARS VAT Act s64 `fromInclusive()`.
- **`LoanCalculator` & `CashFlowCalculator`** — exact-cent monthly amortisation schedules with guaranteed R0.00 final balance closure, EAR, NPV, safeguarded IRR, irregular-date `xnpv()`/`xirr()` (Actual/365), savings projections, and CPI real-value deflation.
- **`MoneyRounding`** — explicit `halfUp`, `halfEven`, `floor`, and `ceiling` policies with IEEE 754 half-cent epsilon protection.
- **`SaBusinessDays` & `PaymentSchedule`** — statutory South African public holidays (Public Holidays Act 36 of 1994, Sunday-to-Monday observance, Easter computus) and business-day-adjusted monthly debit schedules.
- **`StokvelLedger`** — exact-cent proportional year-end stokvel dividend distribution, rotational ROSCA schedules, and capped penalties.
- **`BudgetAllocator` & `PaymentAllocator`** — exact-cent ratio & 50/30/20 budgeting, planned-vs-actual variance reconciliation, and FIFO / priority-waterfall / pro-rata payment allocation with strict penny conservation.
- **`FxRate`, `ProgressiveTaxCalculator` & `SarsTaxYear20252026`** — deterministic offline FX snapshots with basis-point spreads, parameterized progressive tax-bracket calculations, and official SARS 2025/2026 PIT statutory brackets, age rebates, and Section 6A medical scheme tax credits.
- **`Zar`** — South African currency formatting (`R 1 234,56`) and exact English words.

## Quick Start

```dart
import 'package:sa_money_core/sa_money_core.dart';

void main() {
  final invoice = VatBreakdown.compute(
    lines: [
      (lineTotal: Money.fromRand(1000.00), treatment: TaxTreatment.standard),
      (lineTotal: Money.fromRand(250.00), treatment: TaxTreatment.zeroRated),
    ],
    discountPercent: 0.0,
    rate: const VatRate.standard(),
  );
  print(Zar.format(invoice.total)); // R1 400,00
}
```

See [example/kwota_stokvela_example.dart](example/kwota_stokvela_example.dart), [doc/TUTORIAL_SA_FINTECH.md](doc/TUTORIAL_SA_FINTECH.md), [doc/INTEGRATION_GUIDE.md](doc/INTEGRATION_GUIDE.md), and [BENCHMARKS.md](BENCHMARKS.md).

## Disclaimer

`sa_money_core` is an educational and developer utility library for deterministic financial arithmetic. It does not constitute regulated financial, legal, or tax advice.
