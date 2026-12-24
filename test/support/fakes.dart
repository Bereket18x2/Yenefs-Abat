import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:yenefs_abat/main.dart';

/// Synthetic test accounts only.
const uidA = 'synthetic-user-a';
const uidB = 'synthetic-user-b';

/// In-memory stand-in for the platform keystore. Set [failWrites] /
/// [failDeletes] / [failReads] to simulate a keystore error.
class MemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> data = {};
  bool failReads = false, failWrites = false, failDeletes = false;

  @override
  Future<Map<String, String>> readAll() async {
    if (failReads) throw StateError('keystore unavailable');
    return Map.of(data);
  }

  @override
  Future<String?> read(String key) async {
    if (failReads) throw StateError('keystore unavailable');
    return data[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('keystore unavailable');
    data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (failDeletes) throw StateError('keystore unavailable');
    data.remove(key);
  }

  Iterable<String> keysFor(String uid) => data.keys.where((k) => k.startsWith('protected:$uid:'));
}

/// Scriptable server + device side effects for account erasure.
class FakeErasureClient implements ErasureClient {
  String? uid;
  String? email;
  String password = 'correct horse';
  /// Responses for successive postErase calls: a String is the canonical
  /// receipt to return, an Exception/Error is thrown (lost response, 409…).
  final List<Object> postScript = [];
  /// Server-side status per receipt ID (missing = unconfirmed).
  final Map<String, ReceiptStatus> server = {};
  final List<String> posted = [];
  int signOuts = 0, cancelReminderCalls = 0, cacheClears = 0;

  FakeErasureClient({this.uid, this.email});

  @override
  String? get currentUid => uid;
  @override
  String? get currentEmail => email;

  @override
  Future<void> reauthenticate(String pw) async {
    if (uid == null) throw FirebaseAuthException(code: 'no-current-user');
    if (pw != password) throw FirebaseAuthException(code: 'wrong-password');
  }

  @override
  Future<String> postErase(String receiptId) async {
    posted.add(receiptId);
    final next = postScript.isEmpty ? receiptId : postScript.removeAt(0);
    if (next is String) {
      server[next] = ReceiptStatus.pending;
      return next;
    }
    if (next is Exception) throw next;
    throw next as Error;
  }

  @override
  Future<ReceiptStatus> lookupReceipt(String receiptId) async => server[receiptId] ?? ReceiptStatus.unconfirmed;

  @override
  Future<void> cancelReminders() async => cancelReminderCalls++;

  @override
  Future<void> signOut() async {
    signOuts++;
    uid = null;
    email = null;
  }

  @override
  Future<void> clearOfflineCache() async => cacheClears++;
}

/// Records what would have been scheduled.
class RecordingScheduler implements ReminderScheduler {
  final List<(int, int, int, String)> prayers = [];
  final List<PenanceItem> penance = [];
  @override
  Future<void> schedulePrayer(int id, int hour, int minute, String label) async => prayers.add((id, hour, minute, label));
  @override
  Future<void> schedulePenance(PenanceItem item) async => penance.add(item);
}

/// A network failure the way the http client surfaces one.
TimeoutException lostResponse() => TimeoutException('response lost');
