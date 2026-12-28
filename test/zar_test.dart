import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('Zar.format', () {
    // These assert the separator codepoints EXPLICITLY. Kwota's old
    // services/money.dart promised "R1 234,50" and shipped "R15,484.28"
    // because intl silently fell back to en_US — only date symbols had been
    // initialised, never number symbols. Hard-coding the convention and
    // asserting the exact characters is what stops that regressing.
    test('uses a non-breaking space group separator and a comma decimal', () {
      expect(Zar.format(Money.fromRand(1234.56)), 'R1 234,56');
      expect(Zar.format(Money.fromRand(15484.28)), 'R15 484,28');
    });

    test('groups millions correctly', () {
      expect(Zar.format(Money.fromRand(10000000)), 'R10 000 000,00');
      expect(Zar.format(Money.fromRand(1000000)), 'R1 000 000,00');
    });

    test('always shows two decimal places', () {
      expect(Zar.format(Money.fromRand(5)), 'R5,00');
      expect(Zar.format(Money.fromRand(5.5)), 'R5,50');
      expect(Zar.format(const Money(5)), 'R0,05');
      expect(Zar.format(Money.zero), 'R0,00');
    });

    test('no group separator below one thousand', () {
      expect(Zar.format(Money.fromRand(999.99)), 'R999,99');
    });

    test('negative amounts put the minus before the symbol', () {
      expect(Zar.format(Money.fromRand(-1234.56)), '-R1 234,56');
      expect(Zar.format(const Money(-5)), '-R0,05');
    });

    test('symbol can be omitted for table cells', () {
      expect(Zar.format(Money.fromRand(1234.56), symbol: false),
          '1 234,56');
    });

    // The pdf package's built-in Helvetica cannot draw U+00A0, so the PDF
    // renderer passes a plain space instead.
    test('group separator is overridable for PDF output', () {
      expect(
        Zar.format(Money.fromRand(1234.56), groupSeparator: ' '),
        'R1 234,56',
      );
      expect(
        Zar.format(Money.fromRand(1234.56),
            groupSeparator: ',', decimalMark: '.'),
        'R1,234.56',
      );
    });
  });

  group('Zar.words', () {
    test('zero', () {
      expect(Zar.words(Money.zero), 'zero rand');
    });

    test('rand only', () {
      expect(Zar.words(Money.fromRand(1)), 'one rand');
      expect(Zar.words(Money.fromRand(2)), 'two rand');
      expect(Zar.words(Money.fromRand(15)), 'fifteen rand');
      expect(Zar.words(Money.fromRand(20)), 'twenty rand');
      expect(Zar.words(Money.fromRand(21)), 'twenty-one rand');
      expect(Zar.words(Money.fromRand(100)), 'one hundred rand');
      expect(Zar.words(Money.fromRand(101)), 'one hundred and one rand');
    });

    test('cents only', () {
      expect(Zar.words(const Money(5)), 'zero rand and five cents');
      expect(Zar.words(const Money(50)), 'zero rand and fifty cents');
    });

    test('rand and cents', () {
      expect(Zar.words(Money.fromRand(1234.56)),
          'one thousand two hundred and thirty-four rand and fifty-six cents');
    });

    test('millions', () {
      expect(Zar.words(Money.fromRand(1000000)), 'one million rand');
      expect(Zar.words(Money.fromRand(2500000)),
          'two million five hundred thousand rand');
    });

    test('negative', () {
      expect(Zar.words(Money.fromRand(-5)), 'minus five rand');
    });
  });
}
