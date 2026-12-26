
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import 'app_exports.dart';
import 'core/firebase_environment.dart';

// Re-export every app library so `package:yenefs_abat/main.dart` keeps
// exposing the same public API it did when the whole app lived here.
export 'app_exports.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await initializeCloud();
  } catch (e) {
    if (const String.fromEnvironment('FIREBASE_ENV', defaultValue: 'production') != 'production') rethrow;
    if (kDebugMode) debugPrint('Firebase initialization unavailable');
  }
  await loadAppSettings();
  await initNotifications();
  runApp(const YenefsAbatApp());
}
