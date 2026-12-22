import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Device-wide display settings, shared across accounts on this phone.
/// (Per-account data goes through AccountPreferences instead.)

final ValueNotifier<double> fontSizeNotifier = ValueNotifier<double>(1.0);
final ValueNotifier<bool> angelVisibleNotifier = ValueNotifier<bool>(true);

/// Light / dark / follow-the-system. Persisted under 'theme_mode'.
final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier<ThemeMode>(ThemeMode.system);

const String _themeModeKey = 'theme_mode';

ThemeMode _parseThemeMode(String? v) {
  switch (v) {
    case 'light': return ThemeMode.light;
    case 'dark': return ThemeMode.dark;
    default: return ThemeMode.system;
  }
}

/// Reads the device-wide display settings before the first frame, so the
/// splash screen already renders in the user's chosen theme and text size.
Future<void> loadAppSettings() async {
  final prefs = await SharedPreferences.getInstance();
  fontSizeNotifier.value = prefs.getDouble('font_size') ?? 1.0;
  angelVisibleNotifier.value = prefs.getBool('angel_visible') ?? true;
  themeModeNotifier.value = _parseThemeMode(prefs.getString(_themeModeKey));
}

Future<void> setThemeMode(ThemeMode mode) async {
  themeModeNotifier.value = mode;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_themeModeKey, mode.name);
}
