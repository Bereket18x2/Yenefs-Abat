import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../firebase_options.dart';

/// Each staging build must supply the public Firebase app configuration for
/// its own platform. Provider credentials belong exclusively in Functions.
Future<void> initializeCloud() async {
  const environment = String.fromEnvironment(
    'FIREBASE_ENV',
    defaultValue: 'production',
  );
  final FirebaseOptions options;
  switch (environment) {
    case 'production':
      options = DefaultFirebaseOptions.currentPlatform;
    case 'staging':
      const key = String.fromEnvironment('STAGING_FIREBASE_API_KEY');
      const id = String.fromEnvironment('STAGING_FIREBASE_APP_ID');
      const sender = String.fromEnvironment('STAGING_FIREBASE_SENDER_ID');
      if ([key, id, sender].any((s) => s.isEmpty)) {
        throw StateError('Missing staging Firebase app configuration');
      }
      options = const FirebaseOptions(
        projectId: 'yenefs-abat-staging',
        apiKey: key,
        appId: id,
        messagingSenderId: sender,
      );
    default:
      throw StateError('Unknown Firebase environment');
  }
  final app = await Firebase.initializeApp(options: options);
  if (app.options.projectId != options.projectId) {
    throw StateError('Firebase project mismatch');
  }
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: false,
  );
}
