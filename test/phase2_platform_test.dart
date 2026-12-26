import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:yenefs_abat/core/app_lock.dart';
import 'package:yenefs_abat/core/notifications.dart';

void main() {
  test('daily reminders retain wall-clock time through both DST changes', () {
    tzdata.initializeTimeZones();
    final zone = tz.getLocation('America/New_York');
    for (final date in [(3, 7), (10, 31)]) {
      final now = tz.TZDateTime(zone, 2026, date.$1, date.$2, 18);
      final next = nextDailyReminder(now, 8, 15);
      expect(next, tz.TZDateTime(zone, 2026, date.$1, date.$2 + 1, 8, 15));
      expect(next.isAfter(now), isTrue);
    }
  });

  Future<void> mount(WidgetTester tester, Map<String, String> settings) async {
    FlutterSecureStorage.setMockInitialValues(settings);
    await tester.pumpWidget(const MaterialApp(home: AppLockGate(
        showSplash: false, child: Text('Synthetic local record'))));
    await tester.pumpAndSettle();
  }

  testWidgets('no additional lock opens the local workspace', (tester) async {
    await mount(tester, {});
    expect(find.text('Synthetic local record'), findsOneWidget);
  });

  testWidgets('PIN lock covers records and offers device recovery', (tester) async {
    await mount(tester, {'device_app_lock_v1': '{"mode":"pin"}'});
    expect(find.text('Synthetic local record'), findsNothing);
    expect(find.text('Use device screen lock'), findsOneWidget);
  });

  testWidgets('malformed lock state keeps the local workspace covered', (tester) async {
    await mount(tester, {'device_app_lock_v1': 'invalid'});
    expect(find.text('Synthetic local record'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });
}
