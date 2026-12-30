# Changelog

All notable changes to `sa_money_core` are documented in this file.

## 1.0.0 — 2026-12-29
- **Core Money (`Money`):** Zero-dependency `extension type const Money(int cents)` with exact arithmetic, SA/machine parsing, and penny-perfect largest-remainder `allocate()`.
- **SARS VAT & Invoicing (`VatBreakdown`, `InvoiceCalculator`):** Configurable `VatRate.standard()` (15%) & custom rates, `TaxTreatment` (`standard`, `zeroRated`, `exempt`), proportional discount apportionment, and SARS VAT Act s64 `fromInclusive()`.
- **Loans & Cash Flow (`LoanCalculator`, `CashFlowCalculator`, `DatedCashFlow`):** Exact-cent monthly amortisation schedules with guaranteed zero final balance, EAR, NPV, safeguarded IRR, irregular-date Actual/365 `xnpv()` & `xirr()`, savings projections, and CPI real-value deflation.
- **SARS 2025/2026 Tax Reference (`ProgressiveTaxCalculator`, `SarsTaxYear20252026`):** Parameterized progressive marginal tax engine plus official SARS 2025/2026 (1 March 2025 – 28 February 2026) 7-bracket PIT tables, primary/secondary/tertiary age rebates, and Section 6A medical scheme fees tax credits.
- **Rounding & South African Calendar (`MoneyRounding`, `SaBusinessDays`):** Explicit `halfUp`, `halfEven`, `floor`, and `ceiling` policies with IEEE 754 epsilon protection, plus SA Public Holidays Act 36 of 1994 (including Sunday-to-Monday observance and Easter computus).
- **Stokvel & Recurring Schedules (`StokvelLedger`, `PaymentSchedule`):** Proportional year-end stokvel dividend distribution, rotational ROSCA payout schedules, capped late penalties, and business-day-adjusted monthly debit schedules.
- **Budgeting & Payment Allocation (`BudgetAllocator`, `PaymentAllocator`):** Largest-remainder ratio & 50/30/20 budgets, planned-vs-actual variance reporting, and FIFO / statutory priority waterfall / proportional pro-rata payment allocation with exact cent conservation.
- **Supply Chain & Quality:** 109+ Dart unit and property-based invariant tests, zero runtime dependencies, MIT license, `SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, Dependabot, and least-privilege GitHub Actions CI.
