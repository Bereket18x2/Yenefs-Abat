import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'package:yenefs_abat/app_exports.dart';

/// Account erasure through Codex's `eraseAccount` endpoint
/// (PHASE1_1.md at a5c49fc). The server derives the target from the ID
/// token, deletes the profile, locks the UID and finishes cleanup —
/// including Firebase Auth — asynchronously. The client must never call
/// FirebaseAuth User.delete() itself.
///
/// The receipt ID is a bearer capability: it is generated with a secure
/// RNG, kept only in encrypted device storage, never logged, and discarded
/// once the server confirms completion.

enum ErasureResult {
  /// The server accepted the job; local data was erased and the user was
  /// signed out.
  accepted,
  /// Password was wrong or reauthentication otherwise failed.
  reauthFailed,
  /// The request may or may not have reached the server (offline, timeout,
  /// lost response). The same receipt will be retried — never treat this
  /// as completion.
  unconfirmed,
  /// Server rejected the request for another reason.
  failed,
}

enum ReceiptStatus { pending, complete, unconfirmed }

class PendingErasure {
  final String receiptId;
  final String uid;
  /// 'reserved' — saved before POST, outcome unknown.
  /// 'accepted' — server returned the canonical receipt.
  final String state;
  const PendingErasure(this.receiptId, this.uid, this.state);
  bool get accepted => state == 'accepted';
  Map<String, String> toJson() => {'receiptId': receiptId, 'uid': uid, 'state': state};
}

class AccountDeletionService {
  AccountDeletionService._();

  static const FlutterSecureStorage _secure = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );
  // Device-wide (not account-namespaced): must survive sign-out so the
  // receipt can be looked up afterwards.
  static const _key = 'erasure:pending';

  /// Lowercase random UUIDv4 from a cryptographically secure RNG.
  static String newReceiptId() {
    final rnd = Random.secure();
    final b = List<int>.generate(16, (_) => rnd.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40; // version 4
    b[8] = (b[8] & 0x3f) | 0x80; // RFC 4122 variant
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  static Future<PendingErasure?> pending() async {
    try {
      final raw = await _secure.read(key: _key);
      if (raw == null) return null;
      final j = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      return PendingErasure(j['receiptId'] as String, j['uid'] as String, j['state'] as String);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _save(PendingErasure p) => _secure.write(key: _key, value: jsonEncode(p.toJson()));

  /// Forget the receipt — only after the server confirmed completion, or if
  /// the user explicitly dismisses an unconfirmable one.
  static Future<void> discard() => _secure.delete(key: _key);

  /// Full client flow: reauthenticate, reserve a receipt, POST, then on
  /// acceptance erase local data and sign out (see [finishLocalCleanup]).
  static Future<ErasureResult> erase({required String password}) async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;
    if (user == null || email == null) return ErasureResult.reauthFailed;

    // 1. Reauthenticate and force-refresh the ID token: the server requires
    //    auth_time within five minutes.
    try {
      await user.reauthenticateWithCredential(EmailAuthProvider.credential(email: email, password: password));
      await user.getIdToken(true);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'network-request-failed') return ErasureResult.unconfirmed;
      return ErasureResult.reauthFailed;
    }

    // 2. Reuse a reserved receipt for this account (retry of a lost
    //    response), otherwise reserve a new one — saved before the POST.
    final existing = await pending();
    var receipt = (existing != null && existing.uid == user.uid && !existing.accepted)
        ? existing.receiptId
        : newReceiptId();
    await _save(PendingErasure(receipt, user.uid, 'reserved'));

    // 3. POST; on 409 another job owns that ID, so generate a new one once.
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final r = await callBackendFunction('eraseAccount', {'action': 'erase', 'receiptId': receipt});
        final canonical = (r['receiptId'] as String?) ?? receipt;
        await _save(PendingErasure(canonical, user.uid, 'accepted'));
        await finishLocalCleanup(user.uid);
        return ErasureResult.accepted;
      } on BackendApiFailure catch (e) {
        if (e.status == 409 && attempt == 0) {
          receipt = newReceiptId();
          await _save(PendingErasure(receipt, user.uid, 'reserved'));
          continue;
        }
        if (e.status == 401) return ErasureResult.reauthFailed;
        return ErasureResult.failed;
      } on TimeoutException {
        return ErasureResult.unconfirmed;
      } on http.ClientException {
        return ErasureResult.unconfirmed;
      } on SocketException {
        return ErasureResult.unconfirmed;
      }
    }
    return ErasureResult.failed;
  }

  /// After acceptance: cancel reminders, erase this account's protected and
  /// account-scoped local state, and sign out. Idempotent — also used at
  /// launch if the app stopped between acceptance and cleanup.
  static Future<void> finishLocalCleanup(String uid) async {
    try { await notificationsPlugin.cancelAll(); } catch (_) {}
    await ProtectedStore.eraseAccount(uid);
    await FirebaseAuth.instance.signOut();
  }

  /// Reads `deletionReceipts/{receiptId}` from the server (never the cache). Works
  /// signed out. Missing, expired or unreachable all count as unconfirmed.
  static Future<ReceiptStatus> lookup(String receiptId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('deletionReceipts').doc(receiptId)
          .get(const GetOptions(source: Source.server));
      final status = doc.data()?['status'];
      if (status == 'complete') return ReceiptStatus.complete;
      if (status == 'pending') return ReceiptStatus.pending;
      return ReceiptStatus.unconfirmed;
    } catch (_) {
      return ReceiptStatus.unconfirmed;
    }
  }
}
