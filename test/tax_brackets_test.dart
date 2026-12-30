import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('ProgressiveTaxCalculator', () {
    final sampleBrackets = [
      TaxBracket(
        lowerInclusive: Money.zero,
        upperInclusive: Money.fromRand(237100),
        marginalRatePercent: 18.0,
      ),
      TaxBracket(
        lowerInclusive: Money.fromRand(237100),
        upperInclusive: Money.fromRand(370500),
        marginalRatePercent: 26.0,
      ),
      TaxBracket(
        lowerInclusive: Money.fromRand(370500),
        upperInclusive: null,
        marginalRatePercent: 31.0,
      ),
    ];

    test('computes multi-bracket progressive tax and clamps net tax at R0 after rebate', () {
      // Below primary rebate threshold (R90,000 * 18% = R16,200 < R17,235 rebate -> R0 payable)
      final low = ProgressiveTaxCalculator.calculate(
        taxableIncome: Money.fromRand(90000),
        brackets: sampleBrackets,
        rebate: Money.fromRand(17235),
      );
      expect(low.netTaxPayable, equals(Money.zero));
      expect(low.effectiveRatePercent, equals(0.0));

      // R300,000: 237,100 * 18% (42,678) + 62,900 * 26% (16,354) = 59,032 - 17,235 = R41,797
      final mid = ProgressiveTaxCalculator.calculate(
        taxableIncome: Money.fromRand(300000),
        brackets: sampleBrackets,
        rebate: Money.fromRand(17235),
      );
      expect(mid.grossTax, equals(Money.fromRand(59032)));
      expect(mid.netTaxPayable, equals(Money.fromRand(41797)));
      expect(mid.marginalRatePercent, equals(26.0));
      expect(mid.effectiveRatePercent, closeTo(13.9323, 0.001));
    });
  });

  group('SarsTaxYear20252026', () {
    test('effective assessment period spans 1 March 2025 to 28 February 2026', () {
      expect(SarsTaxYear20252026.effectiveFrom, equals(DateTime.utc(2025, 3, 1)));
      expect(SarsTaxYear20252026.effectiveTo, equals(DateTime.utc(2026, 2, 28)));
      expect(SarsTaxYear20252026.brackets.length, equals(7));
    });

    test('matches exact cumulative gross tax bases at every statutory bracket boundary', () {
      final expectedGrossByUpper = <(int, int, double)>[
        (237100, 42678, 18.0),
        (370500, 77362, 26.0),
        (512800, 121475, 31.0),
        (673000, 179147, 36.0),
        (857900, 251258, 39.0),
        (1817000, 644489, 41.0),
        (2000000, 726839, 45.0), // 644,489 + 183,000 * 45% (82,350)
      ];
      for (final (incomeRand, expectedGrossRand, expectedMarginal)
          in expectedGrossByUpper) {
        final res = SarsTaxYear20252026.calculateAnnualPit(
          taxableIncome: Money.fromRand(incomeRand),
          ageYears: 30,
        );
        expect(res.grossTax, equals(Money.fromRand(expectedGrossRand)));
        expect(res.marginalRatePercent, equals(expectedMarginal));
        expect(
          res.netTaxPayable,
          equals(Money.fromRand(expectedGrossRand - 17235)),
        );
      }
    });

    test('enforces official SARS 2025/2026 tax-free thresholds across all three age bands', () {
      // Under 65: R95,750 -> gross R17,235 == primary rebate R17,235 -> R0 tax
      expect(
        SarsTaxYear20252026.calculateAnnualPit(
          taxableIncome: Money.fromRand(95750),
          ageYears: 40,
        ).netTaxPayable,
        equals(Money.zero),
      );
      expect(
        SarsTaxYear20252026.calculateAnnualPit(
          taxableIncome: Money.fromRand(95751),
          ageYears: 40,
        ).netTaxPayable,
        equals(const Money(18)), // R0.18
      );

      // 65 to 74: rebate R26,679 -> R148,216.66 -> R148,216 yields R0, R148,217 yields R0.06
      expect(
        SarsTaxYear20252026.ageRebate(65),
        equals(Money.fromRand(26679)),
      );
      expect(
        SarsTaxYear20252026.calculateAnnualPit(
          taxableIncome: Money.fromRand(148216),
          ageYears: 65,
        ).netTaxPayable,
        equals(Money.zero),
      );
      expect(
        SarsTaxYear20252026.calculateAnnualPit(
          taxableIncome: Money.fromRand(148217),
          ageYears: 65,
        ).netTaxPayable.cents,
        greaterThan(0),
      );

      // 75+: rebate R29,824 -> R165,688.88 -> R165,688 yields R0, R165,689 yields R0.02
      expect(
        SarsTaxYear20252026.ageRebate(75),
        equals(Money.fromRand(29824)),
      );
      expect(
        SarsTaxYear20252026.calculateAnnualPit(
          taxableIncome: Money.fromRand(165688),
          ageYears: 80,
        ).netTaxPayable,
        equals(Money.zero),
      );
      expect(
        SarsTaxYear20252026.calculateAnnualPit(
          taxableIncome: Money.fromRand(165689),
          ageYears: 80,
        ).netTaxPayable.cents,
        greaterThan(0),
      );
    });

    test('computes Section 6A medical scheme tax credits for 0..5 beneficiaries and partial months', () {
      expect(
        SarsTaxYear20252026.annualMedicalTaxCredit(beneficiaries: 0),
        equals(Money.zero),
      );
      expect(
        SarsTaxYear20252026.annualMedicalTaxCredit(beneficiaries: 1),
        equals(Money.fromRand(364 * 12)), // R4,368
      );
      expect(
        SarsTaxYear20252026.annualMedicalTaxCredit(beneficiaries: 2),
        equals(Money.fromRand((364 + 364) * 12)), // R8,736
      );
      expect(
        SarsTaxYear20252026.annualMedicalTaxCredit(beneficiaries: 4),
        equals(Money.fromRand((364 + 364 + 246 + 246) * 12)), // R14,640
      );
      expect(
        SarsTaxYear20252026.annualMedicalTaxCredit(beneficiaries: 3, months: 6),
        equals(Money.fromRand((364 + 364 + 246) * 6)), // R5,844
      );
      expect(
        SarsTaxYear20252026.annualMedicalTaxCredit(beneficiaries: 2, months: 0),
        equals(Money.zero),
      );
    });

    test('applies Section 6A medical credits directly against annual PIT without going negative', () {
      // Income R450,000, age 35, 3 medical beneficiaries (12 months):
      // Gross = 77,362 + (450,000 - 370,500) * 31% = 77,362 + 24,645 = 102,007
      // Credits = 17,235 + (364 + 364 + 246) * 12 = 17,235 + 11,688 = 28,923
      // Net = 102,007 - 28,923 = R73,084
      final res = SarsTaxYear20252026.calculateAnnualPit(
        taxableIncome: Money.fromRand(450000),
        ageYears: 35,
        medicalBeneficiaries: 3,
      );
      expect(res.grossTax, equals(Money.fromRand(102007)));
      expect(res.rebateApplied, equals(Money.fromRand(28923)));
      expect(res.netTaxPayable, equals(Money.fromRand(73084)));

      // Zero income yields zero tax and zero rebate applied
      final zero = SarsTaxYear20252026.calculateAnnualPit(
        taxableIncome: Money.zero,
        medicalBeneficiaries: 2,
      );
      expect(zero.netTaxPayable, equals(Money.zero));
      expect(zero.rebateApplied, equals(Money.zero));
    });

    test('property: net tax payable and effective rate are monotonically non-decreasing with income', () {
      var prevNet = -1;
      var prevEff = -1.0;
      for (var rand = 0; rand <= 2500000; rand += 25000) {
        final res = SarsTaxYear20252026.calculateAnnualPit(
          taxableIncome: Money.fromRand(rand),
          ageYears: 45,
          medicalBeneficiaries: 2,
        );
        expect(res.netTaxPayable.cents, greaterThanOrEqualTo(prevNet));
        expect(res.effectiveRatePercent, greaterThanOrEqualTo(prevEff - 1e-12));
        expect(res.netTaxPayable.cents, lessThanOrEqualTo(res.grossTax.cents));
        prevNet = res.netTaxPayable.cents;
        prevEff = res.effectiveRatePercent;
      }
    });

    test('rejects invalid age, beneficiary counts, or month counts', () {
      expect(() => SarsTaxYear20252026.ageRebate(-1), throwsArgumentError);
      expect(
        () => SarsTaxYear20252026.annualMedicalTaxCredit(beneficiaries: -1),
        throwsArgumentError,
      );
      expect(
        () => SarsTaxYear20252026.annualMedicalTaxCredit(
          beneficiaries: 1,
          months: 13,
        ),
        throwsArgumentError,
      );
      expect(
        () => SarsTaxYear20252026.annualMedicalTaxCredit(
          beneficiaries: 1,
          months: -1,
        ),
        throwsArgumentError,
      );
    });
  });
}
