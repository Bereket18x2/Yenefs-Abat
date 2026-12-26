import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yenefs_abat/main.dart';

import 'support/fakes.dart';

void main() {
  late MemorySecureStore store;

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'account:$uidA:confession_history': 'legacy-A',
      'account:$uidA:sin_3': true,
      'account:$uidA:streak_count': 4,
      'account:$uidB:confession_history': 'legacy-B',
      'onboarding_done_$uidA': true,
      'font_size': 1.1,
    });
    store = MemorySecureStore();
    ProtectedStore.backend = store;
    ProtectedStore.accountResolver = () => uidA;
  });

  test('legacy plaintext moves into encrypted storage and the plaintext is deleted', () async {
    final a = await ProtectedStore.load(account: uidA);
    expect(a.getString('confession_history'), 'legacy-A');
    expect(a.getBool('sin_3'), isTrue);
    expect(store.data['protected:$uidA:confession_history'], 'legacy-A');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('account:$uidA:confession_history'), isFalse);
    expect(prefs.containsKey('account:$uidA:sin_3'), isFalse);
    expect(prefs.getInt('account:$uidA:streak_count'), 4, reason: 'non-sensitive keys stay put');
    expect(prefs.getString('account:$uidB:confession_history'), 'legacy-B', reason: "B's data is not touched while A loads");
  });

  test('accounts on one phone never see each other\'s entries', () async {
    final a = await ProtectedStore.load(account: uidA);
    await a.setString('ai_chat_history', 'A chat');
    final b = await ProtectedStore.load(account: uidB);
    expect(b.getString('ai_chat_history'), isNull);
    expect(b.getString('confession_history'), 'legacy-B');
    expect(a.getString('confession_history'), 'legacy-A');
  });

  test('eraseAccount removes only that account', () async {
    await ProtectedStore.load(account: uidA);
    await ProtectedStore.load(account: uidB);
    expect(await ProtectedStore.eraseAccount(uidA), isTrue);

    expect(store.keysFor(uidA), isEmpty);
    expect(store.keysFor(uidB), isNotEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.startsWith('account:$uidA:')), isEmpty);
    expect(prefs.containsKey('onboarding_done_$uidA'), isFalse);
    expect(prefs.getDouble('font_size'), 1.1, reason: 'device-wide display settings are kept');
  });

  test('eraseAccount reports a keystore failure so cleanup can be retried', () async {
    await ProtectedStore.load(account: uidA);
    store.failDeletes = true;
    expect(await ProtectedStore.eraseAccount(uidA), isFalse);
    expect(store.keysFor(uidA), isNotEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.startsWith('account:$uidA:')), isEmpty,
        reason: 'plaintext preferences are removed regardless');
  });

  test('every sensitive key is protected and ordinary keys are not', () {
    for (final k in ['sin_0', 'sin_note_12', 'confession_history', 'confession_saved', 'confession_saved_at',
        'last_confession', 'reflection_journal', 'ai_chat_history', 'penance_items']) {
      expect(ProtectedStore.isProtectedKey(k), isTrue, reason: k);
    }
    for (final k in ['streak_count', 'prayer_morning', 'notifications_enabled', 'font_size']) {
      expect(ProtectedStore.isProtectedKey(k), isFalse, reason: k);
    }
  });
}
