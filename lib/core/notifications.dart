import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// NOTIFICATIONS
// ═══════════════════════════════════════════════

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();



Future<void> initNotifications() async {
  tzdata.initializeTimeZones();
  // Set local timezone based on device's UTC offset
  final offset = DateTime.now().timeZoneOffset;
  final offsetHours = offset.inHours;
  try {
    if (offsetHours == 3) {
      tz.setLocalLocation(tz.getLocation('Africa/Addis_Ababa'));
    } else {
      // Fallback: find any timezone matching the current UTC offset
      final now = DateTime.now();
      tz.Location? match;
      for (final locName in tz.timeZoneDatabase.locations.keys) {
        final loc = tz.timeZoneDatabase.locations[locName]!;
        final tzNow = tz.TZDateTime.from(now.toUtc(), loc);
        if (tzNow.timeZoneOffset == offset) { match = loc; break; }
      }
      tz.setLocalLocation(match ?? tz.getLocation('Africa/Addis_Ababa'));
    }
  } catch (e) {
    tz.setLocalLocation(tz.getLocation('UTC'));
  }
  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings settings =
      InitializationSettings(android: androidSettings);
  await notificationsPlugin.initialize(settings);
  final androidImpl = notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  await androidImpl?.requestNotificationsPermission();
  await androidImpl?.requestExactAlarmsPermission();
}

Future<void> schedulePrayerNotification(int id, int hour, int minute, String label, {String? body}) async {
  await notificationsPlugin.cancel(id);

  final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'prayer_channel', 'Prayer Reminders',
    channelDescription: 'Daily prayer time reminders',
    importance: Importance.max, priority: Priority.high,
    sound: const RawResourceAndroidNotificationSound('church_bell'),
    playSound: true,
    enableVibration: true,
    fullScreenIntent: true,
    category: AndroidNotificationCategory.alarm,
    visibility: NotificationVisibility.public,
  );

  final now = tz.TZDateTime.now(tz.local);
  var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
  if (scheduled.isBefore(now)) {
    scheduled = scheduled.add(const Duration(days: 1));
  }

  await notificationsPlugin.zonedSchedule(
    id,
    '🕯 $label',
    body ?? 'It is time for your prayer — ጸሎት ጊዜ ነው',
    scheduled,
    NotificationDetails(android: androidDetails),
    androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    matchDateTimeComponents: DateTimeComponents.time,
  );
}

Future<void> cancelNotification(int id) async =>
    await notificationsPlugin.cancel(id);

// Penance reminders reuse schedulePrayerNotification/cancelNotification —
// they just need their own id range so they never collide with the fixed
// prayer-slot ids (0-3) or the confession reminder id (999). Stable per-item
// ids are hashed into [2000, 2999); with the small number of penance items a
// person realistically tracks at once, collisions are practically a
// non-issue, and the worst case if one ever happened is simply that the
// second scheduled reminder silently overwrites the first (same behavior as
// scheduling any notification id twice) rather than a crash.
int penanceNotificationId(String penanceItemId) => 2000 + (penanceItemId.hashCode.abs() % 1000);

Future<void> schedulePenanceReminder(PenanceItem item) async {
  if (!item.reminderEnabled || item.reminderHour == null || item.reminderMinute == null) return;
  await schedulePrayerNotification(
    penanceNotificationId(item.id), item.reminderHour!, item.reminderMinute!,
    '${item.type} — ${item.amharic}',
    body: 'Time for your penance — የንስሐ ስራ ጊዜ ነው',
  );
}

Future<void> cancelPenanceReminder(String penanceItemId) async =>
    await cancelNotification(penanceNotificationId(penanceItemId));

Future<void> showConfessionNotification() async {
  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'confession_channel', 'Confession Reminder',
    channelDescription: 'Monthly confession reminder',
    importance: Importance.max, priority: Priority.high,
    sound: RawResourceAndroidNotificationSound('church_bell'), playSound: true,
  );
  await notificationsPlugin.show(999, '⛪ Confession Reminder',
      '30 days have passed. It is time to confess — ኑዛዜ ጊዜ ነው',
      const NotificationDetails(android: androidDetails));
}
