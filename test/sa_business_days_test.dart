import 'package:sa_money_core/sa_money_core.dart';
import 'package:test/test.dart';

void main() {
  group('SaBusinessDays', () {
    test('observes Sunday public holiday on the following Monday (2026 Women Day Aug 9)', () {
      // 9 August 2026 is a Sunday -> Monday 10 August 2026 is observed as public holiday
      final holidays2026 = SaBusinessDays.publicHolidays(2026);
      expect(holidays2026.contains(DateTime.utc(2026, 8, 9)), isTrue);
      expect(holidays2026.contains(DateTime.utc(2026, 8, 10)), isTrue);
      expect(SaBusinessDays.isBusinessDay(DateTime.utc(2026, 8, 10)), isFalse);
      expect(SaBusinessDays.nextBusinessDay(DateTime.utc(2026, 8, 9)), DateTime.utc(2026, 8, 11));
    });

    test('computes Good Friday and Family Day for 2026 (April 3 & April 6)', () {
      // Easter Sunday 2026 is April 5
      expect(SaBusinessDays.isBusinessDay(DateTime.utc(2026, 4, 3)), isFalse);
      expect(SaBusinessDays.isBusinessDay(DateTime.utc(2026, 4, 6)), isFalse);
      expect(SaBusinessDays.nextBusinessDay(DateTime.utc(2026, 4, 3)), DateTime.utc(2026, 4, 7));
      expect(SaBusinessDays.previousBusinessDay(DateTime.utc(2026, 4, 6)), DateTime.utc(2026, 4, 2));
    });
  });
}
