import 'money.dart';

/// A single progressive marginal tax bracket `[lowerInclusive, upperInclusive]`
/// at [marginalRatePercent] (e.g. 18.0 for 18%). Use `null` for an unbounded top bracket.
class TaxBracket {
  const TaxBracket({
    required this.lowerInclusive,
    required this.upperInclusive,
    required this.marginalRatePercent,
  });

  final Money lowerInclusive;
  final Money? upperInclusive;
  final double marginalRatePercent;
}

/// Result of a progressive marginal tax calculation in exact integer cents.
class ProgressiveTaxResult {
  const ProgressiveTaxResult({
    required this.taxableIncome,
    required this.grossTax,
    required this.rebateApplied,
    required this.netTaxPayable,
    required this.marginalRatePercent,
    required this.effectiveRatePercent,
  });

  final Money taxableIncome;
  final Money grossTax;
  final Money rebateApplied;
  final Money netTaxPayable;
  final double marginalRatePercent;
  final double effectiveRatePercent;
}

/// Generic progressive marginal tax engine (e.g. parameterized SARS annual PIT/PAYE
/// brackets + primary/secondary/tertiary rebates). Callers supply statutory tables
/// explicitly for the relevant tax year.
abstract final class ProgressiveTaxCalculator {
  static ProgressiveTaxResult calculate({
    required Money taxableIncome,
    required List<TaxBracket> brackets,
    Money rebate = Money.zero,
  }) {
    if (taxableIncome.isNegative) {
      throw ArgumentError.value(taxableIncome, 'taxableIncome', 'Must be non-negative');
    }
    if (brackets.isEmpty) {
      throw ArgumentError.value(brackets, 'brackets', 'At least one bracket required');
    }
    if (rebate.isNegative) {
      throw ArgumentError.value(rebate, 'rebate', 'Rebate must be non-negative');
    }

    var grossTaxCents = 0;
    var marginalRate = brackets.first.marginalRatePercent;

    for (final b in brackets) {
      if (taxableIncome.cents <= b.lowerInclusive.cents) {
        break;
      }
      final upperCents = b.upperInclusive == null
          ? taxableIncome.cents
          : (taxableIncome.cents < b.upperInclusive!.cents
              ? taxableIncome.cents
              : b.upperInclusive!.cents);
      final sliceCents = upperCents - b.lowerInclusive.cents;
      if (sliceCents > 0) {
        grossTaxCents += (sliceCents * b.marginalRatePercent / 100.0).round();
        marginalRate = b.marginalRatePercent;
      }
    }

    final netCents = grossTaxCents > rebate.cents ? grossTaxCents - rebate.cents : 0;
    final appliedRebateCents = grossTaxCents - netCents;
    final effRate = taxableIncome.cents > 0 ? (netCents / taxableIncome.cents) * 100.0 : 0.0;

    return ProgressiveTaxResult(
      taxableIncome: taxableIncome,
      grossTax: Money(grossTaxCents),
      rebateApplied: Money(appliedRebateCents),
      netTaxPayable: Money(netCents),
      marginalRatePercent: marginalRate,
      effectiveRatePercent: effRate,
    );
  }
}
