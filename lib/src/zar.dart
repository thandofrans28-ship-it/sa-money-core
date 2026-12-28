import 'money.dart';

/// South African Rand formatting.
///
/// This deliberately does **not** use `intl`. Kwota's old
/// `services/money.dart` documented its output as `R1 234,50` and actually
/// produced `R15,484.28`, because `NumberFormat` silently fell back to en_US —
/// only *date* symbols had been initialised, never number symbols. A formatter
/// whose output depends on whether someone remembered to load locale data is
/// not safe for invoices, so the convention is hard-coded here and asserted
/// character-by-character in the tests.
class Zar {
  /// Formats [m] as `R1 234,56`.
  ///
  /// The default group separator is U+00A0 (non-breaking space), which is the
  /// correct typographic choice and keeps an amount from wrapping across
  /// lines. **The `pdf` package's built-in Helvetica cannot draw U+00A0** —
  /// pass `groupSeparator: ' '` when rendering with a non-Unicode font.
  static String format(
    Money m, {
    bool symbol = true,
    String groupSeparator = ' ',
    String decimalMark = ',',
  }) {
    final negative = m.isNegative;
    final abs = negative ? -m.cents : m.cents;

    final whole = (abs ~/ 100).toString();
    final cents = (abs % 100).toString().padLeft(2, '0');

    final grouped = _group(whole, groupSeparator);
    final body = '$grouped$decimalMark$cents';

    return '${negative ? '-' : ''}${symbol ? 'R' : ''}$body';
  }

  static String _group(String digits, String separator) {
    if (digits.length <= 3) return digits;
    final out = StringBuffer();
    final firstGroup = digits.length % 3;
    var i = 0;
    if (firstGroup > 0) {
      out.write(digits.substring(0, firstGroup));
      i = firstGroup;
    }
    while (i < digits.length) {
      if (out.isNotEmpty) out.write(separator);
      out.write(digits.substring(i, i + 3));
      i += 3;
    }
    return out.toString();
  }

  /// Spells an amount out in words, for cheques and legal text.
  static String words(Money m) {
    final negative = m.isNegative;
    final abs = negative ? -m.cents : m.cents;
    final rand = abs ~/ 100;
    final cents = abs % 100;

    final parts = <String>[];
    parts.add('${_words(rand)} rand');
    if (cents > 0) {
      parts.add('and ${_words(cents)} ${cents == 1 ? 'cent' : 'cents'}');
    }

    return '${negative ? 'minus ' : ''}${parts.join(' ')}';
  }

  static const _units = [
    'zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight',
    'nine', 'ten', 'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen',
    'sixteen', 'seventeen', 'eighteen', 'nineteen',
  ];
  static const _tens = [
    '', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy',
    'eighty', 'ninety',
  ];

  static String _words(int n) {
    if (n < 20) return _units[n];
    if (n < 100) {
      final t = _tens[n ~/ 10];
      final u = n % 10;
      return u == 0 ? t : '$t-${_units[u]}';
    }
    if (n < 1000) {
      final h = '${_units[n ~/ 100]} hundred';
      final rest = n % 100;
      return rest == 0 ? h : '$h and ${_words(rest)}';
    }
    for (final scale in _scales) {
      if (n < scale.limit) {
        final count = _words(n ~/ scale.value);
        final rest = n % scale.value;
        final head = '$count ${scale.name}';
        return rest == 0 ? head : '$head ${_words(rest)}';
      }
    }
    return n.toString();
  }

  static const _scales = [
    (limit: 1000000, value: 1000, name: 'thousand'),
    (limit: 1000000000, value: 1000000, name: 'million'),
    (limit: 1000000000000, value: 1000000000, name: 'billion'),
  ];
}
