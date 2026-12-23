import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import 'app_exports.dart';
import 'firebase_options.dart';

// Re-export every app library so `package:yenefs_abat/main.dart` keeps
// exposing the same public API it did when the whole app lived here.
export 'app_exports.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    if (kDebugMode) debugPrint('Firebase init error: $e');
  }
  await loadAppSettings();
  await initNotifications();
  runApp(const YenefsAbatApp());
}
