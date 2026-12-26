import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:yenefs_abat/app_exports.dart';

/// Schedules notifications; injectable so tests can record calls.
abstract class ReminderScheduler {
  Future<void> schedulePrayer(int id, int hour, int minute, String label);
  Future<void> schedulePenance(PenanceItem item);
}

class PlatformReminderScheduler implements ReminderScheduler {
  const PlatformReminderScheduler();
  @override
  Future<void> schedulePrayer(int id, int hour, int minute, String label) =>
      schedulePrayerNotification(id, hour, minute, label);
  // Generic, private wording — see schedulePenanceReminder.
  @override
  Future<void> schedulePenance(PenanceItem item) => schedulePenanceReminder(item);
}

/// Re-creates one account's reminders on this phone. Logout and account
/// deletion cancel every scheduled notification, so after the next sign-in
/// (or when notifications are switched back on in Settings) the account's
/// saved prayer times and active penance reminders are scheduled again —
/// only if that account has notifications enabled.
class ReminderRestorer {
  ReminderRestorer._();

  @visibleForTesting
  static ReminderScheduler scheduler = const PlatformReminderScheduler();

  /// Same keys, notification ids and labels as the Home screen.
  static const List<(String, int, String)> prayerSlots = [
    ('prayer_morning', 0, 'Morning Prayer'),
    ('prayer_noon', 1, 'Noon Prayer'),
    ('prayer_evening', 2, 'Evening Prayer'),
    ('prayer_night', 3, 'Night Prayer'),
  ];

  /// Returns how many reminders were scheduled. Never throws.
  static Future<int> restoreForAccount(String uid) async {
    try {
      final prefs = AccountPreferences(await SharedPreferences.getInstance(), uid);
      if (prefs.getBool('notifications_enabled') == false) return 0;
      var count = 0;
      for (final (key, id, label) in prayerSlots) {
        final parts = (prefs.getString(key) ?? '').split(':');
        if (parts.length != 2) continue;
        final h = int.tryParse(parts[0]), m = int.tryParse(parts[1]);
        if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) continue;
        await scheduler.schedulePrayer(id, h, m, label);
        count++;
      }
      final raw = (await ProtectedStore.load(account: uid)).getString('penance_items');
      if (raw != null) {
        for (final e in jsonDecode(raw) as List) {
          final item = PenanceItem.fromJson(Map<String, dynamic>.from(e as Map));
          if (item.finished || !item.reminderEnabled || item.reminderHour == null || item.reminderMinute == null) continue;
          await scheduler.schedulePenance(item);
          count++;
        }
      }
      return count;
    } catch (e) {
      debugPrint('Reminder restore skipped: ${e.runtimeType}');
      return 0;
    }
  }
}
