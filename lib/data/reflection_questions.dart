import 'dart:async';
import 'dart:convert';
import 'dart:math';


import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// REFLECTION GATE — a gentle pause before leaving a focus session early
//
// Never a punishment: 3 short faith-teaching questions (random from a pool
// of 20, with the answer explained either way), then 2 private
// self-screening prompts saved only to the user's own journal. An "urgent
// exit" is always available — this creates a mindful pause, not a trap.
// ═══════════════════════════════════════════════

class FocusReflectionQuestion {
  final String questionEn, questionAm;
  final List<String> optionsEn, optionsAm;
  final int correctIndex;
  final String explanationEn, explanationAm;
  const FocusReflectionQuestion({
    required this.questionEn, required this.questionAm,
    required this.optionsEn, required this.optionsAm,
    required this.correctIndex, required this.explanationEn, required this.explanationAm,
  });
}

const List<FocusReflectionQuestion> focusReflectionQuestionPool = [
  FocusReflectionQuestion(
    questionEn: "Who did Christ tell to \"feed my sheep\"?", questionAm: '"በጎቼን ጠብቅ" የተባለው ማን ነው?',
    optionsEn: ['Peter', 'John', 'James', 'Paul'], optionsAm: ['ጴጥሮስ', 'ዮሐንስ', 'ያዕቆብ', 'ጳውሎስ'],
    correctIndex: 0,
    explanationEn: 'After the Resurrection, Christ asked Peter three times if he loved Him, and each time charged him: "Feed my sheep" (John 21:15-17).',
    explanationAm: 'ከትንሣኤ በኋላ ጌታ ጴጥሮስን ሦስት ጊዜ ይወደው እንደ ሆነ ጠየቀው፣ በእያንዳንዱም ጊዜ "በጎቼን ጠብቅ" አለው (ዮሐንስ ፳፩፥፲፭-፲፯)።',
  ),
  FocusReflectionQuestion(
    questionEn: 'Which fast commemorates the Assumption of the Virgin Mary?', questionAm: 'የእመቤታችንን ፍልሰት የሚዘክረው ጾም የትኛው ነው?',
    optionsEn: ["Nineveh's Fast", 'Fast of the Assumption (Filseta)', 'Great Lent', 'Advent'], optionsAm: ['ጾመ ነነዌ', 'ጾመ ፍልሰታ', 'ዐቢይ ጾም', 'ጾመ ነቢያት'],
    correctIndex: 1,
    explanationEn: 'ጾመ ፍልሰታ (Filseta), from Nehase 1-15, commemorates the falling asleep and assumption of the Virgin Mary.',
    explanationAm: 'ጾመ ፍልሰታ ከነሐሴ ፩ እስከ ፲፭ የሚፈጸም ሲሆን የእመቤታችንን ማረፍና ፍልሰት ይዘክራል።',
  ),
  FocusReflectionQuestion(
    questionEn: 'What does ንስሐ (nesiha) mean?', questionAm: 'ንስሐ ማለት ምን ማለት ነው?',
    optionsEn: ['Fasting', 'Repentance', 'Prayer', 'Almsgiving'], optionsAm: ['ጾም', 'ንስሐ (ኃጢአትን መተው)', 'ጸሎት', 'ምጽዋት'],
    correctIndex: 1,
    explanationEn: 'ንስሐ means repentance — turning away from sin and back to God, prepared for through confession with a spiritual father.',
    explanationAm: 'ንስሐ ማለት ከኃጢአት ተመልሶ ወደ እግዚአብሔር መመለስ ማለት ነው፤ ይህም ከነፍስ አባት ጋር በንስሐ አማካኝነት ይዘጋጃል።',
  ),
  FocusReflectionQuestion(
    questionEn: 'How many days is Great Lent (ዐቢይ ጾም), including Holy Week?', questionAm: 'ዐቢይ ጾም ከሰሙነ ሕማማት ጋር ስንት ቀናት ነው?',
    optionsEn: ['40', '55', '15', '30'], optionsAm: ['፵', '፶፭', '፲፭', '፴'],
    correctIndex: 1,
    explanationEn: 'The EOTC counts Great Lent as 55 days: 40 days of Lent plus Holy Week, in remembrance of Christ\'s 40-day fast.',
    explanationAm: 'ዐቢይ ጾም ፶፭ ቀናት ሲሆን ፵ ቀናት ዐቢይ ጾም እና ሰሙነ ሕማማትን ያካትታል፤ ይህም የጌታን የ፵ ቀን ጾም ለማሰብ ነው።',
  ),
  FocusReflectionQuestion(
    questionEn: 'What does መስቀል (Meskel) commemorate?', questionAm: 'መስቀል የሚዘክረው ምንድን ነው?',
    optionsEn: ['The Baptism of Christ', 'The Finding of the True Cross', 'The Nativity', 'The Ascension'], optionsAm: ['የጌታን ጥምቀት', 'የመስቀሉን መገኘት', 'ልደተ ክርስቶስን', 'ዕርገትን'],
    correctIndex: 1,
    explanationEn: 'መስቀል celebrates the finding of the True Cross by Empress Helena in the 4th century.',
    explanationAm: 'መስቀል በ፬ኛው ክፍለ ዘመን ንግሥት ዕሌኒ የክርስቶስን መስቀል ያገኙበትን መታሰቢያ ያከብራል።',
  ),
  FocusReflectionQuestion(
    questionEn: 'What does ጥምቀት (Timkat) celebrate?', questionAm: 'ጥምቀት የሚያከብረው ምንድን ነው?',
    optionsEn: ['The Baptism of Christ', 'Easter', 'Pentecost', 'Palm Sunday'], optionsAm: ['የጌታን ጥምቀት', 'ትንሣኤን', 'ጰራቅሊጦስን', 'ሆሣዕናን'],
    correctIndex: 0,
    explanationEn: 'ጥምቀት (Epiphany) celebrates Christ\'s baptism in the Jordan River by John the Baptist.',
    explanationAm: 'ጥምቀት ጌታችን በዮርዳኖስ ወንዝ በመጥምቁ ዮሐንስ እጅ የተጠመቀበትን ያከብራል።',
  ),
  FocusReflectionQuestion(
    questionEn: 'On which two weekdays do EOTC faithful traditionally fast?', questionAm: 'የኦርቶዶክስ ተዋሕዶ ምዕመናን በሳምንት በየትኞቹ ሁለት ቀናት ይጾማሉ?',
    optionsEn: ['Monday & Thursday', 'Wednesday & Friday', 'Tuesday & Saturday', 'Sunday & Friday'], optionsAm: ['ሰኞና ሐሙስ', 'ረቡዕና ዓርብ', 'ማክሰኞና ቅዳሜ', 'እሑድና ዓርብ'],
    correctIndex: 1,
    explanationEn: 'Wednesday recalls the betrayal of Christ; Friday recalls His crucifixion.',
    explanationAm: 'ረቡዕ ጌታ የተከዳበት ቀን ሲሆን ዓርብ ደግሞ የተሰቀለበት ቀን ነው።',
  ),
  FocusReflectionQuestion(
    questionEn: 'What is Enkutatash (እንቁጣጣሽ)?', questionAm: 'እንቁጣጣሽ ምንድን ነው?',
    optionsEn: ['The Ethiopian New Year', 'A fasting period', 'A saint\'s feast', 'The Epiphany'], optionsAm: ['የኢትዮጵያ አዲስ ዓመት', 'የጾም ወቅት', 'የቅዱስ በዓል', 'ጥምቀት'],
    correctIndex: 0,
    explanationEn: 'እንቁጣጣሽ, on Meskerem 1, marks the Ethiopian New Year.',
    explanationAm: 'እንቁጣጣሽ በመስከረም ፩ የሚከበር የኢትዮጵያ አዲስ ዓመት ነው።',
  ),
  FocusReflectionQuestion(
    questionEn: 'What is ፋሲካ (Fasika)?', questionAm: 'ፋሲካ ምንድን ነው?',
    optionsEn: ['Christmas', 'Easter (Pascha)', 'Pentecost', 'Epiphany'], optionsAm: ['ገና', 'ትንሣኤ', 'ጰራቅሊጦስ', 'ጥምቀት'],
    correctIndex: 1,
    explanationEn: 'ፋሲካ is the Feast of the Resurrection — the greatest feast of the Church year.',
    explanationAm: 'ፋሲካ የትንሣኤ በዓል ሲሆን ከዓመታዊ በዓላት ሁሉ የላቀው ነው።',
  ),
  FocusReflectionQuestion(
    questionEn: 'Who baptized Jesus Christ?', questionAm: 'ጌታ ኢየሱስ ክርስቶስን ያጠመቀው ማን ነው?',
    optionsEn: ['Peter', 'John the Baptist', 'Paul', 'Andrew'], optionsAm: ['ጴጥሮስ', 'መጥምቁ ዮሐንስ', 'ጳውሎስ', 'እንድርያስ'],
    correctIndex: 1,
    explanationEn: 'John the Baptist baptized Christ in the Jordan River, an event celebrated at Timkat.',
    explanationAm: 'መጥምቁ ዮሐንስ ጌታን በዮርዳኖስ ወንዝ አጠመቀው፤ ይህም በጥምቀት በዓል ይታሰባል።',
  ),
  FocusReflectionQuestion(
    questionEn: 'What does ቅዳሴ (Kidase) refer to?', questionAm: 'ቅዳሴ ምን ማለት ነው?',
    optionsEn: ['The Divine Liturgy', 'A fasting period', 'A saint\'s biography', 'A church building'], optionsAm: ['ቅዳሴ (ቅዱስ ቁርባን)', 'የጾም ወቅት', 'የቅዱሳን ገድል', 'ቤተ ክርስቲያን'],
    correctIndex: 0,
    explanationEn: 'ቅዳሴ is the Divine Liturgy, the central service of Holy Communion.',
    explanationAm: 'ቅዳሴ የቅዱስ ቁርባን ማዕከላዊ ሥርዓተ አምልኮ ነው።',
  ),
  FocusReflectionQuestion(
    questionEn: 'What does the ስንክሳር (Synaxarium) contain?', questionAm: 'ስንክሳር ምን ይይዛል?',
    optionsEn: ['Church laws', 'Daily lives of saints', 'Hymns', 'Fasting rules'], optionsAm: ['የቤተ ክርስቲያን ሕግጋት', 'የቅዱሳን ገድላት በየዕለቱ', 'መዝሙራት', 'የጾም ሥርዓት'],
    correctIndex: 1,
    explanationEn: 'The Synaxarium gives a short life or commemoration of a saint for every day of the year.',
    explanationAm: 'ስንክሳር ለዓመቱ ለእያንዳንዱ ቀን የቅዱሳንን ገድል በአጭሩ ያቀርባል።',
  ),
  FocusReflectionQuestion(
    questionEn: 'What is ውዳሴ ማርያም (Wudase Mariam)?', questionAm: 'ውዳሴ ማርያም ምንድን ነው?',
    optionsEn: ['A hymn of praise to the Virgin Mary', 'A fasting period', 'A feast day', 'A confession prayer'], optionsAm: ['ለእመቤታችን የምስጋና ጸሎት', 'የጾም ወቅት', 'የበዓል ቀን', 'የንስሐ ጸሎት'],
    correctIndex: 0,
    explanationEn: 'ውዳሴ ማርያም is a daily hymn of praise to the Theotokos, one for each day of the week.',
    explanationAm: 'ውዳሴ ማርያም ለእመቤታችን በየቀኑ የሚደገም የምስጋና ጸሎት ነው፤ ለሳምንቱ ለእያንዳንዱ ቀን የተለየ አለው።',
  ),
  FocusReflectionQuestion(
    questionEn: 'How many major fasting periods does the EOTC observe in a year?', questionAm: 'የኦርቶዶክስ ተዋሕዶ ቤተ ክርስቲያን በዓመት ስንት ዋና ዋና አጽዋማት ትይዛለች?',
    optionsEn: ['2', '4', '7', '10'], optionsAm: ['፪', '፬', '፯', '፲'],
    correctIndex: 2,
    explanationEn: 'The EOTC observes seven major fasts, including Great Lent, the Apostles\' Fast, and Filseta.',
    explanationAm: 'ቤተ ክርስቲያኒቱ ሰባት ዋና ዋና አጽዋማትን ትይዛለች፣ ከእነዚህም ዐቢይ ጾም፣ ጾመ ሐዋርያት እና ጾመ ፍልሰታ ይገኙበታል።',
  ),
  FocusReflectionQuestion(
    questionEn: 'What does "Abba" mean when addressing a priest?', questionAm: 'ካህንን ሲጠሩ "አባ" ማለት ምን ማለት ነው?',
    optionsEn: ['Brother', 'Father', 'Teacher', 'Elder'], optionsAm: ['ወንድም', 'አባት', 'መምህር', 'ሽማግሌ'],
    correctIndex: 1,
    explanationEn: '"Abba" (አባ) means "Father" — a title of spiritual fatherhood, not just seniority.',
    explanationAm: '"አባ" ማለት "አባት" ማለት ነው — የመንፈሳዊ አባትነት ማዕረግ እንጂ የዕድሜ ብቻ አይደለም።',
  ),
  FocusReflectionQuestion(
    questionEn: 'Which saint is closely associated with founding Ethiopian monasteries, commemorated as አቡነ ተክለ ሃይማኖት?', questionAm: 'ገዳማትን በመመሥረት የሚታወቀው አቡነ ተክለ ሃይማኖት ማን ናቸው ተብሎ ይታሰባል?',
    optionsEn: ['Saint George', 'Saint Tekle Haymanot', 'Saint Yared', 'Saint Gabriel'], optionsAm: ['ቅዱስ ጊዮርጊስ', 'አቡነ ተክለ ሃይማኖት', 'ቅዱስ ያሬድ', 'ቅዱስ ገብርኤል'],
    correctIndex: 1,
    explanationEn: 'አቡነ ተክለ ሃይማኖት is remembered for his life of prayer and his role in founding and reviving Ethiopian monasticism.',
    explanationAm: 'አቡነ ተክለ ሃይማኖት በጸሎት ሕይወታቸውና ገዳማትን በማቋቋም በኢትዮጵያ ገዳማዊነት ትልቅ ስፍራ አላቸው።',
  ),
  FocusReflectionQuestion(
    questionEn: 'Who composed the traditional hymnody still chanted in the EOTC today?', questionAm: 'ዛሬም በቤተ ክርስቲያናችን የሚዘመረውን ዜማ የደረሱት ማን ናቸው?',
    optionsEn: ['Saint Yared', 'Saint Frumentius', 'Saint Gabra Manfas Qeddus', 'Abune Aregawi'], optionsAm: ['ቅዱስ ያሬድ', 'አባ ሰላማ', 'ገብረ መንፈስ ቅዱስ', 'አቡነ አረጋዊ'],
    correctIndex: 0,
    explanationEn: 'ቅዱስ ያሬድ composed the Zema (traditional chant) that remains central to EOTC worship.',
    explanationAm: 'ቅዱስ ያሬድ ለቤተ ክርስቲያናችን ማዕከላዊ የሆነውን ዜማ ደረሱ።',
  ),
  FocusReflectionQuestion(
    questionEn: 'What is the primary purpose of confession (ንስሐ) in the EOTC?', questionAm: 'የንስሐ ዓላማ በዋነኝነት ምንድን ነው?',
    optionsEn: ['Public punishment', 'Reconciliation with God through a spiritual father', 'A yearly formality', 'Replacing prayer'], optionsAm: ['ለሕዝብ ቅጣት', 'በነፍስ አባት አማካኝነት ከእግዚአብሔር ጋር መታረቅ', 'የዓመት አንድ ጊዜ ግዴታ ብቻ', 'ጸሎትን መተካት'],
    correctIndex: 1,
    explanationEn: 'Confession is a private, healing reconciliation with God, guided by a spiritual father — not a public or shameful act.',
    explanationAm: 'ንስሐ በነፍስ አባት እየተመራ ከእግዚአብሔር ጋር በሚስጥር የሚደረግ የፈውስ ዕርቅ ነው እንጂ የሕዝብ ወይም የውርደት ተግባር አይደለም።',
  ),
  FocusReflectionQuestion(
    questionEn: 'What does ሥላሴ (Selassie) refer to?', questionAm: 'ሥላሴ ምን ማለት ነው?',
    optionsEn: ['The Holy Trinity', 'The Holy Spirit alone', 'A church name only', 'An angel'], optionsAm: ['ቅድስት ሥላሴ', 'መንፈስ ቅዱስ ብቻ', 'የቤተ ክርስቲያን ስም ብቻ', 'መልአክ'],
    correctIndex: 0,
    explanationEn: 'ሥላሴ means the Holy Trinity — Father, Son, and Holy Spirit, one God in three Persons.',
    explanationAm: 'ሥላሴ ማለት አብ፣ ወልድ፣ መንፈስ ቅዱስ በአንድነት የሚመለኩበት ሦስትነት ማለት ነው።',
  ),
];

