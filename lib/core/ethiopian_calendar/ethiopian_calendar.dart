


// ═══════════════════════════════════════════════
// ETHIOPIAN CALENDAR
// ═══════════════════════════════════════════════

class EthiopianCalendar {
  static const List<String> months = [
    'Meskerem','Tikimt','Hidar','Tahisas','Tir','Yekatit',
    'Megabit','Miazia','Ginbot','Sene','Hamle','Nehase','Pagume',
  ];
  static const List<String> monthsAmharic = [
    'መስከረም','ጥቅምት','ህዳር','ታህሳስ','ጥር','የካቲት',
    'መጋቢት','ሚያዚያ','ግንቦት','ሰኔ','ሐምሌ','ነሐሴ','ጳጉሜ',
  ];
  static const List<String> zemeneNames = [
    'Zemene Yohannes','Zemene Matewos','Zemene Markos','Zemene Lukas',
  ];
  static const List<String> zemeneNamesAmharic = [
    'ዘመነ ዮሐንስ','ዘመነ ማቴዎስ','ዘመነ ማርቆስ','ዘመነ ሉቃስ',
  ];
  static bool isLeapYear(int y) => y % 4 == 3;
  static String getZemene(int y, {bool amharic = false}) =>
      amharic ? zemeneNamesAmharic[y % 4] : zemeneNames[y % 4];
  static int daysInMonth(int m, int y) => m == 13 ? (isLeapYear(y) ? 6 : 5) : 30;
  static int daysInYear(int y) => isLeapYear(y) ? 366 : 365;
  static int dayOfYear(int d, int m, int y) {
    int t = 0;
    for (int i = 1; i < m; i++) {
      t += daysInMonth(i, y);
    }
    return t + d;
  }
  // Conversions go through the Julian Day Number (JDN), computed in UTC so
  // daylight-saving shifts can never move a date. The Ethiopian (Amete
  // Mihret) epoch below makes Meskerem 1 fall on Sept 12 in the Gregorian
  // year after an Ethiopian leap year (y % 4 == 3, six-day Pagume) and on
  // Sept 11 otherwise — the rule the previous implementation got backwards
  // for one year in four.
  static const int _ethiopicEpochJdn = 1723856;
  static const int _jdnOf2000Jan1 = 2451545;

  static int _gregorianToJdn(DateTime g) =>
      DateTime.utc(g.year, g.month, g.day).difference(DateTime.utc(2000, 1, 1)).inDays + _jdnOf2000Jan1;

  static int _ethiopianToJdn(int d, int m, int y) =>
      _ethiopicEpochJdn + 365 + 365 * (y - 1) + (y ~/ 4) + 30 * m + d - 31;

  /// Whether (d, m, y) is a real Ethiopian date (Pagume has 5 or 6 days).
  static bool isValidDate(int d, int m, int y) =>
      y >= 1 && m >= 1 && m <= 13 && d >= 1 && d <= daysInMonth(m, y);

  static EthiopianDate fromGregorian(DateTime g) {
    final offset = _gregorianToJdn(g) - _ethiopicEpochJdn;
    final r = offset % 1461;
    final n = (r % 365) + 365 * (r ~/ 1460);
    final year = 4 * (offset ~/ 1461) + (r ~/ 365) - (r ~/ 1460);
    return EthiopianDate(day: (n % 30) + 1, month: (n ~/ 30) + 1, year: year);
  }

  /// The Gregorian date (local midnight) of Ethiopian day [d] of month [m]
  /// in year [y]. Throws [ArgumentError] for a date that does not exist,
  /// e.g. Pagume 6 in a common year.
  static DateTime toGregorian(int d, int m, int y) {
    if (!isValidDate(d, m, y)) throw ArgumentError('Invalid Ethiopian date $d/$m/$y');
    final utc = DateTime.utc(2000, 1, 1).add(Duration(days: _ethiopianToJdn(d, m, y) - _jdnOf2000Jan1));
    return DateTime(utc.year, utc.month, utc.day);
  }

  static EthiopianDate today() => fromGregorian(DateTime.now());
}

class EthiopianDate {
  final int day, month, year;
  const EthiopianDate({required this.day, required this.month, required this.year});
  String get monthName => EthiopianCalendar.months[month - 1];
  String get monthNameAmharic => EthiopianCalendar.monthsAmharic[month - 1];
  String get zemene => EthiopianCalendar.getZemene(year);
  bool get isLeapYear => EthiopianCalendar.isLeapYear(year);
  int get dayOfYear => EthiopianCalendar.dayOfYear(day, month, year);
  int get totalDaysInYear => EthiopianCalendar.daysInYear(year);
}
