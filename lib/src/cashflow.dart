import 'dart:math' as math;

import 'money.dart';

/// Cash-flow, savings, inflation, and effective-rate calculations built on exact integer cents.
abstract final class CashFlowCalculator {
  /// Effective Annual Rate (EAR) from nominal annual rate compounded [periodsPerYear] times/year.
  ///
  /// Formula: `(1 + r / n)^n - 1`.
  static double effectiveAnnualRate({
    required double nominalAnnualRate,
    required int periodsPerYear,
  }) {
    if (nominalAnnualRate < 0 || periodsPerYear <= 0) {
      throw ArgumentError('nominalAnnualRate >= 0 and periodsPerYear > 0 required');
    }
    return math.pow(1.0 + nominalAnnualRate / periodsPerYear, periodsPerYear).toDouble() - 1.0;
  }

  /// Net Present Value (NPV) of equally spaced cash flows `cf[0], cf[1], ..., cf[n]`
  /// at periodic [discountRate], rounded half-up to exact integer cents.
  static Money netPresentValue({
    required List<Money> cashFlows,
    required double discountRate,
  }) {
    if (cashFlows.isEmpty) {
      throw ArgumentError.value(cashFlows, 'cashFlows', 'Must not be empty');
    }
    if (discountRate <= -1.0) {
      throw ArgumentError.value(discountRate, 'discountRate', 'Must be > -1.0');
    }
    var totalCents = 0.0;
    for (var t = 0; t < cashFlows.length; t++) {
      totalCents += cashFlows[t].cents / math.pow(1.0 + discountRate, t);
    }
    return Money(totalCents.round());
  }

  /// Internal Rate of Return (IRR) via safeguarded bisection on `[-0.99, 10.0]`.
  ///
  /// Throws [ArgumentError] if cash flows do not change sign (no real IRR root).
  static double internalRateOfReturn(
    List<Money> cashFlows, {
    double tolerance = 1e-9,
    int maxIterations = 200,
  }) {
    if (cashFlows.length < 2) {
      throw ArgumentError('At least two cash flows required for IRR');
    }
    final hasPos = cashFlows.any((c) => c.cents > 0);
    final hasNeg = cashFlows.any((c) => c.cents < 0);
    if (!hasPos || !hasNeg) {
      throw ArgumentError('Cash flows must contain at least one positive and one negative value');
    }

    double npvRaw(double r) {
      var sum = 0.0;
      for (var t = 0; t < cashFlows.length; t++) {
        sum += cashFlows[t].cents / math.pow(1.0 + r, t);
      }
      return sum;
    }

    var lo = -0.99;
    var hi = 10.0;
    var fLo = npvRaw(lo);
    var fHi = npvRaw(hi);
    if (fLo * fHi > 0) {
      throw StateError('Unable to bracket IRR root within [-99%, 1000%]');
    }

    for (var i = 0; i < maxIterations; i++) {
      final mid = 0.5 * (lo + hi);
      final fMid = npvRaw(mid);
      if (fMid.abs() < 1e-6 || (hi - lo) * 0.5 < tolerance) {
        return mid;
      }
      if (fLo * fMid <= 0) {
        hi = mid;
        fHi = fMid;
      } else {
        lo = mid;
        fLo = fMid;
      }
    }
    return 0.5 * (lo + hi);
  }

  /// Future value of an initial [principal] plus end-of-month [monthlyContribution]
  /// over [months] at [annualRate] compounded monthly, rounded to exact cents.
  static Money savingsFutureValue({
    required Money principal,
    required Money monthlyContribution,
    required double annualRate,
    required int months,
  }) {
    if (principal.isNegative || monthlyContribution.isNegative || annualRate < 0 || months < 0) {
      throw ArgumentError('Negative parameters are not permitted');
    }
    if (months == 0) return principal;
    final r = annualRate / 12.0;
    if (r == 0.0) {
      return Money(principal.cents + monthlyContribution.cents * months);
    }
    final growth = math.pow(1.0 + r, months).toDouble();
    final fvPrincipal = principal.cents * growth;
    final fvContrib = monthlyContribution.cents * ((growth - 1.0) / r);
    return Money((fvPrincipal + fvContrib).round());
  }

  /// Real purchasing power of a future [nominalAmount] discounted by [annualInflationRate]
  /// over [years]: `nominal / (1 + inflation)^years`, rounded to exact cents.
  static Money inflationAdjustedRealValue({
    required Money nominalAmount,
    required double annualInflationRate,
    required double years,
  }) {
    if (annualInflationRate <= -1.0 || years < 0) {
      throw ArgumentError('annualInflationRate > -1.0 and years >= 0 required');
    }
    final factor = math.pow(1.0 + annualInflationRate, years).toDouble();
    return Money((nominalAmount.cents / factor).round());
  }
}
