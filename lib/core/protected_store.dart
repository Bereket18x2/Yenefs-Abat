import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Minimal encrypted key/value interface, so tests can substitute an
/// in-memory or failing store for the platform keystore.
abstract class SecureKeyValueStore {
  Future<Map<String, String>> readAll();
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// flutter_secure_storage: values are encrypted with a key held by the
/// Android Keystore / iOS Keychain, never by the app's own files. On iOS
/// items are `first_unlock_this_device`: excluded from iCloud Keychain sync
/// and device-to-device migration.
class PlatformSecureStore implements SecureKeyValueStore {
  const PlatformSecureStore();
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );
  @override
  Future<Map<String, String>> readAll() => _storage.readAll();
  @override
  Future<String?> read(String key) => _storage.read(key: key);
  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Encrypted, account-scoped storage for the app's most sensitive local
/// data: the confession checklist and notes, saved confessions, the last
/// confession date, assigned penance, the reflection journal and the AI
/// chat history.
///
/// Values live under a per-account namespace `protected:<firebase uid>:<key>`
/// so two accounts on one phone never see each other's entries.
///
/// Older versions kept these keys in plain SharedPreferences
/// (`account:<uid>:<key>`, see AccountPreferences). [load] moves any such
/// value into encrypted storage and deletes the plaintext copy.
///
/// The API mirrors AccountPreferences (sync reads from a snapshot loaded
/// once, async writes) so screens can switch with minimal changes.
class ProtectedStore {
  /// The encrypted backend. Replaced only in tests.
  static SecureKeyValueStore backend = const PlatformSecureStore();

  /// Resolves the signed-in account. Replaced only in tests.
  @visibleForTesting
  static String Function() accountResolver = _firebaseAccount;

  static String _firebaseAccount() {
    final uid = Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser?.uid;
    return uid ?? 'guest';
  }

  /// Keys that must never be stored in plain SharedPreferences.
  static bool isProtectedKey(String key) =>
      key.startsWith('sin_') ||
      const {
        'confession_saved', 'confession_saved_at', 'confession_history', 'last_confession',
        'reflection_journal', 'ai_chat_history', 'penance_items',
      }.contains(key);

  final String _namespace;
  final Map<String, String> _values;
  ProtectedStore._(this._namespace, this._values);

  static String _secureNamespace(String account) => 'protected:$account:';
  static String _legacyNamespace(String account) => 'account:$account:';

  /// Loads the signed-in account's store, or [account]'s when given.
  static Future<ProtectedStore> load({String? account}) async {
    account ??= accountResolver();
    final ns = _secureNamespace(account);
    final values = <String, String>{};
    final all = await backend.readAll();
    all.forEach((k, v) { if (k.startsWith(ns)) values[k.substring(ns.length)] = v; });
    await _migrateLegacy(account, ns, values);
    return ProtectedStore._(ns, values);
  }

  static Future<void> _migrateLegacy(String account, String ns, Map<String, String> values) async {
    final prefs = await SharedPreferences.getInstance();
    final legacyNs = _legacyNamespace(account);
    for (final fullKey in prefs.getKeys().toList()) {
      if (!fullKey.startsWith(legacyNs)) continue;
      final key = fullKey.substring(legacyNs.length);
      if (!isProtectedKey(key)) continue;
      final raw = prefs.get(fullKey);
      if (raw == null) continue;
      // An encrypted value already present wins; the plaintext copy is
      // stale either way and is removed.
      if (!values.containsKey(key)) {
        final value = raw.toString();
        await backend.write('$ns$key', value);
        values[key] = value;
      }
      await prefs.remove(fullKey);
    }
  }

  String? getString(String key) => _values[key];
  bool? getBool(String key) {
    final v = _values[key];
    if (v == null) return null;
    return v == 'true';
  }

  Future<void> setString(String key, String value) async {
    _values[key] = value;
    await backend.write('$_namespace$key', value);
  }

  Future<void> setBool(String key, bool value) => setString(key, value ? 'true' : 'false');

  Future<void> remove(String key) async {
    _values.remove(key);
    await backend.delete('$_namespace$key');
  }

  /// Removes every locally stored trace of [uid] on this device: encrypted
  /// entries, account-scoped preferences, and the per-account onboarding
  /// flag. Device-wide display settings (theme, text size) and other
  /// accounts' data are kept.
  ///
  /// Returns false if the encrypted store could not be fully erased, so
  /// callers can retry later; plaintext preferences are removed regardless.
  static Future<bool> eraseAccount(String uid) async {
    final ns = _secureNamespace(uid);
    var complete = true;
    try {
      final all = await backend.readAll();
      for (final k in all.keys.where((k) => k.startsWith(ns))) {
        await backend.delete(k);
      }
    } catch (e) {
      complete = false;
      debugPrint('Protected store erase incomplete: ${e.runtimeType}');
    }
    final prefs = await SharedPreferences.getInstance();
    final legacyNs = _legacyNamespace(uid);
    for (final k in prefs.getKeys().toList()) {
      if (k.startsWith(legacyNs) || k == 'onboarding_done_$uid') await prefs.remove(k);
    }
    return complete;
  }
}
