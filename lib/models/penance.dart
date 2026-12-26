


// ═══════════════════════════════════════════════
// PENANCE DATA
// ═══════════════════════════════════════════════

class PenanceType {
  final String name;
  final String amharic;
  final String icon;
  PenanceType(this.name, this.amharic, this.icon);
}

final List<PenanceType> penanceTypes = [
  PenanceType('Segdet (Prostrations)', 'ስግደት', '🙇'),
  PenanceType('Fasting', 'ጾም', '🕊'),
  PenanceType('Reading Psalms (Dawit)', 'መዝሙረ ዳዊት ማንበብ', '📖'),
  PenanceType('Reading Prayers', 'ጸሎት ማንበብ', '🙏'),
  PenanceType('Attending Liturgy (Qidase)', 'ቅዳሴ መካፈል', '⛪'),
  PenanceType('Almsgiving', 'ምጽዋት መስጠት', '🤲'),
  PenanceType('Pilgrimage', 'ጉዞ ወደ ቅዱስ ቦታ', '🚶'),
  PenanceType('Abstinence from meat', 'ከስጋ መታቀብ', '🥬'),
  PenanceType('Night Vigil Prayer', 'የሌሊት ጸሎት', '🌙'),
  PenanceType('Reciting Wudase Mariam', 'ውዳሴ ማርያም ማንበብ', '✝️'),
];

class PenanceItem {
  String type;
  String amharic;
  String icon;
  int totalCount;
  int completedCount;
  String frequency;
  bool finished;
  String id;
  bool reminderEnabled;
  int? reminderHour;
  int? reminderMinute;
  /// Optional schedule for Daily/Weekly penance (date-only, inclusive).
  /// Records saved before Phase 2 have none and behave exactly as before.
  DateTime? startDate;
  DateTime? endDate;
  PenanceItem({
    required this.type, required this.amharic, required this.icon,
    required this.totalCount, required this.completedCount,
    required this.frequency, this.finished = false,
    String? id, this.reminderEnabled = false, this.reminderHour, this.reminderMinute,
    DateTime? startDate, DateTime? endDate,
  }) : id = id ?? '${DateTime.now().microsecondsSinceEpoch}',
       startDate = startDate == null ? null : penanceDay(startDate),
       endDate = endDate == null ? null : penanceDay(endDate);

  bool get hasSchedule => startDate != null && endDate != null;
  bool get isWeekly => frequency == 'Weekly';

  /// Where [today] falls in the schedule (always active without one).
  PenanceScheduleStatus statusOn(DateTime today) {
    if (!hasSchedule) return PenanceScheduleStatus.active;
    final d = penanceDay(today);
    if (d.isBefore(startDate!)) return PenanceScheduleStatus.notStarted;
    if (d.isAfter(endDate!)) return PenanceScheduleStatus.ended;
    return PenanceScheduleStatus.active;
  }
  Map<String, dynamic> toJson() => {
    'type': type, 'amharic': amharic, 'icon': icon,
    'totalCount': totalCount, 'completedCount': completedCount,
    'frequency': frequency, 'finished': finished,
    'id': id, 'reminderEnabled': reminderEnabled,
    'reminderHour': reminderHour, 'reminderMinute': reminderMinute,
    if (startDate != null) 'startDate': penanceDateKey(startDate!),
    if (endDate != null) 'endDate': penanceDateKey(endDate!),
  };
  // NOTE: 'id' falls back to a freshly-generated value when absent so
  // PenanceItem lists saved before this field existed still load fine —
  // callers that mutate an old-shape list should re-save promptly so the
  // generated id becomes permanent instead of regenerating every launch.
  factory PenanceItem.fromJson(Map<String, dynamic> j) => PenanceItem(
    type: j['type'], amharic: j['amharic'], icon: j['icon'],
    totalCount: j['totalCount'], completedCount: j['completedCount'],
    frequency: j['frequency'], finished: j['finished'] ?? false,
    id: j['id'] as String?,
    reminderEnabled: j['reminderEnabled'] ?? false,
    reminderHour: j['reminderHour'] as int?,
    reminderMinute: j['reminderMinute'] as int?,
    startDate: DateTime.tryParse(j['startDate'] as String? ?? ''),
    endDate: DateTime.tryParse(j['endDate'] as String? ?? ''),
  );
}

enum PenanceScheduleStatus { notStarted, active, ended }

/// Date-only (local midnight).
DateTime penanceDay(DateTime d) => DateTime(d.year, d.month, d.day);

String penanceDateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Number of calendar days in an inclusive range.
int penanceRangeDays(DateTime start, DateTime end) =>
    DateTime.utc(end.year, end.month, end.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays + 1;

/// Validates an optional Daily/Weekly schedule. Returns a bilingual error
/// message, or null when the schedule is acceptable.
String? validatePenanceSchedule({
  required String frequency,
  required DateTime? start,
  required DateTime? end,
  required DateTime today,
  bool isNewItem = true,
}) {
  if (start == null && end == null) return null; // schedule is optional
  if (frequency != 'Daily' && frequency != 'Weekly') {
    return 'Dates apply only to daily or weekly penance. · ቀናት የሚመለከቱት የዕለት ወይም የሳምንት ቀኖናን ብቻ ነው።';
  }
  if (start == null || end == null) {
    return 'Choose both a start date and an end date. · የመጀመሪያና የመጨረሻ ቀን ይምረጡ።';
  }
  final s = penanceDay(start), e = penanceDay(end), t = penanceDay(today);
  if (e.isBefore(s)) {
    return 'The end date must be on or after the start date. · የመጨረሻው ቀን ከመጀመሪያው ቀን በፊት መሆን የለበትም።';
  }
  if (isNewItem && e.isBefore(t)) {
    return 'The end date has already passed. · የመጨረሻው ቀን አልፏል።';
  }
  final days = penanceRangeDays(s, e);
  if (frequency == 'Weekly' && days < 7) {
    return 'A weekly penance needs a range of at least one week. · የሳምንት ቀኖና ቢያንስ አንድ ሳምንት ያስፈልገዋል።';
  }
  if (days > 5 * 366) {
    return 'That range is longer than five years — please check the dates. · እባክዎ ቀናቱን ያረጋግጡ።';
  }
  return null;
}
