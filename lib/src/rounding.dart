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
      FinancialRoundingMode.halfUp => Money(_roundHalfUp(scaled)),
      FinancialRoundingMode.floor => Money(scaled.floor()),
      FinancialRoundingMode.ceiling => Money(scaled.ceil()),
      FinancialRoundingMode.halfEven => Money(_roundHalfEven(scaled)),
    };
  }

  static int _roundHalfUp(double value) {
    const eps = 1e-9;
    if (value >= 0) {
      final floored = value.floor();
      if ((value - floored) >= 0.5 - eps) return floored + 1;
      return floored;
    } else {
      final ceiled = value.ceil();
      if ((ceiled - value) >= 0.5 - eps) return ceiled - 1;
      return ceiled;
    }
  }

  static int _roundHalfEven(double value) {
    const eps = 1e-9;
    final floored = value.floor();
    final frac = value - floored;
    if ((frac - 0.5).abs() < eps) {
      return floored.isEven ? floored : floored + 1;
    }
    return value.round();
  }
}
