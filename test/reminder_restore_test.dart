import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yenefs_abat/main.dart';

import 'support/fakes.dart';

Map<String, Object?> _penance(String id, {bool reminder = true, bool finished = false}) => {
  'type': 'Segdet (Prostrations)', 'amharic': 'ስግደት', 'icon': '🙇',
  'totalCount': 100, 'completedCount': finished ? 100 : 10, 'frequency': 'Daily',
  'finished': finished, 'id': id, 'reminderEnabled': reminder,
  'reminderHour': reminder ? 6 : null, 'reminderMinute': reminder ? 30 : null,
};

void main() {
  late RecordingScheduler scheduler;

  Future<void> setUpAccounts({bool? notificationsEnabledA}) async {
    SharedPreferences.setMockInitialValues({
      'account:$uidA:prayer_morning': '06:00',
      'account:$uidA:prayer_evening': '18:45',
      'account:$uidA:prayer_noon': '',
      'account:$uidA:prayer_night': 'garbage',
      'account:$uidB:prayer_noon': '12:15',
      'account:$uidA:notifications_enabled': ?notificationsEnabledA,
    });
    final store = MemorySecureStore();
    ProtectedStore.backend = store;
    final a = await ProtectedStore.load(account: uidA);
    await a.setString('penance_items', jsonEncode([
      _penance('active'),
      _penance('done', finished: true),
      _penance('no-reminder', reminder: false),
    ]));
    scheduler = RecordingScheduler();
    ReminderRestorer.scheduler = scheduler;
  }

  test('restores saved prayer times and active penance reminders after sign-in', () async {
    await setUpAccounts();
    expect(await ReminderRestorer.restoreForAccount(uidA), 3);
    expect(scheduler.prayers, [(0, 6, 0, 'Morning Prayer'), (2, 18, 45, 'Evening Prayer')]);
    expect(scheduler.penance.map((p) => p.id), ['active'], reason: 'finished and reminder-less items are skipped');
  });

  test('restores nothing while notifications are turned off', () async {
    await setUpAccounts(notificationsEnabledA: false);
    expect(await ReminderRestorer.restoreForAccount(uidA), 0);
    expect(scheduler.prayers, isEmpty);
    expect(scheduler.penance, isEmpty);
  });

  test('restores again once notifications are turned back on', () async {
    await setUpAccounts(notificationsEnabledA: true);
    expect(await ReminderRestorer.restoreForAccount(uidA), 3);
  });

  test("one account's reminders are never restored for another", () async {
    await setUpAccounts();
    expect(await ReminderRestorer.restoreForAccount(uidB), 1);
    expect(scheduler.prayers, [(1, 12, 15, 'Noon Prayer')]);
    expect(scheduler.penance, isEmpty);
  });

  test('penance reminder wording stays generic and private', () {
    for (final text in [privateReminderTitle, privateReminderBody]) {
      for (final revealing in ['Segdet', 'ስግደት', 'penance', 'Penance', 'confess', 'ንስሐ', 'ቀኖና']) {
        expect(text.contains(revealing), isFalse, reason: '"$text" contains "$revealing"');
      }
    }
  });
}
