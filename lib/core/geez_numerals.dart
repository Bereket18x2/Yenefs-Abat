/// Converts a positive integer (1–9999) to Ge'ez (Ethiopic) numerals,
/// e.g. 13 → ፲፫, 2019 → ፳፻፲፱. Returns the Western digits for values
/// outside that range rather than throwing, since it is display-only.
String toGeezNumeral(int n) {
  if (n < 1 || n > 9999) return '$n';
  const ones = ['', '፩', '፪', '፫', '፬', '፭', '፮', '፯', '፰', '፱'];
  const tens = ['', '፲', '፳', '፴', '፵', '፶', '፷', '፸', '፹', '፺'];
  String pair(int v) => '${tens[v ~/ 10]}${ones[v % 10]}';
  final high = n ~/ 100;
  final low = n % 100;
  if (high == 0) return pair(low);
  return '${high == 1 ? '' : pair(high)}፻${pair(low)}';
}

/// Amharic weekday names indexed by DateTime.weekday - 1 (Monday first).
const List<String> amharicWeekdays = ['ሰኞ', 'ማክሰኞ', 'ረቡዕ', 'ሐሙስ', 'ዓርብ', 'ቅዳሜ', 'እሁድ'];

/// Short English month names indexed by DateTime.month - 1.
const List<String> englishMonthsShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// English weekday names indexed by DateTime.weekday - 1.
const List<String> englishWeekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
