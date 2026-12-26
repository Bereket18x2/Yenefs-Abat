import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:http/http.dart' as http;

import 'package:yenefs_abat/app_exports.dart';

/// Account erasure through Codex's `eraseAccount` endpoint (PHASE1_1.md).
/// The server derives the target from the ID token, deletes the profile,
/// locks the UID and finishes cleanup — including Firebase Auth —
/// asynchronously. The client never calls FirebaseAuth User.delete().
///
/// The receipt ID is a bearer capability: generated with a secure RNG,
/// kept only in encrypted device storage, never logged, and discarded once
/// the server confirms completion and local cleanup has finished.

enum ErasureResult {
  /// The server has the job; local data was erased and the user signed out.
  accepted,
  /// The password was wrong or reauthentication failed, and the server has
  /// no record of a deletion from this phone that we could confirm.
  reauthFailed,
  /// We cannot tell whether the request reached the server (offline,
  /// timeout, lost response). The same receipt will be retried — this is
  /// never treated as completion, nor as "nothing happened".
  unconfirmed,
  /// The server rejected the request for another reason.
  failed,
}

enum ReceiptStatus { pending, complete, unconfirmed }

class PendingErasure {
  final String receiptId;
  final String uid;
  /// 'reserved' — saved before POST, outcome unknown.
  /// 'accepted' — the server returned the receipt or reports it pending/complete.
  final String state;
  /// True once this account's local data on this phone was fully erased.
  final bool cleaned;
  const PendingErasure(this.receiptId, this.uid, this.state, {this.cleaned = false});
  bool get accepted => state == 'accepted';
  PendingErasure asAccepted({String? receiptId, bool? cleaned}) =>
      PendingErasure(receiptId ?? this.receiptId, uid, 'accepted', cleaned: cleaned ?? this.cleaned);
  Map<String, Object> toJson() => {'receiptId': receiptId, 'uid': uid, 'state': state, 'cleaned': cleaned};
  static PendingErasure fromJson(Map<String, dynamic> j) =>
      PendingErasure(j['receiptId'] as String, j['uid'] as String, j['state'] as String, cleaned: j['cleaned'] == true);
}

/// Side effects of erasure, injectable for tests.
abstract class ErasureClient {
  String? get currentUid;
  String? get currentEmail;
  /// Reauthenticate and force-refresh the ID token. Throws
  /// [FirebaseAuthException] on failure.
  Future<void> reauthenticate(String password);
  /// POST eraseAccount. Returns the canonical receipt ID. Throws
  /// [BackendApiFailure], [TimeoutException], http.ClientException or
  /// [SocketException].
  Future<String> postErase(String receiptId);
  Future<ReceiptStatus> lookupReceipt(String receiptId);
  Future<void> cancelReminders();
  Future<void> signOut();
  Future<void> clearOfflineCache();
}

class FirebaseErasureClient implements ErasureClient {
  const FirebaseErasureClient();
  @override
  String? get currentUid => FirebaseAuth.instance.currentUser?.uid;
  @override
  String? get currentEmail => FirebaseAuth.instance.currentUser?.email;
  @override
  Future<void> reauthenticate(String password) async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    await user.reauthenticateWithCredential(EmailAuthProvider.credential(email: email, password: password));
    await user.getIdToken(true);
  }
  @override
  Future<String> postErase(String receiptId) async {
    final r = await callBackendFunction('eraseAccount', {'action': 'erase', 'receiptId': receiptId});
    return (r['receiptId'] as String?) ?? receiptId;
  }
  @override
  Future<ReceiptStatus> lookupReceipt(String receiptId) async {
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
  @override
  Future<void> cancelReminders() => notificationsPlugin.cancelAll();
  @override
  Future<void> signOut() => FirebaseAuth.instance.signOut();
  @override
  Future<void> clearOfflineCache() => clearFirestoreOfflineCache();
}

/// Deletes Firestore's on-device cache (documents read while signed in) so
/// nothing of the previous account remains readable offline. terminate()
/// destroys the native instance and the next FirebaseFirestore.instance
/// call creates a fresh one, so later sign-in and receipt lookups work.
Future<void> clearFirestoreOfflineCache() async {
  try {
    await FirebaseFirestore.instance.terminate();
    await FirebaseFirestore.instance.clearPersistence();
  } catch (e) {
    debugPrint('Firestore cache clear skipped: ${e.runtimeType}');
  }
}

class AccountDeletionService {
  AccountDeletionService._();

  @visibleForTesting
  static ErasureClient client = const FirebaseErasureClient();

  // Device-wide (not account-namespaced): must survive sign-out so the
  // receipt can be looked up and cleanup retried afterwards.
  static const _key = 'erasure:pending';

