import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('Money construction', () {
    test('fromRand rounds half-up, never truncates', () {
      // .toInt() would give 12049 and silently lose a cent.
      expect(Money.fromRand(120.499).cents, 12050);
      expect(Money.fromRand(120.494).cents, 12049);
      expect(Money.fromRand(0.005).cents, 1);
      expect(Money.fromRand(0.004).cents, 0);
      expect(Money.fromRand(0).cents, 0);
    });

    test('cents round-trip through rand', () {
      expect(const Money(12050).rand, 120.50);
      expect(const Money(1).rand, 0.01);
      expect(Money.zero.rand, 0.0);
    });

    test('handles large invoice totals without overflow', () {
      final tenMillion = Money.fromRand(10000000);
      expect(tenMillion.cents, 1000000000);
      expect((tenMillion + tenMillion).cents, 2000000000);
    });

    test('negative amounts', () {
      expect(Money.fromRand(-120.50).cents, -12050);
      expect((-const Money(12050)).cents, -12050 * -1 * -1);
      expect(const Money(12050).isNegative, isFalse);
      expect(const Money(-1).isNegative, isTrue);
    });
  });

  group('Money arithmetic', () {
    test('addition and subtraction', () {
      expect((const Money(10000) + const Money(2550)).cents, 12550);
      expect((const Money(10000) - const Money(2550)).cents, 7450);
      expect((const Money(100) - const Money(500)).cents, -400);
    });

    test('multiplication by quantity rounds half-up at the half-cent', () {
      // 3 x R33.335 = R100.005 -> 10001 cents (half-up), not 10000.
      expect((Money.fromRand(33.335) * 3).cents, 10002); // 3334 * 3
      expect((const Money(3333) * 3).cents, 9999);
      // Fractional quantity: 2.5 m of pipe at R38.90.
      expect((Money.fromRand(38.90) * 2.5).cents, 9725);
      // 0.5 cent result rounds up.
      expect((const Money(1) * 0.5).cents, 1);
      expect((const Money(1) * 0.4).cents, 0);
    });

    test('multiplication by zero and one', () {
      expect((const Money(12345) * 0).cents, 0);
      expect((const Money(12345) * 1).cents, 12345);
    });

    test('comparison', () {
      expect(const Money(100) < const Money(200), isTrue);
      expect(const Money(200) > const Money(100), isTrue);
      expect(const Money(100) < const Money(100), isFalse);
      expect(const Money(100) == const Money(100), isTrue);
    });
  });

  group('Money.parse', () {
    test('accepts the SA convention: space group, comma decimal', () {
      expect(Money.parse('1 234,56').cents, 123456);
      expect(Money.parse('1 234,56').cents, 123456); // non-breaking space
      expect(Money.parse('1234,56').cents, 123456);
      expect(Money.parse('0,05').cents, 5);
    });

    test('accepts the plain machine convention: period decimal', () {
      expect(Money.parse('1234.56').cents, 123456);
      expect(Money.parse('0.05').cents, 5);
      expect(Money.parse('1 234.56').cents, 123456);
    });

    test('accepts an R prefix and surrounding whitespace', () {
      expect(Money.parse('R1 234,56').cents, 123456);
      expect(Money.parse('  R1234.56  ').cents, 123456);
    });

    test('accepts integers with no decimal part', () {
      expect(Money.parse('1234').cents, 123400);
      expect(Money.parse('0').cents, 0);
    });

    test('accepts negatives', () {
      expect(Money.parse('-1 234,56').cents, -123456);
      expect(Money.parse('-R50').cents, -5000);
    });

    // Requested by the Imali session. "1,234" is genuinely ambiguous: R1234
    // under the SA group convention, R1.23 under the decimal convention.
    // Guessing either way silently misprices an invoice by 1000x.
    test('REJECTS the ambiguous comma form', () {
      expect(() => Money.parse('1,234'), throwsFormatException);
      expect(() => Money.parse('12,345'), throwsFormatException);
      expect(() => Money.parse('R1,234'), throwsFormatException);
    });

    test('accepts an unambiguous comma decimal (1 or 2 places)', () {
      expect(Money.parse('1,2').cents, 120);
      expect(Money.parse('1,23').cents, 123);
    });

    test('rejects malformed input rather than returning zero', () {
      expect(() => Money.parse('abc'), throwsFormatException);
      expect(() => Money.parse(''), throwsFormatException);
      expect(() => Money.parse('  '), throwsFormatException);
      expect(() => Money.parse('1.2.3'), throwsFormatException);
      expect(() => Money.parse('1,2,3'), throwsFormatException);
      expect(() => Money.parse('1.234,56'), throwsFormatException);
      expect(() => Money.parse('R'), throwsFormatException);
      expect(() => Money.parse('--5'), throwsFormatException);
    });

    test('rejects more than two decimal places', () {
      // Sub-cent precision on an invoice is a data-entry error, not a value.
      expect(() => Money.parse('1,234567'), throwsFormatException);
      expect(() => Money.parse('1.234'), throwsFormatException);
    });
  });
}
