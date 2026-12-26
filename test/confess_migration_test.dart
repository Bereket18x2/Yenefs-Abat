import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yenefs_abat/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<void> pumpConfess(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.build(dark: false), home: const ConfessScreen(isDark: false)));
    // Let the async load (secure storage mock) finish.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
  }

  testWidgets('an old-format draft is preserved verbatim in History, then old keys are removed', (tester) async {
    await tester.runAsync(() async {
      final store = await ProtectedStore.load();
      // legacySins[4] is "Drunkenness / ስካር", [22] "Not attending church".
      await store.setBool('sin_4', true);
      await store.setString('sin_note_4', 'synthetic note ማስታወሻ');
      await store.setBool('sin_5', false);
      await store.setString('sin_note_22', 'note without a check');
      await store.setString('confession_history', jsonEncode([
        {'date': '2026-10-01T10:00:00.000', 'sins': [{'amharic': 'ቁጣ', 'english': 'Anger', 'note': ''}]},
      ]));
    });

    await pumpConfess(tester);

    final store = await tester.runAsync(ProtectedStore.load);
    final history = jsonDecode(store!.getString('confession_history')!) as List;
    expect(history, hasLength(2), reason: 'existing history kept, migrated draft added');
    final migrated = history.first as Map;
    expect(migrated['legacyList'], isTrue);
    final names = [for (final s in migrated['sins'] as List) (s as Map)['english']];
    expect(names, [legacySins[4].english, legacySins[22].english]);
    expect((migrated['sins'] as List).first['note'], 'synthetic note ማስታወሻ');
    expect((history.last as Map)['sins'][0]['english'], 'Anger');

    for (var i = 0; i < legacySins.length; i++) {
      expect(store.getBool('sin_$i'), isNull);
      expect(store.getString('sin_note_$i'), isNull);
    }

    // The new list renders with references and the asterisk explanation;
    // the old "Private — …" banner is gone.
    expect(find.text(sinsAsteriskNoteEn), findsOneWidget);
    expect(find.text('ክህደት'), findsOneWidget);
    expect(find.text('Matt 10:33; 2 Pet 2:1'), findsOneWidget);
    expect(find.textContaining('Private — your list and notes'), findsNothing);
  });

  testWidgets('note editor shows a Done/Save button and saves the note encrypted', (tester) async {
    await pumpConfess(tester);
    final field = find.byType(TextField).first;
    await tester.tap(field);
    await tester.pump();
    await tester.enterText(field, 'ፊደል line one\nline two');
    await tester.pump();
    expect(find.text('Done · Save'), findsOneWidget);
    await tester.tap(find.text('Done · Save'));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    final store = await tester.runAsync(ProtectedStore.load);
    expect(store!.getString('sin_v2_note_1'), 'ፊደል line one\nline two');
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    expect(prefs!.getKeys().where((k) => k.contains('sin_')), isEmpty, reason: 'never stored in plain preferences');
    await tester.pump(const Duration(seconds: 3)); // let the "Saved" timer finish
  });
}