class SelfScreeningPrompt {
  final String textEn, textAm;
  const SelfScreeningPrompt({required this.textEn, required this.textAm});
}

const List<SelfScreeningPrompt> selfScreeningPromptPool = [
  SelfScreeningPrompt(textEn: 'Why are you leaving your prayer time early?', textAm: 'ለምን ከጸሎት ጊዜዎ ቀድመው እየወጡ ነው?'),
  SelfScreeningPrompt(textEn: 'How is your heart right now?', textAm: 'አሁን ልብዎ እንዴት ነው?'),
  SelfScreeningPrompt(textEn: 'What is pulling your attention away?', textAm: 'ትኩረትዎን የሚስበው ምንድን ነው?'),
  SelfScreeningPrompt(textEn: 'Is there anything weighing on you today?', textAm: 'ዛሬ የሚያስጨንቅዎት ነገር አለ?'),
  SelfScreeningPrompt(textEn: 'What would help you return to this moment of prayer another time?', textAm: 'ወደዚህ የጸሎት ጊዜ ዳግም ለመመለስ የሚረዳዎት ምንድን ነው?'),
];

/// One journal entry. Two kinds share the same encrypted list
/// (`reflection_journal`):
/// - Focus Mode reflections: [answers] to the session's questions.
/// - Free writing: an optional [title] and an unrestricted [body] (any
///   language, multiline), created and edited from the Reflection Journal.
class ReflectionJournalEntry {
  final DateTime date;
  final int sessionMinutes;
  final int minutesCompleted;
  final List<Map<String, String>> answers; // [{'prompt': ..., 'answer': ...}]
  /// Stable identity for editing/deleting. Older entries had none; one is
  /// assigned (and persisted) the first time the journal is loaded.
  final String id;
  final String title;
  final String body;
  final DateTime? updatedAt;
  const ReflectionJournalEntry({
    required this.date, required this.sessionMinutes, required this.minutesCompleted, required this.answers,
    this.id = '', this.title = '', this.body = '', this.updatedAt,
  });

