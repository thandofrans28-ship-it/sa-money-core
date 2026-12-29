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
}
