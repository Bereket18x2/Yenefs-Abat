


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
  PenanceItem({
    required this.type, required this.amharic, required this.icon,
    required this.totalCount, required this.completedCount,
    required this.frequency, this.finished = false,
    String? id, this.reminderEnabled = false, this.reminderHour, this.reminderMinute,
  }) : id = id ?? '${DateTime.now().microsecondsSinceEpoch}';
  Map<String, dynamic> toJson() => {
    'type': type, 'amharic': amharic, 'icon': icon,
    'totalCount': totalCount, 'completedCount': completedCount,
    'frequency': frequency, 'finished': finished,
    'id': id, 'reminderEnabled': reminderEnabled,
    'reminderHour': reminderHour, 'reminderMinute': reminderMinute,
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
  );
}