  bool get isFreeWriting => answers.isEmpty;

  ReflectionJournalEntry copyWith({String? id, String? title, String? body, DateTime? updatedAt}) => ReflectionJournalEntry(
    date: date, sessionMinutes: sessionMinutes, minutesCompleted: minutesCompleted, answers: answers,
    id: id ?? this.id, title: title ?? this.title, body: body ?? this.body, updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(), 'sessionMinutes': sessionMinutes, 'minutesCompleted': minutesCompleted, 'answers': answers,
    if (id.isNotEmpty) 'id': id,
    if (title.isNotEmpty) 'title': title,
    if (body.isNotEmpty) 'body': body,
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
  };
  factory ReflectionJournalEntry.fromJson(Map<String, dynamic> j) => ReflectionJournalEntry(
    date: DateTime.tryParse(j['date'] ?? '') ?? DateTime.now(),
    sessionMinutes: j['sessionMinutes'] ?? 0,
    minutesCompleted: j['minutesCompleted'] ?? 0,
    answers: (j['answers'] as List? ?? []).map((e) => Map<String, String>.from(e as Map)).toList(),
    id: j['id'] as String? ?? '',
    title: j['title'] as String? ?? '',
    body: j['body'] as String? ?? '',
    updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? ''),
  );
}

