import 'money.dart';
import 'rounding.dart';

/// Immutable foreign-exchange rate snapshot (`1 baseCurrency = rate quoteCurrency`).
///
/// Rates are always passed explicitly with an [asOfUtc] timestamp so financial
/// documents remain 100% deterministic and auditable offline.
class FxRate {
  FxRate({
    required this.baseCurrency,
    required this.quoteCurrency,
    required this.rate,
    required this.asOfUtc,
  }) {
    if (baseCurrency.trim().isEmpty || quoteCurrency.trim().isEmpty) {
      throw ArgumentError('Currency codes must be non-empty');
    }
    if (rate <= 0 || !rate.isFinite) {
      throw ArgumentError.value(rate, 'rate', 'Exchange rate must be finite and positive');
    }
  }

  final String baseCurrency;
  final String quoteCurrency;
  final double rate;
  final DateTime asOfUtc;

  /// Converts [amount] in [baseCurrency] to [quoteCurrency] using explicit rounding.
  Money convert(
    Money amount, {
    FinancialRoundingMode mode = FinancialRoundingMode.halfUp,
  }) {
    final targetRand = amount.rand * rate;
    return MoneyRounding.fromRand(targetRand, mode: mode);
  }

  /// Returns the inverse rate (`1 quoteCurrency = (1/rate) baseCurrency`).
  FxRate inverse() => FxRate(
        baseCurrency: quoteCurrency,
        quoteCurrency: baseCurrency,
        rate: 1.0 / rate,
        asOfUtc: asOfUtc,
      );

  /// Applies a symmetric bank/FX spread in basis points (100 bps = 1%).
  FxRate withSpreadBps(double spreadBps) {
    if (spreadBps < 0) {
      throw ArgumentError.value(spreadBps, 'spreadBps', 'Spread must be non-negative');
    }
    return FxRate(
      baseCurrency: baseCurrency,
      quoteCurrency: quoteCurrency,
      rate: rate * (1.0 + spreadBps / 10000.0),
      asOfUtc: asOfUtc,
    );
  }
}
