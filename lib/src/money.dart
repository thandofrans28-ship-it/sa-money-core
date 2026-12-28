/// Money as integer minor units (cents).
///
/// Kwota's own CLAUDE.md already mandated "money is never a double in business
/// logic" while its code used `double` throughout (`models.dart:156-157`).
/// This type is what makes the stated convention true.
///
/// An extension type compiles to a bare `int` at runtime, so there is no
/// wrapper allocation per line item — the safety is purely static.
extension type const Money(int cents) implements Object {
  /// Rounds half-up. `Money.fromRand(120.499)` is 12050 cents, not 12049 —
  /// `(rand * 100).toInt()` truncates and silently loses a cent.
  factory Money.fromRand(num rand) => Money((rand * 100).round());

  static const Money zero = Money(0);

  double get rand => cents / 100;

  bool get isNegative => cents < 0;

  Money operator +(Money other) => Money(cents + other.cents);

  Money operator -(Money other) => Money(cents - other.cents);

  Money operator -() => Money(-cents);

  /// Quantity times unit price. Rounds half-up at the half-cent, so a
  /// fractional quantity (2.5 m of pipe) can never produce a sub-cent value
  /// that later rounds inconsistently in two different places.
  Money operator *(num factor) => Money((cents * factor).round());

  /// Splits this amount across [weights] using integer-cent largest-remainder
  /// allocation so `result.fold(Money.zero, (a, b) => a + b) == this` with
  /// zero lost or invented cents.
  ///
  /// Throws [ArgumentError] if [weights] is empty, contains a negative weight,
  /// or sums to zero.
  List<Money> allocate(List<int> weights) {
    if (weights.isEmpty) {
      throw ArgumentError.value(weights, 'weights', 'Must not be empty');
    }
    var totalWeight = 0;
    for (final w in weights) {
      if (w < 0) {
        throw ArgumentError.value(weights, 'weights', 'Weights cannot be negative');
      }
      totalWeight += w;
    }
    if (totalWeight <= 0) {
      throw ArgumentError.value(weights, 'weights', 'Sum of weights must be positive');
    }

    final sign = cents < 0 ? -1 : 1;
    final absCents = cents.abs();
    final shares = List<int>.filled(weights.length, 0);
    final remainders = List<int>.filled(weights.length, 0);
    var distributed = 0;

    for (var i = 0; i < weights.length; i++) {
      final numVal = absCents * weights[i];
      shares[i] = numVal ~/ totalWeight;
      remainders[i] = numVal % totalWeight;
      distributed += shares[i];
    }

    var leftover = absCents - distributed;
    final order = List<int>.generate(weights.length, (i) => i)
      ..sort((a, b) {
        final cmp = remainders[b].compareTo(remainders[a]);
        return cmp != 0 ? cmp : a.compareTo(b);
      });
    for (var i = 0; i < leftover; i++) {
      shares[order[i]] += 1;
    }

    return [for (final s in shares) Money(sign * s)];
  }

  bool operator <(Money other) => cents < other.cents;
  bool operator >(Money other) => cents > other.cents;
  bool operator <=(Money other) => cents <= other.cents;
  bool operator >=(Money other) => cents >= other.cents;

  /// Parses an amount a South African would type.
  ///
  /// Accepts: `1 234,56`, `1234,56`, `1234.56`, `1 234.56`, `R1 234,56`,
  /// `1234`, and a leading minus. A non-breaking space works as a group
  /// separator too, since that is what [Zar.format] emits.
  ///
  /// Deliberately **rejects `1,234`**. Under the SA group convention that is
  /// R1 234; under the decimal convention it is R1,23. Guessing either way
  /// misprices by a factor of 1000, so the caller is forced to disambiguate.
  /// A comma with one or two digits after it (`1,2`, `1,23`) is unambiguous
  /// and is accepted as a decimal.
  ///
  /// Throws [FormatException] on anything else, including an empty string —
  /// never silently returns zero.
  factory Money.parse(String source) {
    var s = source.trim();
    if (s.isEmpty) throw FormatException('Empty amount', source);

    var negative = false;
    if (s.startsWith('-')) {
      negative = true;
      s = s.substring(1).trimLeft();
    }

    // Optional currency symbol.
    if (s.startsWith('R') || s.startsWith('r')) {
      s = s.substring(1).trimLeft();
    }
    if (s.isEmpty) throw FormatException('No digits in amount', source);

    // Strip group separators: ordinary space, non-breaking space, thin space.
    s = s.replaceAll(' ', '').replaceAll(' ', '').replaceAll(' ', '');

    final commas = s.split(',').length - 1;
    final periods = s.split('.').length - 1;
    if (commas > 1 || periods > 1 || (commas == 1 && periods == 1)) {
      throw FormatException('Ambiguous or malformed amount', source);
    }

    String whole;
    String fraction;
    if (commas == 1 || periods == 1) {
      final sep = commas == 1 ? ',' : '.';
      final parts = s.split(sep);
      whole = parts[0];
      fraction = parts[1];

      if (fraction.isEmpty) {
        throw FormatException('Missing decimal digits', source);
      }
      // A comma followed by exactly three digits is the ambiguous case.
      if (sep == ',' && fraction.length == 3) {
        throw FormatException(
          'Ambiguous "$source": write "$whole$fraction" for '
          'R$whole$fraction, or "$whole,${fraction.substring(0, 2)}" for cents',
          source,
        );
      }
      if (fraction.length > 2) {
        throw FormatException('More than two decimal places', source);
      }
    } else {
      whole = s;
      fraction = '';
    }

    if (whole.isEmpty) whole = '0';
    if (!_digits.hasMatch(whole) ||
        (fraction.isNotEmpty && !_digits.hasMatch(fraction))) {
      throw FormatException('Not a number', source);
    }

    final padded = fraction.padRight(2, '0');
    final value = int.parse(whole) * 100 + int.parse(padded);
    return Money(negative ? -value : value);
  }

  static final RegExp _digits = RegExp(r'^\d+$');
}
