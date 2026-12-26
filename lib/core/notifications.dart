import 'package:flutter_timezone/flutter_timezone.dart';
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

tz.TZDateTime nextDailyReminder(tz.TZDateTime now, int hour, int minute) {
  final today = tz.TZDateTime(now.location, now.year, now.month, now.day, hour, minute);
  if (today.isAfter(now)) return today;
  return tz.TZDateTime(now.location, now.year, now.month, now.day + 1, hour, minute);
}

Future<void> initNotifications() async {
  tzdata.initializeTimeZones();
  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  // iOS: initialise without prompting; permission is requested in context
  // the first time the user schedules a reminder (ensureNotificationPermission).
  const DarwinInitializationSettings darwinSettings = DarwinInitializationSettings(
    requestAlertPermission: false,
    requestBadgePermission: false,
    requestSoundPermission: false,
  );
  const InitializationSettings settings =
      InitializationSettings(android: androidSettings, iOS: darwinSettings);
  await notificationsPlugin.initialize(settings);
  final androidImpl = notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  await androidImpl?.requestNotificationsPermission();
  await androidImpl?.requestExactAlarmsPermission();
}

/// Asks for notification permission where the platform needs a runtime
/// prompt (iOS; Android 13+ is already prompted at launch). Returns false
/// when the user has declined, so callers can explain how to enable it.
Future<bool> ensureNotificationPermission() async {
  final ios = notificationsPlugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
  if (ios != null) {
    final granted = await ios.requestPermissions(alert: true, sound: true, badge: false);
    return granted ?? false;
  }
  final android = notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  if (android != null) return await android.areNotificationsEnabled() ?? true;
  return true;
}

const DarwinNotificationDetails _darwinPrayer = DarwinNotificationDetails(
  presentAlert: true, presentBanner: true, presentList: true, presentSound: true, presentBadge: false,
  sound: 'church_bell.wav', threadIdentifier: 'prayer',
);
const DarwinNotificationDetails _darwinPrivate = DarwinNotificationDetails(
  presentAlert: true, presentBanner: true, presentList: true, presentSound: true, presentBadge: false,
  threadIdentifier: 'personal',
);

