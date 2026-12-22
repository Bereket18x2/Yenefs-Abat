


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
  static EthiopianDate fromGregorian(DateTime g) {
    final bool gL = (g.year % 4 == 0 && g.year % 100 != 0) || g.year % 400 == 0;
    final int nyD = gL ? 12 : 11;
    int eY = (g.month > 9 || (g.month == 9 && g.day >= nyD)) ? g.year - 7 : g.year - 8;
    final int nyGY = eY + 7;
    final bool nyGL = (nyGY % 4 == 0 && nyGY % 100 != 0) || nyGY % 400 == 0;
    final DateTime ethNY = DateTime(nyGY, 9, nyGL ? 12 : 11);
    final int diff = g.difference(ethNY).inDays;
    int eM = (diff ~/ 30) + 1;
    int eD = (diff % 30) + 1;
    if (eM > 13) { eM = 13; eD = diff - 360 + 1; }
    return EthiopianDate(day: eD, month: eM, year: eY);
  }
  static DateTime toGregorian(int d, int m, int y) {
    final int gY = y + 7;
    final bool gL = (gY % 4 == 0 && gY % 100 != 0) || gY % 400 == 0;
    final DateTime ethNY = DateTime(gY, 9, gL ? 12 : 11);
    return ethNY.add(Duration(days: (m - 1) * 30 + (d - 1)));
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
