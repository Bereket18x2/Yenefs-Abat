// Simulator-only entry point; the distributed app uses lib/main.dart.
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:yenefs_abat/core/notifications.dart';

File marker(String name) => File('${Directory.systemTemp.path}/reminder-$name');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: Scaffold(body: Text('Reminder delivery test'))));
  try {
    await initNotifications();
    if (!await ensureNotificationPermission()) throw StateError('Permission missing');
    final first = DateTime.now().add(const Duration(minutes: 1, seconds: 20));
    final second = first.add(const Duration(minutes: 1));
    await schedulePrayerNotification(51, first.hour, first.minute, 'Synthetic prayer');
    await schedulePrayerNotification(52, second.hour, second.minute,
        privateReminderTitle, body: privateReminderBody, private: true);
    final pending = await notificationsPlugin.pendingNotificationRequests();
    if (!pending.any((n) => n.id == 51) || !pending.any((n) => n.id == 52)) {
      throw StateError('Pending reminders missing');
    }
    final due = DateTime(second.year, second.month, second.day, second.hour, second.minute);
    await marker('due').writeAsString((due.millisecondsSinceEpoch ~/ 1000).toString());
    final observer = AppLifecycleListener(onPause: () => marker('paused').writeAsStringSync('yes'));
    while (true) {
      final active = await notificationsPlugin.getActiveNotifications();
      if (active.any((n) => n.id == 51)) await marker('foreground').writeAsString('delivered');
      if (await marker('paused').exists() && active.any((n) =>
          n.id == 52 && n.title == privateReminderTitle && n.body == privateReminderBody)) {
        await marker('background').writeAsString('delivered');
        break;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    observer.dispose();
    await notificationsPlugin.cancelAll();
  } catch (e) {
    await marker('error').writeAsString(e.runtimeType.toString());
  }
}
