import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('CashFlowCalculator', () {
    test('effectiveAnnualRate matches monthly compounding identity', () {
      final ear = CashFlowCalculator.effectiveAnnualRate(
        nominalAnnualRate: 0.12,
        periodsPerYear: 12,
      );
      expect(ear, closeTo(0.12682503, 1e-6));
    });

    test('effectiveAnnualRate equals nominal when compounded annually', () {
      final ear = CashFlowCalculator.effectiveAnnualRate(
        nominalAnnualRate: 0.085,
        periodsPerYear: 1,
      );
      expect(ear, closeTo(0.085, 1e-12));
    });

    test('netPresentValue at 0% discount equals algebraic sum of cash flows', () {
      final flows = [
        Money.fromRand(-100000),
        Money.fromRand(35000),
        Money.fromRand(45000),
        Money.fromRand(50000),
      ];
      final npv = CashFlowCalculator.netPresentValue(cashFlows: flows, discountRate: 0.0);
      expect(npv.cents, 3000000); // R 30,000.00
    });

    test('netPresentValue decreases monotonically as discount rate increases for positive inflows', () {
      final flows = [
        Money.fromRand(-50000),
        Money.fromRand(20000),
        Money.fromRand(20000),
        Money.fromRand(20000),
      ];
      final npv5 = CashFlowCalculator.netPresentValue(cashFlows: flows, discountRate: 0.05);
      final npv10 = CashFlowCalculator.netPresentValue(cashFlows: flows, discountRate: 0.10);
      final npv15 = CashFlowCalculator.netPresentValue(cashFlows: flows, discountRate: 0.15);
      expect(npv5.cents, greaterThan(npv10.cents));
      expect(npv10.cents, greaterThan(npv15.cents));
    });

    test('internalRateOfReturn satisfies NPV(IRR) == 0 within 1 cent', () {
      final flows = [
        Money.fromRand(-100000),
        Money.fromRand(40000),
        Money.fromRand(40000),
        Money.fromRand(40000),
      ];
      final irr = CashFlowCalculator.internalRateOfReturn(flows);
      expect(irr, closeTo(0.09701025, 1e-5));
      final npvAtIrr = CashFlowCalculator.netPresentValue(cashFlows: flows, discountRate: irr);
      expect(npvAtIrr.cents.abs(), lessThanOrEqualTo(1));
    });

    test('internalRateOfReturn rejects all-positive or all-negative cash flows', () {
      expect(
        () => CashFlowCalculator.internalRateOfReturn([Money.fromRand(100), Money.fromRand(200)]),
        throwsArgumentError,
      );
      expect(
        () => CashFlowCalculator.internalRateOfReturn([Money.fromRand(-100), Money.fromRand(-200)]),
        throwsArgumentError,
      );
    });

    test('savingsFutureValue with zero rate equals linear sum', () {
      final fv = CashFlowCalculator.savingsFutureValue(
        principal: Money.fromRand(10000),
        monthlyContribution: Money.fromRand(1500),
        annualRate: 0.0,
        months: 12,
      );
      expect(fv.cents, 2800000); // R 28,000.00
    });

    test('savingsFutureValue compounds principal and monthly deposits', () {
      final fv = CashFlowCalculator.savingsFutureValue(
        principal: Money.fromRand(10000),
        monthlyContribution: Money.fromRand(1000),
        annualRate: 0.12,
        months: 12,
      );
      // 10000*(1.01)^12 + 1000*((1.01^12 - 1)/0.01) = 11268.25 + 12682.50 = 23950.75
      expect(fv.cents, 2395075);
    });

    test('inflationAdjustedRealValue discounts future Rand accurately', () {
      // R 100,000 in 10 years at 5% CPI inflation -> 100000 / 1.05^10 = R 61,391.33
      final realVal = CashFlowCalculator.inflationAdjustedRealValue(
        nominalAmount: Money.fromRand(100000),
        annualInflationRate: 0.05,
        years: 10,
      );
      expect(realVal.cents, 6139133);
    });

    test('xnpv and xirr match regular npv and irr when dates are exactly 365 days apart', () {
      final t0 = DateTime.utc(2025, 1, 1);
      final dated = [
        DatedCashFlow(date: t0, amount: Money.fromRand(-100000)),
        DatedCashFlow(date: t0.add(const Duration(days: 365)), amount: Money.fromRand(40000)),
        DatedCashFlow(date: t0.add(const Duration(days: 730)), amount: Money.fromRand(40000)),
        DatedCashFlow(date: t0.add(const Duration(days: 1095)), amount: Money.fromRand(40000)),
      ];
      final regular = dated.map((c) => c.amount).toList();

      final xnpv10 = CashFlowCalculator.xnpv(
        cashFlows: dated,
        annualDiscountRate: 0.10,
      );
      final npv10 = CashFlowCalculator.netPresentValue(
        cashFlows: regular,
        discountRate: 0.10,
      );
      expect(xnpv10, equals(npv10));

      final xirrVal = CashFlowCalculator.xirr(dated);
      final irrVal = CashFlowCalculator.internalRateOfReturn(regular);
      expect(xirrVal, closeTo(irrVal, 1e-8));
    });

    test('xnpv and xirr match classic Excel irregular-date reference and are invariant to input order', () {
      // Classic Excel XNPV / XIRR documentation benchmark:
      // -10,000 on 2008-01-01; +2,750 on 2008-03-01; +4,250 on 2008-10-30;
      // +3,250 on 2009-02-15; +2,750 on 2009-04-01
      // At 9% -> XNPV = R2,086.65 (208665 cents); XIRR = 0.373362535
      final flows = [
        DatedCashFlow(date: DateTime.utc(2008, 1, 1), amount: Money.fromRand(-10000)),
        DatedCashFlow(date: DateTime.utc(2008, 3, 1), amount: Money.fromRand(2750)),
        DatedCashFlow(date: DateTime.utc(2008, 10, 30), amount: Money.fromRand(4250)),
        DatedCashFlow(date: DateTime.utc(2009, 2, 15), amount: Money.fromRand(3250)),
        DatedCashFlow(date: DateTime.utc(2009, 4, 1), amount: Money.fromRand(2750)),
      ];
      final shuffled = [flows[3], flows[0], flows[4], flows[1], flows[2]];

      final npv = CashFlowCalculator.xnpv(
        cashFlows: flows,
        annualDiscountRate: 0.09,
      );
      expect(npv.cents, equals(208665));
      expect(
        CashFlowCalculator.xnpv(cashFlows: shuffled, annualDiscountRate: 0.09),
        equals(npv),
      );

      final rate = CashFlowCalculator.xirr(flows);
      expect(rate, closeTo(0.373362535, 1e-6));
      expect(CashFlowCalculator.xirr(shuffled), closeTo(rate, 1e-9));

      // Root verification: XNPV(XIRR) == 0 within 1 cent
      final residual = CashFlowCalculator.xnpv(
        cashFlows: flows,
        annualDiscountRate: rate,
      );
      expect(residual.cents.abs(), lessThanOrEqualTo(1));
    });

    test('xnpv and xirr reject invalid inputs', () {
      expect(
        () => CashFlowCalculator.xnpv(cashFlows: const [], annualDiscountRate: 0.1),
        throwsArgumentError,
      );
      expect(
        () => CashFlowCalculator.xnpv(
          cashFlows: [DatedCashFlow(date: DateTime.utc(2025, 1, 1), amount: Money.fromRand(100))],
          annualDiscountRate: -1.0,
        ),
        throwsArgumentError,
      );
      expect(
        () => CashFlowCalculator.xnpv(
          cashFlows: [DatedCashFlow(date: DateTime.utc(2025, 1, 1), amount: Money.fromRand(100))],
          annualDiscountRate: double.nan,
        ),
        throwsArgumentError,
      );
      expect(
        () => CashFlowCalculator.xirr([
          DatedCashFlow(date: DateTime.utc(2025, 1, 1), amount: Money.fromRand(-100)),
          DatedCashFlow(date: DateTime.utc(2025, 1, 1), amount: Money.fromRand(120)),
        ]),
        throwsArgumentError,
      );
      expect(
        () => CashFlowCalculator.xirr([
          DatedCashFlow(date: DateTime.utc(2025, 1, 1), amount: Money.fromRand(100)),
          DatedCashFlow(date: DateTime.utc(2026, 1, 1), amount: Money.fromRand(120)),
        ]),
        throwsArgumentError,
      );
    });
  });
}
