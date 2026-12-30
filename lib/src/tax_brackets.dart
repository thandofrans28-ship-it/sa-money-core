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

/// Official SARS 2025/2026 South African Personal Income Tax (PIT) statutory
/// constants for the year of assessment **1 March 2025 – 28 February 2026**.
///
/// Provided strictly as a deterministic computational reference table; outputs
/// do not constitute personalized tax or financial advice.
abstract final class SarsTaxYear20252026 {
  /// Effective assessment period start (`2025-03-01`).
  static final DateTime effectiveFrom = DateTime.utc(2025, 3, 1);

  /// Effective assessment period end (`2026-02-28`).
  static final DateTime effectiveTo = DateTime.utc(2026, 2, 28);

  /// Primary rebate (all natural persons): R17,235.
  static const Money primaryRebate = Money(1723500);

  /// Secondary rebate (age 65 to 74, cumulative with primary): R9,444.
  static const Money secondaryRebate = Money(944400);

  /// Tertiary rebate (age 75 and older, cumulative with primary + secondary): R3,145.
  static const Money tertiaryRebate = Money(314500);

  /// Section 6A monthly medical scheme fees tax credit for the main member: R364.
  static const Money medicalCreditMainMonthly = Money(36400);

  /// Section 6A monthly medical scheme fees tax credit for the first dependant: R364.
  static const Money medicalCreditFirstDependantMonthly = Money(36400);

  /// Section 6A monthly credit for each additional dependant beyond the first: R246.
  static const Money medicalCreditAdditionalDependantMonthly = Money(24600);

  /// Statutory 2025/2026 SARS progressive PIT brackets (18% through 45%).
  static const List<TaxBracket> brackets = [
    TaxBracket(
      lowerInclusive: Money(0),
      upperInclusive: Money(23710000),
      marginalRatePercent: 18.0,
    ),
    TaxBracket(
      lowerInclusive: Money(23710000),
      upperInclusive: Money(37050000),
      marginalRatePercent: 26.0,
    ),
    TaxBracket(
      lowerInclusive: Money(37050000),
      upperInclusive: Money(51280000),
      marginalRatePercent: 31.0,
    ),
    TaxBracket(
      lowerInclusive: Money(51280000),
      upperInclusive: Money(67300000),
      marginalRatePercent: 36.0,
    ),
    TaxBracket(
      lowerInclusive: Money(67300000),
      upperInclusive: Money(85790000),
      marginalRatePercent: 39.0,
    ),
    TaxBracket(
      lowerInclusive: Money(85790000),
      upperInclusive: Money(181700000),
      marginalRatePercent: 41.0,
    ),
    TaxBracket(
      lowerInclusive: Money(181700000),
      upperInclusive: null,
      marginalRatePercent: 45.0,
    ),
  ];

  /// Cumulative statutory age rebate for a taxpayer of [ageYears].
  static Money ageRebate(int ageYears) {
    if (ageYears < 0) {
      throw ArgumentError.value(ageYears, 'ageYears', 'Must be non-negative');
    }
    var cents = primaryRebate.cents;
    if (ageYears >= 65) cents += secondaryRebate.cents;
    if (ageYears >= 75) cents += tertiaryRebate.cents;
    return Money(cents);
  }

  /// Annual Section 6A medical scheme fees tax credit for [beneficiaries]
  /// (main member + dependants) over [months] (default 12).
  static Money annualMedicalTaxCredit({
    required int beneficiaries,
    int months = 12,
  }) {
    if (beneficiaries < 0) {
      throw ArgumentError.value(
        beneficiaries,
        'beneficiaries',
        'Must be non-negative',
      );
    }
    if (months < 0 || months > 12) {
      throw ArgumentError.value(months, 'months', 'Must be in 0..12');
    }
    if (beneficiaries == 0 || months == 0) return Money.zero;
    var monthlyCents = medicalCreditMainMonthly.cents;
    if (beneficiaries >= 2) {
      monthlyCents += medicalCreditFirstDependantMonthly.cents;
    }
    if (beneficiaries > 2) {
      monthlyCents +=
          (beneficiaries - 2) * medicalCreditAdditionalDependantMonthly.cents;
    }
    return Money(monthlyCents * months);
  }

  /// Compute 2025/2026 annual SARS PIT including age rebates and optional
  /// Section 6A medical scheme credits.
  static ProgressiveTaxResult calculateAnnualPit({
    required Money taxableIncome,
    int ageYears = 30,
    int medicalBeneficiaries = 0,
    int medicalMonths = 12,
  }) {
    final totalCredit = Money(
      ageRebate(ageYears).cents +
          annualMedicalTaxCredit(
            beneficiaries: medicalBeneficiaries,
            months: medicalMonths,
          ).cents,
    );
    return ProgressiveTaxCalculator.calculate(
      taxableIncome: taxableIncome,
      brackets: brackets,
      rebate: totalCredit,
    );
  }
}