  static SecureKeyValueStore get _store => ProtectedStore.backend;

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
      final raw = await _store.read(_key);
      if (raw == null) return null;
      return PendingErasure.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return null;
    }
  }

  static Future<void> _save(PendingErasure p) => _store.write(_key, jsonEncode(p.toJson()));

  /// Forget the receipt: after confirmed completion + local cleanup, or when
  /// the user explicitly stops tracking an unconfirmable one.
  static Future<void> discard() => _store.delete(_key);

  /// Full client flow from Settings.
  static Future<ErasureResult> erase({required String password}) async {
    final uid = client.currentUid;
    if (uid == null || client.currentEmail == null) return ErasureResult.reauthFailed;
    final existing = await pending();
    final reservedHere = existing != null && existing.uid == uid && !existing.accepted;

    // 1. Reauthenticate + force-refresh (server requires auth_time ≤ 5 min).
    try {
      await client.reauthenticate(password);
    } on FirebaseAuthException catch (e) {
      // A lost response may already have removed the account on the
      // server: check a reserved receipt before reporting a bad password.
      if (reservedHere) {
        final status = await reconcile();
        if (status == ReceiptStatus.pending || status == ReceiptStatus.complete) return ErasureResult.accepted;
        // Still unconfirmed: nothing is erased and the receipt is kept.
      }
      return e.code == 'network-request-failed' ? ErasureResult.unconfirmed : ErasureResult.reauthFailed;
    }

    // 2. Retry a reserved receipt for this account, otherwise reserve a new
    //    one. Saved before the POST.
    var receipt = reservedHere ? existing.receiptId : newReceiptId();
    await _save(PendingErasure(receipt, uid, 'reserved'));

    // 3. POST; on 409 another job owns that ID — generate a new one once.
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final canonical = await client.postErase(receipt);
        final accepted = PendingErasure(canonical, uid, 'accepted');
        await _save(accepted);
        await _cleanup(accepted);
        return ErasureResult.accepted;
      } on BackendApiFailure catch (e) {
        if (e.status == 409 && attempt == 0) {
          receipt = newReceiptId();
          await _save(PendingErasure(receipt, uid, 'reserved'));
          continue;
        }
        if (e.status == 401) {
          // Auth may already be gone: the saved receipt decides.
          final status = await reconcile();
          if (status == ReceiptStatus.pending || status == ReceiptStatus.complete) return ErasureResult.accepted;
          return ErasureResult.unconfirmed;
        }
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

  /// Brings device state in line with the server. Used at launch, on the
  /// sign-in screen, after reauthentication fails and after a 401.
  ///
  /// - reserved + server pending/complete → mark accepted, run cleanup.
  /// - reserved + unconfirmed → erase nothing; keep the receipt.
  /// - accepted and not yet cleaned → (re)run cleanup.
  /// - complete and cleaned → discard the receipt.
  ///
  /// Returns the server status, or null when no receipt is saved.
  static Future<ReceiptStatus?> reconcile() async {
    var p = await pending();
    if (p == null) return null;
    final status = await client.lookupReceipt(p.receiptId);
    if (!p.accepted) {
      if (status == ReceiptStatus.unconfirmed) return status;
      p = p.asAccepted();
      await _save(p);
    }
    if (!p.cleaned) p = await _cleanup(p);
    if (status == ReceiptStatus.complete && p.cleaned) await discard();
    return status;
  }

  /// Erases the saved account's local data even if nobody is signed in.
  /// Reminders are cancelled and the session signed out only when that
  /// account (or nobody) is the one on the device now. `cleaned` is set
  /// only if the encrypted store was fully erased, so failures are retried
  /// by the next [reconcile].
  static Future<PendingErasure> _cleanup(PendingErasure p) async {
    final current = client.currentUid;
    final sameOrNone = current == null || current == p.uid;
    if (sameOrNone) {
      try { await client.cancelReminders(); } catch (_) {}
    }
    final erased = await ProtectedStore.eraseAccount(p.uid);
    if (current == p.uid) {
      try { await client.signOut(); } catch (_) {}
    }
    if (sameOrNone) {
      try { await client.clearOfflineCache(); } catch (_) {}
    }
    final updated = p.asAccepted(cleaned: erased);
    await _save(updated);
    return updated;
  }

  /// Back-compat for callers from Phase 1.1.
  static Future<void> finishLocalCleanup(String uid) async {
    final p = await pending();
    if (p != null && p.uid == uid && p.accepted) {
      await _cleanup(p);
    }
  }

  static Future<ReceiptStatus> lookup(String receiptId) => client.lookupReceipt(receiptId);

  /// User-facing text. Unconfirmed outcomes never claim nothing was deleted.
  static String messageFor(ErasureResult r) {
    switch (r) {
      case ErasureResult.accepted:
        return 'Your account is being deleted.';
      case ErasureResult.reauthFailed:
        return 'That password did not work, or your sign-in expired. Please try again.';
      case ErasureResult.unconfirmed:
        return "We couldn't confirm whether your deletion request reached our servers. Check your connection and tap \"Finish deleting account\" to retry — retrying is safe.";
      case ErasureResult.failed:
        return 'The account could not be deleted right now. Please try again later.';
    }
  }
}
