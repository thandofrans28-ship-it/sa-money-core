import 'money.dart';

/// Explicit rounding policies for converting fractional Rand amounts to exact integer cents.
enum FinancialRoundingMode {
  /// Standard commercial rounding: halves round away from zero (0.5 -> 1, -0.5 -> -1).
  halfUp,

  /// Banker's rounding (IEEE 754 / statistical unbiased): halves round to the nearest even cent.
  halfEven,

  /// Always round toward negative infinity.
  floor,

  /// Always round toward positive infinity.
  ceiling,
}

/// Deterministic rounding helpers converting Rand amounts to exact [Money] integer cents.
abstract final class MoneyRounding {
  static Money fromRand(double rand, {FinancialRoundingMode mode = FinancialRoundingMode.halfUp}) {
    final scaled = rand * 100.0;
    return switch (mode) {
      FinancialRoundingMode.halfUp => Money(scaled.round()),
      FinancialRoundingMode.floor => Money(scaled.floor()),
      FinancialRoundingMode.ceiling => Money(scaled.ceil()),
      FinancialRoundingMode.halfEven => Money(_roundHalfEven(scaled)),
    };
  }

  static int _roundHalfEven(double value) {
    final floored = value.floor();
    final frac = value - floored;
    if ((frac - 0.5).abs() < 1e-12) {
      return floored.isEven ? floored : floored + 1;
    }
    return value.round();
  }
}
