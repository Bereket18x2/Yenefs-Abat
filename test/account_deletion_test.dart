import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yenefs_abat/main.dart';

import 'support/fakes.dart';

void main() {
  late MemorySecureStore store;
  late FakeErasureClient client;

  Future<void> seed(String uid, String secret) async {
    final s = await ProtectedStore.load(account: uid);
    await s.setString('confession_history', secret);
    await s.setString('ai_chat_history', '$secret-chat');
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({'account:$uidA:streak_count': 3, 'font_size': 1.2});
    store = MemorySecureStore();
    ProtectedStore.backend = store;
    client = FakeErasureClient(uid: uidA, email: 'a@example.test');
    AccountDeletionService.client = client;
    ProtectedStore.accountResolver = () => client.uid ?? 'guest';
    await seed(uidA, 'A-secret');
  });

  group('lost eraseAccount response', () {
    test('is never treated as completion and is retried with the same receipt', () async {
      client.postScript.add(lostResponse());
      expect(await AccountDeletionService.erase(password: client.password), ErasureResult.unconfirmed);

      final reserved = (await AccountDeletionService.pending())!;
      expect(reserved.state, 'reserved');
      expect(reserved.uid, uidA);
      expect(store.keysFor(uidA), isNotEmpty, reason: 'nothing erased before the server confirms');
      expect(client.signOuts, 0);

      expect(await AccountDeletionService.erase(password: client.password), ErasureResult.accepted);
      expect(client.posted, hasLength(2));
      expect(client.posted[1], client.posted[0], reason: 'retry must send the same body');
      expect(store.keysFor(uidA), isEmpty);
      expect(client.signOuts, 1);
      expect(client.cacheClears, 1);
      final accepted = (await AccountDeletionService.pending())!;
      expect(accepted.accepted, isTrue);
      expect(accepted.cleaned, isTrue);
    });

    test('server already has the job: launch reconcile cleans up the saved uid while signed out', () async {
      client.postScript.add(lostResponse());
      await AccountDeletionService.erase(password: client.password);
      final receipt = (await AccountDeletionService.pending())!.receiptId;

      client.server[receipt] = ReceiptStatus.pending; // the request did arrive
      client.uid = null; // Auth already removed / signed out
      client.email = null;

      expect(await AccountDeletionService.reconcile(), ReceiptStatus.pending);
      expect(store.keysFor(uidA), isEmpty);
      final p = (await AccountDeletionService.pending())!;
      expect(p.accepted && p.cleaned, isTrue);
      expect(client.signOuts, 0, reason: 'nobody was signed in');
      expect(client.cancelReminderCalls, 1);
    });
  });

  group('reserved receipt + failed reauthentication', () {
    Future<String> reserve() async {
      client.postScript.add(lostResponse());
      await AccountDeletionService.erase(password: client.password);
      return (await AccountDeletionService.pending())!.receiptId;
    }

    test('server pending → marked accepted and cleaned up', () async {
      final receipt = await reserve();
      client.server[receipt] = ReceiptStatus.pending;
      expect(await AccountDeletionService.erase(password: 'wrong'), ErasureResult.accepted);
      expect(store.keysFor(uidA), isEmpty);
      expect(client.signOuts, 1);
    });

    test('server unconfirmed → nothing erased and the receipt is kept', () async {
      await reserve();
      final result = await AccountDeletionService.erase(password: 'wrong');
      expect(result, ErasureResult.reauthFailed);
      expect(store.keysFor(uidA), isNotEmpty);
      expect((await AccountDeletionService.pending())!.state, 'reserved');
      expect(client.signOuts, 0);
    });
  });

  test('no message ever claims that nothing was deleted', () {
    for (final r in ErasureResult.values) {
      final m = AccountDeletionService.messageFor(r).toLowerCase();
      expect(m.contains('nothing was deleted'), isFalse, reason: '$r');
      expect(m.contains('nothing on this phone'), isFalse, reason: '$r');
    }
  });

  test('409 reserves a fresh receipt ID', () async {
    client.postScript.add(const BackendApiFailure(409));
    expect(await AccountDeletionService.erase(password: client.password), ErasureResult.accepted);
    expect(client.posted, hasLength(2));
    expect(client.posted[1], isNot(client.posted[0]));
  });

  test('401 defers to the saved receipt on the server', () async {
    client.postScript.add(const BackendApiFailure(401));
    client.server.clear();
    expect(await AccountDeletionService.erase(password: client.password), ErasureResult.unconfirmed);
    expect(store.keysFor(uidA), isNotEmpty);

    final receipt = (await AccountDeletionService.pending())!.receiptId;
    client.server[receipt] = ReceiptStatus.complete;
    client.postScript.add(const BackendApiFailure(401));
    expect(await AccountDeletionService.erase(password: client.password), ErasureResult.accepted);
    expect(store.keysFor(uidA), isEmpty);
    expect(await AccountDeletionService.pending(), isNull, reason: 'complete + cleaned → discarded');
  });

  test('local cleanup is retried when erasing secure storage fails', () async {
    store.failDeletes = true;
    expect(await AccountDeletionService.erase(password: client.password), ErasureResult.accepted);
    expect(store.keysFor(uidA), isNotEmpty);
    expect((await AccountDeletionService.pending())!.cleaned, isFalse);

    store.failDeletes = false;
    await AccountDeletionService.reconcile();
    expect(store.keysFor(uidA), isEmpty);
    expect((await AccountDeletionService.pending())!.cleaned, isTrue);
  });

  test('retried cleanup for A leaves a different signed-in account alone', () async {
    store.failDeletes = true;
    await AccountDeletionService.erase(password: client.password); // A signed out
    store.failDeletes = false;

    client.uid = uidB; // B signs in on the same phone
    client.email = 'b@example.test';
    await seed(uidB, 'B-secret');
    final signOutsBefore = client.signOuts, cancelsBefore = client.cancelReminderCalls;

    await AccountDeletionService.reconcile();
    expect(store.keysFor(uidA), isEmpty);
    expect((await ProtectedStore.load(account: uidB)).getString('confession_history'), 'B-secret');
    expect(client.signOuts, signOutsBefore, reason: 'B must stay signed in');
    expect(client.cancelReminderCalls, cancelsBefore, reason: "B's reminders must survive");
  });

  test('receipt IDs are lowercase RFC 4122 v4', () {
    final re = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    for (var i = 0; i < 500; i++) {
      expect(re.hasMatch(AccountDeletionService.newReceiptId()), isTrue);
    }
  });
}
