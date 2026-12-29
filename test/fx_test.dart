import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('FxRate', () {
    test('converts USD to ZAR using explicit rate snapshot and rounding mode', () {
      final usdToZar = FxRate(
        baseCurrency: 'USD',
        quoteCurrency: 'ZAR',
        rate: 18.50,
        asOfUtc: DateTime.utc(2026, 12, 29),
      );
      final zar = usdToZar.convert(Money.fromRand(100.00));
      expect(zar, equals(Money.fromRand(1850.00)));

      final inv = usdToZar.inverse();
      expect(inv.baseCurrency, equals('ZAR'));
      expect(inv.quoteCurrency, equals('USD'));
      expect(inv.convert(zar), equals(Money.fromRand(100.00)));
    });

    test('applies basis-point spread accurately', () {
      final mid = FxRate(
        baseCurrency: 'EUR',
        quoteCurrency: 'ZAR',
        rate: 20.00,
        asOfUtc: DateTime.utc(2026, 12, 29),
      );
      // 150 bps = 1.5% => 20.00 * 1.015 = 20.30
      final sell = mid.withSpreadBps(150);
      expect(sell.convert(Money.fromRand(100.00)), equals(Money.fromRand(2030.00)));
    });
  });
}
