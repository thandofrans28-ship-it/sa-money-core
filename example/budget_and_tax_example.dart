import 'package:sa_money_core/sa_money_core.dart';

/// End-to-end South African personal finance & SME example demonstrating
/// SARS 2025/2026 PIT + Section 6A medical credits, 50/30/20 budgeting,
/// statutory waterfall payment allocation, and irregular-date XIRR.
void main() {
  // 1. SARS 2025/2026 Annual PIT with 3 medical scheme beneficiaries
  final annualIncome = Money.fromRand(450000);
  final pit = SarsTaxYear20252026.calculateAnnualPit(
    taxableIncome: annualIncome,
    ageYears: 32,
    medicalBeneficiaries: 3,
  );
  final annualNet = annualIncome - pit.netTaxPayable;
  final monthlyNet = annualNet.allocate(List.filled(12, 1)).first;
  print(
    'SARS 2025/2026 Net Tax: ${Zar.format(pit.netTaxPayable)} '
    '(effective ${pit.effectiveRatePercent.toStringAsFixed(2)}%) '
    '| Monthly Take-Home: ${Zar.format(monthlyNet)}',
  );

  // 2. Exact integer-cent 50/30/20 monthly budget + variance reconciliation
  final planned = BudgetAllocator.fiftyThirtyTwenty(monthlyNet);
  final report = BudgetAllocator.reconcile(
    planned: planned,
    actual: {
      'needs': planned['needs']!,
      'wants': planned['wants']! + Money.fromRand(350),
      'savings': planned['savings']!,
    },
  );
  print(
    'Budget Total Planned: ${Zar.format(report.totalPlanned)} '
    '| Over-budget categories: ${report.overBudgetCategories}',
  );

  // 3. Statutory credit waterfall payment allocation (fees -> interest -> principal)
  final alloc = PaymentAllocator.allocate(
    payment: Money.fromRand(1000),
    obligations: [
      Obligation(id: 'principal', balanceDue: Money.fromRand(5000), priority: 1),
      Obligation(id: 'interest', balanceDue: Money.fromRand(420), priority: 2),
      Obligation(id: 'service_fee', balanceDue: Money.fromRand(69), priority: 3),
    ],
    strategy: PaymentAllocationStrategy.highestPriorityFirst,
  );
  print(
    'Waterfall Principal Applied: ${Zar.format(alloc.items.first.applied)} '
    '| Remaining Principal: ${Zar.format(alloc.items.first.balanceAfter)}',
  );

  // 4. Irregular-date Actual/365 XIRR for solar installation payback
  final xirr = CashFlowCalculator.xirr([
    DatedCashFlow(date: DateTime.utc(2026, 1, 15), amount: Money.fromRand(-85000)),
    DatedCashFlow(date: DateTime.utc(2026, 7, 15), amount: Money.fromRand(18500)),
    DatedCashFlow(date: DateTime.utc(2027, 1, 15), amount: Money.fromRand(19200)),
    DatedCashFlow(date: DateTime.utc(2028, 1, 15), amount: Money.fromRand(38000)),
    DatedCashFlow(date: DateTime.utc(2029, 1, 15), amount: Money.fromRand(39500)),
  ]);
  print('Solar Investment Actual/365 XIRR: ${(xirr * 100).toStringAsFixed(2)}%');
}
