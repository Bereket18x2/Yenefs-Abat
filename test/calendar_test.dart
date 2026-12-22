import 'package:flutter_test/flutter_test.dart';
import 'package:yenefs_abat/main.dart';

void main() {
  // Ethiopian News Agency, Sept 12 2023. See the report for fixture sources.
  test('Pagume has six days in 2015 and five in 2016', () {
    expect(EthiopianCalendar.isLeapYear(2015), isTrue);
    expect(EthiopianCalendar.daysInMonth(13, 2015), 6);
    expect(EthiopianCalendar.daysInMonth(13, 2016), 5);
    expect(EthiopianCalendar.daysInYear(2015), 366);
  });

  test('Meskerem 1, 2016 converts to the published civil date', () {
    expect(EthiopianCalendar.toGregorian(1, 1, 2016), DateTime(2023, 9, 12));
  });

  test('last day before Meskerem 1, 2016 is Pagume 6, 2015', () {
    final day = EthiopianCalendar.fromGregorian(DateTime(2023, 9, 11));
    expect([day.year, day.month, day.day], [2015, 13, 6]);
  });

  test('Fasika 2025 and the boundaries of the 55-day Great Lent', () {
    expect(orthodoxEaster(2025), DateTime(2025, 4, 20));
    final lent = fastingPeriodsForYear(2025)
        .singleWhere((period) => period.nameEnglish == 'Great Lent');
    expect(lent.start, DateTime(2025, 2, 24));
    expect(lent.end, DateTime(2025, 4, 19));
    expect(lent.contains(DateTime(2025, 4, 20)), isFalse);
    expect(isWeeklyFastDay(DateTime(2025, 4, 23)), isFalse);
  });
}
