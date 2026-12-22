import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';


class AccountPreferences {
  final SharedPreferences _prefs;
  final String? _uid;
  AccountPreferences(this._prefs, this._uid);

  static Future<AccountPreferences> load() async {
    final uid = Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser?.uid;
    return AccountPreferences(await SharedPreferences.getInstance(), uid);
  }

  String _key(String key) {
    if (key == 'font_size' || key == 'angel_visible' || key.startsWith('onboarding_done_')) return key;
    return 'account:${_uid ?? "guest"}:$key';
  }
  String? getString(String key) => _prefs.getString(_key(key));
  Future<bool> setString(String key, String value) => _prefs.setString(_key(key), value);
  bool? getBool(String key) => _prefs.getBool(_key(key));
  Future<bool> setBool(String key, bool value) => _prefs.setBool(_key(key), value);
  int? getInt(String key) => _prefs.getInt(_key(key));
  Future<bool> setInt(String key, int value) => _prefs.setInt(_key(key), value);
  double? getDouble(String key) => _prefs.getDouble(_key(key));
  Future<bool> setDouble(String key, double value) => _prefs.setDouble(_key(key), value);
  List<String>? getStringList(String key) => _prefs.getStringList(_key(key));
  Future<bool> setStringList(String key, List<String> value) => _prefs.setStringList(_key(key), value);
  Future<bool> remove(String key) => _prefs.remove(_key(key));
}
