import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('MoneyRounding', () {
    test('halfUp rounds .5 away from zero', () {
      expect(MoneyRounding.fromRand(1.005, mode: FinancialRoundingMode.halfUp).cents, 101);
      expect(MoneyRounding.fromRand(1.015, mode: FinancialRoundingMode.halfUp).cents, 102);
    });

    test('halfEven (banker rounding) rounds exact half-cents to nearest even cent', () {
      expect(MoneyRounding.fromRand(1.005, mode: FinancialRoundingMode.halfEven).cents, 100);
      expect(MoneyRounding.fromRand(1.015, mode: FinancialRoundingMode.halfEven).cents, 102);
      expect(MoneyRounding.fromRand(1.025, mode: FinancialRoundingMode.halfEven).cents, 102);
      expect(MoneyRounding.fromRand(1.035, mode: FinancialRoundingMode.halfEven).cents, 104);
    });

    test('floor and ceiling round strictly down and up', () {
      expect(MoneyRounding.fromRand(1.009, mode: FinancialRoundingMode.floor).cents, 100);
      expect(MoneyRounding.fromRand(1.001, mode: FinancialRoundingMode.ceiling).cents, 101);
    });
  });
}