/// Schedules a daily notification at [hour]:[minute].
///
/// With [private] true the notification goes to the "Personal reminders"
/// channel: lock-screen visibility is private (Android shows only "contents
/// hidden" until the phone is unlocked), there is no full-screen intent, and
/// callers must pass a generic [label]/[body] that reveals nothing about
/// confession or penance. Prayer reminders keep the original public alarm.
///
/// [firstAt] (local time) overrides the first occurrence — used for penance
/// schedules that start on a later date; [weekly] repeats on that weekday
/// instead of every day.
Future<void> schedulePrayerNotification(int id, int hour, int minute, String label,
    {String? body, bool private = false, DateTime? firstAt, bool weekly = false}) async {
  final prefs = await AccountPreferences.load();
  if (prefs.getBool('notifications_enabled') == false) return;
  final AndroidNotificationDetails androidDetails = private
      ? const AndroidNotificationDetails(
          'personal_reminders', 'Personal reminders',
          channelDescription: 'Private spiritual reminders, hidden on the lock screen',
          importance: Importance.high, priority: Priority.high,
          sound: RawResourceAndroidNotificationSound('church_bell'),
          playSound: true,
          enableVibration: true,
          category: AndroidNotificationCategory.reminder,
          visibility: NotificationVisibility.private,
        )
      : const AndroidNotificationDetails(
          'prayer_channel', 'Prayer Reminders',
          channelDescription: 'Daily prayer time reminders',
          importance: Importance.max, priority: Priority.high,
          sound: RawResourceAndroidNotificationSound('church_bell'),
          playSound: true,
          enableVibration: true,
          category: AndroidNotificationCategory.alarm,
          visibility: NotificationVisibility.public,
        );

  final zone = await FlutterTimezone.getLocalTimezone();
  final location = tz.getLocation(zone.identifier);
  final now = tz.TZDateTime.now(location);
  var scheduled = firstAt != null
      ? tz.TZDateTime(location, firstAt.year, firstAt.month, firstAt.day, firstAt.hour, firstAt.minute)
      : nextDailyReminder(now, hour, minute);
  if (!scheduled.isAfter(now)) {
    scheduled = tz.TZDateTime(location, scheduled.year, scheduled.month, scheduled.day + (weekly ? 7 : 1), scheduled.hour, scheduled.minute);
  }

  await notificationsPlugin.zonedSchedule(
    id,
    private ? label : '🕯 $label',
    body ?? 'It is time for your prayer — ጸሎት ጊዜ ነው',
    scheduled,
    NotificationDetails(android: androidDetails, iOS: private ? _darwinPrivate : _darwinPrayer),
    androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    matchDateTimeComponents: weekly ? DateTimeComponents.dayOfWeekAndTime : DateTimeComponents.time,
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

// Penance is assigned in confession, so its reminder must not reveal the
// penance (or that one exists) to anyone glancing at the phone: generic
// wording, private lock-screen visibility.
const String privateReminderTitle = 'Yenefs Abat';
const String privateReminderBody = 'A gentle reminder for your daily spiritual practice · የዕለት መንፈሳዊ ተግባርዎ ማስታወሻ';

/// When a penance reminder should first fire after [now], or null when it
/// should not be scheduled (reminder off, penance finished, or its date
/// range is over). With a schedule, reminders begin on the start date;
/// weekly penance repeats on the start date's weekday. Without one
/// (records from before Phase 2) the original daily behaviour is kept.
DateTime? nextPenanceReminder(PenanceItem item, DateTime now) {
  final h = item.reminderHour, m = item.reminderMinute;
  if (!item.reminderEnabled || h == null || m == null || item.finished) return null;
  if (item.statusOn(now) == PenanceScheduleStatus.ended) return null;
  var day = penanceDay(now);
  if (item.hasSchedule && day.isBefore(item.startDate!)) day = item.startDate!;
  var at = DateTime(day.year, day.month, day.day, h, m);
  if (!at.isAfter(now)) at = DateTime(at.year, at.month, at.day + 1, h, m);
  if (item.hasSchedule && item.isWeekly) {
    while (at.weekday != item.startDate!.weekday) {
      at = DateTime(at.year, at.month, at.day + 1, h, m);
    }
  }
  if (item.hasSchedule && penanceDay(at).isAfter(item.endDate!)) return null;
  return at;
}

Future<void> schedulePenanceReminder(PenanceItem item) async {
  final first = nextPenanceReminder(item, DateTime.now());
  if (first == null) {
    await cancelPenanceReminder(item.id);
    return;
  }
  await schedulePrayerNotification(
    penanceNotificationId(item.id), item.reminderHour!, item.reminderMinute!,
    privateReminderTitle,
    body: privateReminderBody,
    private: true,
    firstAt: first,
    weekly: item.hasSchedule && item.isWeekly,
  );
}

/// Repeating notifications cannot carry an end date, so reminders for
/// penance whose range is over (or which is finished) are cancelled when
/// the Penance or Home screen loads.
Future<void> pruneEndedPenanceReminders(Iterable<PenanceItem> items) async {
  final now = DateTime.now();
  for (final item in items) {
    if (item.reminderEnabled && (item.finished || item.statusOn(now) == PenanceScheduleStatus.ended)) {
      await cancelPenanceReminder(item.id);
    }
  }
}

Future<void> cancelPenanceReminder(String penanceItemId) async =>
    await cancelNotification(penanceNotificationId(penanceItemId));

/// The 30-day confession reminder. Worded generically and hidden on the
/// lock screen — whether someone has (or hasn't) confessed is private.
Future<void> showConfessionNotification() async {
  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'personal_reminders', 'Personal reminders',
    channelDescription: 'Private spiritual reminders, hidden on the lock screen',
    importance: Importance.high, priority: Priority.high,
    sound: RawResourceAndroidNotificationSound('church_bell'), playSound: true,
    category: AndroidNotificationCategory.reminder,
    visibility: NotificationVisibility.private,
  );
  await notificationsPlugin.show(999, privateReminderTitle,
      'It may be a good time to visit your spiritual father · የነፍስ አባትዎን ለመጎብኘት ጊዜው ሊሆን ይችላል',
      const NotificationDetails(android: androidDetails, iOS: _darwinPrivate));
}

/// Shows the confession reminder at most once per calendar day per account.
/// (Home used to call [showConfessionNotification] on every visit once 30
/// days had passed, re-posting the notification each time.)
Future<void> maybeShowConfessionReminder() async {
  final prefs = await AccountPreferences.load();
  final now = DateTime.now();
  final today = '${now.year}-${now.month}-${now.day}';
  if (prefs.getString('confession_reminder_last_shown') == today) return;
  if (prefs.getBool('notifications_enabled') == false) return;
  await prefs.setString('confession_reminder_last_shown', today);
  await showConfessionNotification();
}
