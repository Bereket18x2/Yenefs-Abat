import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yenefs_abat/main.dart';

void main() {
  group('sins list (sins_amharic_english.pdf)', () {
    test('has all 71 entries, numbered 1–71, each bilingual with references', () {
      expect(sins, hasLength(71));
      expect(sins.map((s) => s.number), List.generate(71, (i) => i + 1));
      for (final s in sins) {
        expect(s.amharic.trim(), isNotEmpty, reason: '#${s.number}');
        expect(s.english.trim(), isNotEmpty, reason: '#${s.number}');
        expect(s.referenceAm.trim(), isNotEmpty, reason: '#${s.number}');
        expect(s.referenceEn.trim(), isNotEmpty, reason: '#${s.number}');
        expect(s.amharic.contains('*') || s.english.contains('*'), isFalse, reason: 'asterisk is a flag, not text');
      }
    });

    test('asterisks match the source exactly and the explanation is present in both languages', () {
      expect([for (final s in sins) if (s.indirect) s.number], [11, 13, 17, 28, 29, 51, 66, 67]);
      expect(sinsAsteriskNoteEn, startsWith('* Not named directly in the verse'));
      expect(sinsAsteriskNoteAm, startsWith('* ምልክት ያለባቸው'));
      expect(sinsAsteriskNoteAm, contains('ጋር ያመሳክሩ።'));
    });

    test('spot-check entries against the PDF', () {
      final first = sins.first, last = sins.last, sexBeforeMarriage = sins[64];
      expect([first.amharic, first.english, first.referenceAm, first.referenceEn],
          ['ክህደት', 'Apostasy', 'ማቴ 10፥33፤ 2ኛ ጴጥ 2፥1', 'Matt 10:33; 2 Pet 2:1']);
      expect([last.amharic, last.english, last.referenceEn], ['እንስሳትን ማሠቃየት', 'Cruelty to animals', 'Prov 12:10']);
      expect(sexBeforeMarriage.referenceEn, '1 Cor 7:2, 8-9; Deut 22:20-21');
    });

    test('the previous list is kept intact for migrating old drafts', () {
      expect(legacySins, hasLength(28));
      expect(legacySins.first.amharic, 'ዝሙት');
    });
  });

  group('penance schedule', () {
    final today = DateTime(2026, 12, 26);

    test('validation', () {
      String? v(String f, DateTime? s, DateTime? e, {bool isNew = true}) =>
          validatePenanceSchedule(frequency: f, start: s, end: e, today: today, isNewItem: isNew);
      expect(v('Daily', null, null), isNull, reason: 'dates are optional');
      expect(v('Daily', DateTime(2026, 12, 26), null), contains('both'));
      expect(v('Daily', DateTime(2026, 12, 30), DateTime(2026, 12, 29)), contains('on or after'));
      expect(v('Daily', DateTime(2026, 12, 1), DateTime(2026, 12, 20)), contains('already passed'));
      expect(v('Daily', DateTime(2026, 12, 1), DateTime(2026, 12, 20), isNew: false), isNull,
          reason: 'existing records may keep a finished range');
      expect(v('Weekly', DateTime(2026, 12, 26), DateTime(2026, 12, 31)), contains('at least one week'), reason: '6 days');
      expect(v('Weekly', DateTime(2026, 12, 26), DateTime(2027, 1, 1)), isNull, reason: '26 Dec–1 Jan inclusive is 7 days');
      expect(v('Weekly', DateTime(2026, 12, 26, 20), DateTime(2027, 1, 1, 1)), isNull, reason: 'times of day are ignored');
      expect(v('Once total', DateTime(2026, 12, 26), DateTime(2027, 1, 2)), contains('daily or weekly'));
      expect(v('Daily', DateTime(2026, 12, 26), DateTime(2032, 1, 1)), contains('five years'));
      expect(v('Daily', DateTime(2026, 12, 26), DateTime(2026, 12, 26)), isNull, reason: 'single day is valid');
    });

    PenanceItem item({String freq = 'Daily', DateTime? start, DateTime? end, bool finished = false}) => PenanceItem(
      type: 'Synthetic', amharic: 'ሙከራ', icon: '•', totalCount: 10, completedCount: 0, frequency: freq,
      finished: finished, id: 'synthetic', reminderEnabled: true, reminderHour: 6, reminderMinute: 30,
      startDate: start, endDate: end,
    );

    test('reminders start on the start date and stop after the end date', () {
      final now = DateTime(2026, 12, 26, 9);
      expect(nextPenanceReminder(item(start: DateTime(2027, 1, 5), end: DateTime(2027, 1, 20)), now), DateTime(2027, 1, 5, 6, 30));
      expect(nextPenanceReminder(item(start: DateTime(2026, 12, 20), end: DateTime(2027, 1, 20)), now), DateTime(2026, 12, 27, 6, 30),
          reason: "today's 06:30 already passed");
      expect(nextPenanceReminder(item(start: DateTime(2026, 12, 1), end: DateTime(2026, 12, 25)), now), isNull, reason: 'ended');
      expect(nextPenanceReminder(item(start: DateTime(2026, 12, 20), end: DateTime(2026, 12, 26)), now), isNull,
          reason: 'last day already past its time');
      expect(nextPenanceReminder(item(finished: true), now), isNull);
    });

    test('weekly penance repeats on the start date weekday', () {
      final now = DateTime(2026, 12, 26, 9); // Saturday
      final start = DateTime(2026, 12, 22); // Tuesday
      final next = nextPenanceReminder(item(freq: 'Weekly', start: start, end: DateTime(2027, 2, 1)), now)!;
      expect(next.weekday, DateTime.tuesday);
      expect(next, DateTime(2026, 12, 29, 6, 30));
    });

    test('records without dates keep the original daily behaviour', () {
      final now = DateTime(2026, 12, 26, 5);
      expect(nextPenanceReminder(item(freq: 'Weekly'), now), DateTime(2026, 12, 26, 6, 30));
      expect(item().statusOn(now), PenanceScheduleStatus.active);
    });

    test('JSON keeps dates and still reads records saved before Phase 2', () {
      final legacy = PenanceItem.fromJson({
        'type': 'Segdet', 'amharic': 'ስግደት', 'icon': '🙇', 'totalCount': 100, 'completedCount': 4,
        'frequency': 'Daily', 'finished': false, 'id': 'old', 'reminderEnabled': true, 'reminderHour': 6, 'reminderMinute': 0,
      });
      expect(legacy.hasSchedule, isFalse);
      expect(legacy.completedCount, 4);

      final dated = item(start: DateTime(2027, 1, 5, 14), end: DateTime(2027, 1, 20));
      final json = dated.toJson();
      expect(json['startDate'], '2027-01-05');
      expect(json['endDate'], '2027-01-20');
      final back = PenanceItem.fromJson(json);
      expect(back.startDate, DateTime(2027, 1, 5));
      expect(back.endDate, DateTime(2027, 1, 20));
    });
  });

  group('reflection journal', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
    });

    test('older entries are kept, get stable ids, and new free writing can be edited and deleted', () async {
      final store = await ProtectedStore.load();
      await store.setString('reflection_journal', jsonEncode([
        {'date': '2026-11-02T08:00:00.000', 'sessionMinutes': 15, 'minutesCompleted': 9,
         'answers': [{'prompt': 'Synthetic prompt', 'answer': 'Synthetic answer'}]},
      ]));

      var list = await loadReflectionJournal();
      expect(list, hasLength(1));
      final legacyId = list.single.id;
      expect(legacyId, isNotEmpty);
      expect(list.single.isFreeWriting, isFalse);
      expect((await loadReflectionJournal()).single.id, legacyId, reason: 'ids persist');

      const body = 'የመጀመሪያ መስመር\nSecond line in English\n\nሦስተኛ';
      final created = await upsertReflectionJournalEntry(ReflectionJournalEntry(
        date: DateTime(2026, 12, 26, 7), sessionMinutes: 0, minutesCompleted: 0, answers: const [],
        title: 'ጸሎት', body: body,
      ));
      list = await loadReflectionJournal();
      expect(list, hasLength(2));
      final stored = list.firstWhere((e) => e.id == created.id);
      expect(stored.isFreeWriting, isTrue);
      expect(stored.body, body, reason: 'multiline Amharic + English preserved exactly');

      await upsertReflectionJournalEntry(stored.copyWith(body: '$body\nedited'));
      list = await loadReflectionJournal();
      expect(list, hasLength(2));
      expect(list.firstWhere((e) => e.id == created.id).body, endsWith('edited'));

      await deleteReflectionJournalEntry(created.id);
      list = await loadReflectionJournal();
      expect(list.map((e) => e.id), [legacyId]);
    });

    test('journal is stored only in encrypted storage, never in plain preferences', () async {
      await upsertReflectionJournalEntry(ReflectionJournalEntry(
        date: DateTime(2026, 12, 26), sessionMinutes: 0, minutesCompleted: 0, answers: const [], body: 'private',
      ));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().where((k) => k.contains('reflection_journal')), isEmpty);
      expect(ProtectedStore.isProtectedKey('reflection_journal'), isTrue);
      expect(ProtectedStore.isProtectedKey('sin_v2_note_12'), isTrue, reason: 'new note keys stay encrypted');
      expect(ProtectedStore.isProtectedKey('sin_v2_3'), isTrue);
    });
  });
}
