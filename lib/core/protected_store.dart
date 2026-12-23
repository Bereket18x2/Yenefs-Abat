import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Encrypted, account-scoped storage for the app's most sensitive local
/// data: the confession checklist and notes, saved confessions, the last
/// confession date, assigned penance, the reflection journal and the AI
/// chat history.
///
/// Values live in flutter_secure_storage — encrypted with a key held by the
/// Android Keystore / iOS Keychain, never by the app's own files — under a
/// per-account namespace `protected:<firebase uid>:<key>`, so two accounts
/// on one phone never see each other's entries. On iOS items are
/// `first_unlock_this_device`: excluded from iCloud Keychain sync and
/// device-to-device migration.
///
/// Older versions kept these keys in plain SharedPreferences
/// (`account:<uid>:<key>`, see AccountPreferences). [load] moves any such
/// value into encrypted storage and deletes the plaintext copy.
///
/// The API mirrors AccountPreferences (sync reads from a snapshot loaded
/// once, async writes) so screens can switch with minimal changes.
class ProtectedStore {
  static const FlutterSecureStorage _secure = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );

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

  static String _currentAccount() {
    final uid = Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser?.uid;
    return uid ?? 'guest';
  }

  static String _secureNamespace(String account) => 'protected:$account:';
  static String _legacyNamespace(String account) => 'account:$account:';

  static Future<ProtectedStore> load() async {
    final account = _currentAccount();
    final ns = _secureNamespace(account);
    final values = <String, String>{};
    final all = await _secure.readAll();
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
        await _secure.write(key: '$ns$key', value: value);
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
    await _secure.write(key: '$_namespace$key', value: value);
  }

  Future<void> setBool(String key, bool value) => setString(key, value ? 'true' : 'false');

  Future<void> remove(String key) async {
    _values.remove(key);
    await _secure.delete(key: '$_namespace$key');
  }

  /// Removes every locally stored trace of [uid] on this device: encrypted
  /// entries, account-scoped preferences, and the per-account onboarding
  /// flag. Device-wide display settings (theme, text size) are kept.
  static Future<void> eraseAccount(String uid) async {
    final ns = _secureNamespace(uid);
    try {
      final all = await _secure.readAll();
      for (final k in all.keys.where((k) => k.startsWith(ns))) {
        await _secure.delete(key: k);
      }
    } catch (e) {
      debugPrint('Protected store erase incomplete: ${e.runtimeType}');
    }
    final prefs = await SharedPreferences.getInstance();
    final legacyNs = _legacyNamespace(uid);
    for (final k in prefs.getKeys().toList()) {
      if (k.startsWith(legacyNs) || k == 'onboarding_done_$uid') await prefs.remove(k);
    }
  }
}
