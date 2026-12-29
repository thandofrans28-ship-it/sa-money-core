/// South African statutory public holiday calendar (Public Holidays Act 36 of 1994)
/// and business-day instalment date shifter.
abstract final class SaBusinessDays {
  /// Returns all statutory South African public holidays for [year], including
  /// the Section 2(1) rule that any public holiday falling on a Sunday is also
  /// observed on the following Monday.
  static Set<DateTime> publicHolidays(int year) {
    final easterSunday = _easterSunday(year);
    final goodFriday = easterSunday.subtract(const Duration(days: 2));
    final familyDay = easterSunday.add(const Duration(days: 1));

    final fixedDates = <DateTime>[
      DateTime.utc(year, 1, 1), // New Year's Day
      DateTime.utc(year, 3, 21), // Human Rights Day
      DateTime.utc(year, 4, 27), // Freedom Day
      DateTime.utc(year, 5, 1), // Workers' Day
      DateTime.utc(year, 6, 16), // Youth Day
      DateTime.utc(year, 8, 9), // National Women's Day
      DateTime.utc(year, 9, 24), // Heritage Day
      DateTime.utc(year, 12, 16), // Day of Reconciliation
      DateTime.utc(year, 12, 25), // Christmas Day
      DateTime.utc(year, 12, 26), // Day of Goodwill
    ];

    final holidays = <DateTime>{goodFriday, familyDay};
    for (final d in fixedDates) {
      holidays.add(d);
      if (d.weekday == DateTime.sunday) {
        holidays.add(d.add(const Duration(days: 1)));
      }
    }
    return holidays;
  }

  /// True if [date] is Monday–Friday and not a South African statutory public holiday.
  static bool isBusinessDay(DateTime date) {
    final d = DateTime.utc(date.year, date.month, date.day);
    if (d.weekday == DateTime.saturday || d.weekday == DateTime.sunday) {
      return false;
    }
    return !publicHolidays(d.year).contains(d);
  }

  /// Roll [date] forward to the next South African business day if it falls on a weekend/holiday.
  static DateTime nextBusinessDay(DateTime date) {
    var d = DateTime.utc(date.year, date.month, date.day);
    while (!isBusinessDay(d)) {
      d = d.add(const Duration(days: 1));
    }
    return d;
  }

  /// Roll [date] backward to the previous South African business day if it falls on a weekend/holiday.
  static DateTime previousBusinessDay(DateTime date) {
    var d = DateTime.utc(date.year, date.month, date.day);
    while (!isBusinessDay(d)) {
      d = d.subtract(const Duration(days: 1));
    }
    return d;
  }

  /// Anonymous Gregorian algorithm for Easter Sunday (UTC).
  static DateTime _easterSunday(int year) {
    final a = year % 19;
    final b = year ~/ 100;
    final c = year % 100;
    final d = b ~/ 4;
    final e = b % 4;
    final f = (b + 8) ~/ 25;
    final g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4;
    final k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final month = (h + l - 7 * m + 114) ~/ 31;
    final day = ((h + l - 7 * m + 114) % 31) + 1;
    return DateTime.utc(year, month, day);
  }
}
