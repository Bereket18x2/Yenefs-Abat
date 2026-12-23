

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// FASTING CALENDAR (EOTC)
// ═══════════════════════════════════════════════
//
// Computes Fasika (Orthodox/Julian-reckoned Easter) and the standard
// EOTC fasting periods derived from it, plus the two fixed-date fasts
// and the weekly Wednesday/Friday fast. This is a standard calendrical
// algorithm (Meeus' Julian Easter, converted to the Gregorian calendar
// for display) applied to well-documented EOTC fasting rules — not
// authoritative liturgical guidance, and it simplifies a couple of
// lesser-known exception days. Treat it as a solid approximation.

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Julian-calendar Easter (Meeus' algorithm), converted to the Gregorian
/// calendar date used for civil reckoning of Fasika.
DateTime orthodoxEaster(int gregorianYear) {
  final a = gregorianYear % 4;
  final b = gregorianYear % 7;
  final c = gregorianYear % 19;
  final d = (19 * c + 15) % 30;
  final e = (2 * a + 4 * b - d + 34) % 7;
  final month = (d + e + 114) ~/ 31;
  final day = ((d + e + 114) % 31) + 1;
  final julianEaster = DateTime(gregorianYear, month, day);
  return julianEaster.add(Duration(days: _julianToGregorianOffset(gregorianYear)));
}

int _julianToGregorianOffset(int year) {
  if (year >= 1900 && year <= 2099) return 13;
  if (year >= 2100 && year <= 2199) return 14;
  if (year >= 1800 && year <= 1899) return 12;
  return 13;
}

class FastingPeriod {
  final String nameAmharic;
  final String nameEnglish;
  final DateTime start; // inclusive
  final DateTime end; // inclusive
  const FastingPeriod({required this.nameAmharic, required this.nameEnglish, required this.start, required this.end});
  int get totalDays => end.difference(start).inDays + 1;
  int dayNumber(DateTime d) => dateOnly(d).difference(start).inDays + 1;
  bool contains(DateTime d) {
    final dd = dateOnly(d);
    return !dd.isBefore(start) && !dd.isAfter(end);
  }
}

/// Bilingual teaching content for the fasting tracker's "Why We Fast"
/// section — the reason, duration, and typical practice for each of the
/// EOTC's fasts, both the year-long weekly ones and the named seasons.
///
/// NOTE (for the app's maintainer): this content is meant to be reviewed
/// by a priest before being treated as authoritative. Two entries in
/// particular deserve a closer look — Gahad's exact eve-shifting rule
/// (moved earlier when the eve falls on a Saturday or Sunday) and Tsige's
/// date range and how strictly it's kept as a dietary fast versus mainly
/// through hymnody — both vary somewhat by local tradition and are noted
/// as such below rather than stated as fixed rules.
class FastExplanation {
  final String nameEn, nameAm;
  final String reasonEn, reasonAm;
  final String durationEn, durationAm;
  final String practiceEn, practiceAm;
  const FastExplanation({
    required this.nameEn, required this.nameAm,
    required this.reasonEn, required this.reasonAm,
    required this.durationEn, required this.durationAm,
    required this.practiceEn, required this.practiceAm,
  });
}

const List<FastExplanation> fastExplanations = [
  FastExplanation(
    nameEn: 'Wednesday', nameAm: 'ረቡዕ',
    reasonEn: 'A weekly fast commemorating the day the religious leaders took counsel to betray Christ — the day Judas agreed to hand him over.',
    reasonAm: 'የአይሁድ ሊቃነ ካህናትና ሽማግሌዎች ጌታን አሳልፎ ለመስጠት የተማከሩበት፣ ይሁዳም ለክህደት የተስማማበት ቀን ተብሎ በየሳምንቱ የሚጾም ጾም።',
    durationEn: 'Every week, year-round — except the 50 joyful days from Fasika to Pentecost, and Nativity–Epiphany',
    durationAm: 'በየሳምንቱ፣ ዓመቱን ሙሉ — ከትንሳኤ እስከ በዓለ ሃምሳ ካሉት ደስታ ቀናት እና ከልደት እስከ ጥምቀት ካሉት ቀናት በስተቀር',
    practiceEn: 'Abstinence from animal products (meat, dairy, eggs) until a set hour, per standard EOTC fasting discipline.',
    practiceAm: 'እንደ ተዋሕዶ ቤተ ክርስቲያን ልማድ፣ እስከ ተወሰነ ሰዓት ድረስ ከስጋ፣ ከወተትና ከዕንቁላል ውጤቶች መታቀብ።',
  ),
  FastExplanation(
    nameEn: 'Friday', nameAm: 'ዓርብ',
    reasonEn: 'A weekly fast commemorating the Crucifixion of our Lord Jesus Christ.',
    reasonAm: 'የጌታችን የኢየሱስ ክርስቶስ ስቅለት የሚታሰብበት፣ በየሳምንቱ የሚጾም ጾም።',
    durationEn: 'Every week, year-round — with the same exceptions as Wednesday',
    durationAm: 'በየሳምንቱ፣ ዓመቱን ሙሉ — እንደ ረቡዕ ተመሳሳይ ልዩ ሁኔታዎች',
    practiceEn: 'Abstinence from animal products until a set hour, per standard EOTC fasting discipline.',
    practiceAm: 'እስከ ተወሰነ ሰዓት ድረስ ከእንስሳት ውጤቶች መታቀብ።',
  ),
  FastExplanation(
    nameEn: "Nineveh's Fast", nameAm: 'ጾመ ነነዌ',
    reasonEn: 'Remembers the repentance of the people of Nineveh at the preaching of the prophet Jonah, who turned from sin after his three days in the great fish.',
    reasonAm: 'ነቢዩ ዮናስ በዓሣ ነባሪ ሆድ ውስጥ ለሦስት ቀናት ከቆየ በኋላ የነነዌ ሰዎች ስብከቱን ሰምተው ንስሐ የገቡበትን ትውስታ የያዘ ጾም።',
    durationEn: '3 days, roughly two and a half weeks before Great Lent begins',
    durationAm: 'ዐቢይ ጾም ከመጀመሩ ከሁለት ሳምንት ተኩል ገደማ በፊት ለ፫ ቀናት',
    practiceEn: 'A strict fast for many observant members — some keep it as strictly as Great Lent itself.',
    practiceAm: 'ለብዙ ምዕመናን ጥብቅ ጾም ሲሆን አንዳንዶች እንደ ዐቢይ ጾም አድርገው ይይዙታል።',
  ),
  FastExplanation(
    nameEn: 'Great Lent (Hudade)', nameAm: 'ዐቢይ ጾም / ሁዳዴ',
    reasonEn: "Follows Christ's forty days of fasting and prayer in the wilderness (Matthew 4:1-11), extended to include the events of Holy Week leading to the Resurrection.",
    reasonAm: 'ጌታችን ኢየሱስ ክርስቶስ በገዳመ ቆሮንቶስ ለ40 ቀናት የጾመውን ጾም (ማቴዎስ 4፡1-11) ተከትሎ፣ የሰሙነ ሕማማትን ጨምሮ የሚጾም ጾም።',
    durationEn: '55 days, ending on Fasika (Easter)',
    durationAm: '55 ቀናት፣ እስከ ትንሳኤ ድረስ',
    practiceEn: 'The strictest and most solemn fast of the year — full abstinence from animal products; many also reduce meals to once daily until a set hour.',
    practiceAm: 'ከዓመቱ ጾሞች ሁሉ በጣም ጥብቁና የተከበረው ጾም ነው — ከእንስሳት ውጤቶች ሁሉ መታቀብ፣ ብዙዎችም ምግብን እስከ ተወሰነ ሰዓት ድረስ ወደ አንድ ጊዜ ይቀንሳሉ።',
  ),
  FastExplanation(
    nameEn: "Apostles' Fast", nameAm: 'ጾመ ሐዋርያት',
    reasonEn: 'Commemorates the apostles fasting and praying together after receiving the Holy Spirit at Pentecost, before setting out to preach the Gospel to the world.',
    reasonAm: 'ሐዋርያት መንፈስ ቅዱስን በበዓለ ሃምሳ ከተቀበሉ በኋላ ወንጌልን ለዓለም ለመስበክ ከመሰማራታቸው በፊት አብረው የጾሙትንና የጸለዩትን መታሰቢያ የያዘ ጾም።',
    durationEn: 'Begins the Monday after Pentecost (50 days after Fasika) and ends Hamle 5 — the length varies with the date of Fasika each year',
    durationAm: 'ትንሳኤ ከ50 ቀናት በኋላ ካለው በዓለ ሃምሳ ማግስት ጀምሮ እስከ ሐምሌ 5 ድረስ — ርዝመቱ በየዓመቱ እንደ ትንሳኤ ቀን ይለያያል',
    practiceEn: 'Abstinence from animal products, observed with the standard weekday fasting discipline.',
    practiceAm: 'ከእንስሳት ውጤቶች መታቀብ፣ በተለመደው የጾም ሥርዓት።',
  ),
  FastExplanation(
    nameEn: 'Fast of the Assumption (Filseta)', nameAm: 'ጾመ ፍልሰታ',
    reasonEn: "Kept in the pattern of the apostles, who fasted and prayed to be gathered from the ends of the earth to witness the falling asleep and assumption of the Virgin Mary's body into heaven.",
    reasonAm: 'ሐዋርያት ከዓለም ዳርቻ ተሰብስበው የእመቤታችንን ፍልሰተ ስጋ ለማየት የጾሙትንና የጸለዩትን ምሳሌ ተከትሎ የሚጾም ጾም።',
    durationEn: '15 days, Nehase 1–15 (roughly Aug 7–21)',
    durationAm: '15 ቀናት፣ ከነሐሴ 1 እስከ 15',
    practiceEn: 'Abstinence from animal products, concluding with the feast of ፍልሰታ ማርያም on Nehase 16.',
    practiceAm: 'ከእንስሳት ውጤቶች መታቀብ፣ በነሐሴ 16 በፍልሰታ ማርያም በዓል ያበቃል።',
  ),
  FastExplanation(
    nameEn: 'Gahad', nameAm: 'ጾመ ገሃድ',
    reasonEn: 'The eve fasts before the two great feasts of Genna (Nativity) and Timkat (Epiphany) — a day of preparation and vigil before the celebration begins.',
    reasonAm: 'ከልደትና ከጥምቀት በዓላት በፊት የሚጾሙ የዋዜማ ጾሞች — ለበዓሉ መዘጋጃ የሚሆኑ የንቃት ቀናት።',
    durationEn: 'Two separate days: Tahsas 28 (Nativity eve) and Tir 10 (Epiphany eve) — commonly moved a day earlier if the eve would fall on a Saturday or Sunday (confirm the exact rule with your priest).',
    durationAm: 'ሁለት የተለያዩ ቀናት፦ ታኅሳስ 28 (የልደት ዋዜማ) እና ጥር 10 (የጥምቀት ዋዜማ) — ዋዜማው ቅዳሜ ወይም እሁድ ላይ ቢውል ወደ ቀድሞ ቀን የመቀየር ልማድ አለ (ትክክለኛውን ሥርዓት ከካህንዎ ያረጋግጡ)።',
    practiceEn: 'A strict single-day fast, often kept without food until later in the day.',
    practiceAm: 'ጥብቅ የአንድ ቀን ጾም ሲሆን ብዙ ጊዜ እስከ ዕለቱ መገባደጃ ድረስ ያለ ምግብ ይያዛል።',
  ),
  FastExplanation(
    nameEn: "Advent / Nativity Fast (Prophets' Fast)", nameAm: 'ጾመ ነቢያት / ጾመ ልደት',
    reasonEn: 'Prepares the faithful for the Nativity of Christ, recalling the prophets who foretold His coming and the long expectation of Israel.',
    reasonAm: 'ጌታችን ኢየሱስ ክርስቶስ መወለዱን አስቀድመው የተናገሩትን ነቢያት እየተዘከረ ለጌታ ልደት ምዕመናንን የሚያዘጋጅ ጾም።',
    durationEn: '43 days, Hidar 15 – Tahsas 28 (late November to late December)',
    durationAm: '43 ቀናት፣ ከኅዳር 15 እስከ ታኅሳስ 28',
    practiceEn: 'Abstinence from animal products, with the standard weekday fasting discipline.',
    practiceAm: 'ከእንስሳት ውጤቶች መታቀብ፣ በተለመደው የጾም ሥርዓት።',
  ),
  FastExplanation(
    nameEn: 'Fast of the Flowers (Tsige)', nameAm: 'ጾመ ጽጌ',
    reasonEn: "A season of hymns in honor of the Virgin Mary, traditionally connected to the Holy Family's flight into Egypt to escape King Herod.",
    reasonAm: 'ንዑድ እመቤታችን ማርያምን የሚያመሰግኑ ውዳሴዎች የሚቀርቡበት፣ ከሄሮድስ ስደት ጋር በተያያዘ የሚታሰብ ወቅት።',
    durationEn: 'Roughly a month, within Hidar/Tahsas before the Nativity fast — exact dates and how strictly it is kept as a dietary fast vary by local tradition, so confirm with your priest.',
    durationAm: 'በኅዳር/ታኅሳስ ወር ውስጥ ወደ አንድ ወር የሚቆይ — ትክክለኛ ቀናቱና እንደ ምግብ ጾም ምን ያህል ጥብቅ እንደሚያዝ እንደየ አጥቢያው ስለሚለያይ ከካህንዎ ያረጋግጡ።',
    practiceEn: 'Kept mainly through special hymns (Melkea) for much of the laity, alongside fasting practices that vary by tradition.',
    practiceAm: 'በአብዛኛው በምዕመናን ዘንድ በልዩ ውዳሴ (መልክዕ) የሚከበር ሲሆን፣ ከዚያ ጋር አብሮ የሚያዝ የጾም ልማድ እንደየ አጥቢያው ይለያያል።',
  ),
];

/// The named EOTC fasting periods that fall within (or overlap) the
/// given Gregorian year.
List<FastingPeriod> fastingPeriodsForYear(int gregorianYear) {
  final fasika = dateOnly(orthodoxEaster(gregorianYear));

  final lentStart = fasika.subtract(const Duration(days: 55));
  final lentEnd = fasika.subtract(const Duration(days: 1));
  final ninevehStart = lentStart.subtract(const Duration(days: 14));
  final ninevehEnd = ninevehStart.add(const Duration(days: 2));
  final apostlesStart = fasika.add(const Duration(days: 50));

  // Advent / ጾመ ነቢያት: Hidar 15 – Tahsas 28 of the Ethiopian year overlapping this Gregorian November.
  final ethYearAdvent = EthiopianCalendar.fromGregorian(DateTime(gregorianYear, 11, 15)).year;
  final adventStart = dateOnly(EthiopianCalendar.toGregorian(15, 3, ethYearAdvent));
  final adventEnd = dateOnly(EthiopianCalendar.toGregorian(28, 4, ethYearAdvent));

  // Fast of the Assumption / ጾመ ፍልሰታ: Nehase 1–15.
  final ethYearFilseta = EthiopianCalendar.fromGregorian(DateTime(gregorianYear, 8, 10)).year;
  final filsetaStart = dateOnly(EthiopianCalendar.toGregorian(1, 12, ethYearFilseta));
  final filsetaEnd = dateOnly(EthiopianCalendar.toGregorian(15, 12, ethYearFilseta));

  // Apostles' Fast ends Hamle 5 — can be skipped some years if Fasika falls
  // very late, same as real EOTC practice.
  final ethYearHawaryat = EthiopianCalendar.fromGregorian(DateTime(gregorianYear, 7, 10)).year;
  final apostlesEnd = dateOnly(EthiopianCalendar.toGregorian(5, 11, ethYearHawaryat));

  return [
    FastingPeriod(nameAmharic: 'ጾመ ነነዌ', nameEnglish: "Nineveh's Fast", start: ninevehStart, end: ninevehEnd),
    FastingPeriod(nameAmharic: 'ዐቢይ ጾም', nameEnglish: 'Great Lent', start: lentStart, end: lentEnd),
    if (!apostlesEnd.isBefore(apostlesStart))
      FastingPeriod(nameAmharic: 'ጾመ ሐዋርያት', nameEnglish: "Apostles' Fast", start: apostlesStart, end: apostlesEnd),
    FastingPeriod(nameAmharic: 'ጾመ ፍልሰታ', nameEnglish: 'Fast of the Assumption', start: filsetaStart, end: filsetaEnd),
    FastingPeriod(nameAmharic: 'ጾመ ነቢያት', nameEnglish: "Advent (Prophets' Fast)", start: adventStart, end: adventEnd),
  ];
}

/// True on the standard weekly Wed/Fri fast days, excluding the two
/// well-known no-fast windows: the 50 joyful days from Fasika to
/// Pentecost, and Nativity–Epiphany (Tahsas 29 – Tir 11).
bool isWeeklyFastDay(DateTime date) {
  final wd = date.weekday;
  if (wd != DateTime.wednesday && wd != DateTime.friday) return false;
  final d0 = dateOnly(date);
  final fasika = dateOnly(orthodoxEaster(date.year));
  final pentecost = fasika.add(const Duration(days: 49));
  if (!d0.isBefore(fasika) && !d0.isAfter(pentecost)) return false;
  final eth = EthiopianCalendar.fromGregorian(d0);
  if ((eth.month == 4 && eth.day >= 29) || (eth.month == 5 && eth.day <= 11)) return false;
  return true;
}

bool isFastingDay(DateTime date) {
  if (isWeeklyFastDay(date)) return true;
  return currentFastingPeriod(date) != null;
}

FastingPeriod? currentFastingPeriod(DateTime date) {
  for (final p in fastingPeriodsForYear(date.year)) {
    if (p.contains(date)) return p;
  }
  return null;
}

// ═══════════════════════════════════════════════
// FEAST COUNTDOWN — days remaining until the next major annual feast
// ═══════════════════════════════════════════════

class FeastCountdown {
  final String nameEn;
  final String nameAm;
  final DateTime date; // Gregorian, date-only
  final int daysRemaining; // 0 if today is the feast
  const FeastCountdown({required this.nameEn, required this.nameAm, required this.date, required this.daysRemaining});
}

/// The five major annual EOTC feasts theming/countdown features care about,
/// as fixed Ethiopian-calendar (month, day) pairs. Fasika (Easter) is
/// handled separately below since it's a movable feast computed via
/// [orthodoxEaster] rather than a fixed day.
const List<List<Object>> _majorFixedFeasts = [
  [1, 17, 'Meskel (Finding of the True Cross)', 'መስቀል'],
  [4, 29, 'Genna (Ethiopian Christmas)', 'ገና'],
  [5, 11, 'Timkat (Epiphany)', 'ጥምቀት'],
  [12, 16, 'Filseta (Assumption of Mary)', 'ፍልሰታ'],
];

/// Nearest future Gregorian occurrence of a fixed Ethiopian-calendar
/// (month, day), searching this Ethiopian year and next so it always
/// finds something regardless of where in the year "today" falls.
DateTime _nearestFutureEthiopianAnniversary(int month, int day, DateTime today) {
  final ethYear = EthiopianCalendar.today().year;
  final thisYear = dateOnly(EthiopianCalendar.toGregorian(day, month, ethYear));
  if (!thisYear.isBefore(today)) return thisYear;
  return dateOnly(EthiopianCalendar.toGregorian(day, month, ethYear + 1));
}

/// The next of the five major annual feasts (ገና/ጥምቀት/ፋሲካ/መስቀል/ፍልሰታ). If
/// today is one of them, it's returned with daysRemaining == 0.
FeastCountdown nextMajorFeast({DateTime? from}) {
  final today = dateOnly(from ?? DateTime.now());
  final candidates = <FeastCountdown>[];
  for (final f in _majorFixedFeasts) {
    final date = _nearestFutureEthiopianAnniversary(f[0] as int, f[1] as int, today);
    candidates.add(FeastCountdown(nameEn: f[2] as String, nameAm: f[3] as String, date: date, daysRemaining: date.difference(today).inDays));
  }
  var fasika = dateOnly(orthodoxEaster(today.year));
  if (fasika.isBefore(today)) fasika = dateOnly(orthodoxEaster(today.year + 1));
  candidates.add(FeastCountdown(nameEn: 'Fasika (Easter)', nameAm: 'ፋሲካ', date: fasika, daysRemaining: fasika.difference(today).inDays));
  candidates.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
  return candidates.first;
}