String _newJournalId() => '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}';

/// All entries (oldest first, as stored). Entries saved before ids existed
/// get one, and the list is re-saved so ids stay stable.
Future<List<ReflectionJournalEntry>> loadReflectionJournal() async {
  final prefs = await ProtectedStore.load();
  final raw = prefs.getString('reflection_journal');
  if (raw == null) return [];
  var changed = false;
  final list = <ReflectionJournalEntry>[];
  for (final e in jsonDecode(raw) as List) {
    var entry = ReflectionJournalEntry.fromJson(Map<String, dynamic>.from(e as Map));
    if (entry.id.isEmpty) { entry = entry.copyWith(id: _newJournalId()); changed = true; }
    list.add(entry);
  }
  if (changed) await prefs.setString('reflection_journal', jsonEncode(list.map((e) => e.toJson()).toList()));
  return list;
}

Future<void> _storeReflectionJournal(List<ReflectionJournalEntry> list) async {
  final prefs = await ProtectedStore.load();
  await prefs.setString('reflection_journal', jsonEncode(list.map((e) => e.toJson()).toList()));
}

Future<void> saveReflectionJournalEntry(ReflectionJournalEntry entry) async {
  final list = await loadReflectionJournal();
  list.add(entry.id.isEmpty ? entry.copyWith(id: _newJournalId()) : entry);
  await _storeReflectionJournal(list);
}

/// Creates or replaces (by id) an entry; returns the stored entry.
Future<ReflectionJournalEntry> upsertReflectionJournalEntry(ReflectionJournalEntry entry) async {
  final list = await loadReflectionJournal();
  final stored = entry.id.isEmpty ? entry.copyWith(id: _newJournalId()) : entry;
  final i = list.indexWhere((e) => e.id == stored.id);
  if (i >= 0) {
    list[i] = stored;
  } else {
    list.add(stored);
  }
  await _storeReflectionJournal(list);
  return stored;
}

Future<void> deleteReflectionJournalEntry(String id) async {
  final list = await loadReflectionJournal();
  list.removeWhere((e) => e.id == id);
  await _storeReflectionJournal(list);
}
