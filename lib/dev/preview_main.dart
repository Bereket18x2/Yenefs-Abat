// DEBUG-ONLY screen gallery for design review and emulator screenshots.
//
//   flutter run -t lib/dev/preview_main.dart
//
// Renders the app's real screens with a demo profile and seeded local demo
// data, without signing in to Firebase. It is never referenced by the
// production entry point (lib/main.dart), so it is not part of release
// builds unless someone explicitly builds with `-t lib/dev/preview_main.dart`.
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../firebase_options.dart';
import '../main.dart';

final _demoProfile = UserProfile(
  name: 'Selam Tesfaye', contact: 'demo@example.com',
  age: 28, gender: 'Female', role: 'Memen (Believer)', verified: true,
);

Future<void> _seedDemoData() async {
  final prefs = await SharedPreferences.getInstance();
  const k = 'account:guest:';
  if (prefs.getBool('${k}preview_seeded') ?? false) return;
  final now = DateTime.now();
  String day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  await prefs.setString('${k}prayer_morning', '06:00');
  await prefs.setString('${k}prayer_noon', '12:30');
  await prefs.setString('${k}prayer_evening', '18:00');
  await prefs.setInt('${k}streak_count', 12);
  await prefs.setInt('${k}streak_longest', 21);
  await prefs.setString('${k}streak_last_checkin', day(now.subtract(const Duration(days: 1))));
  await prefs.setString('${k}last_confession', now.subtract(const Duration(days: 18)).toIso8601String());
  await prefs.setString('${k}penance_items', jsonEncode([
    {'type': 'Segdet (Prostrations)', 'amharic': 'ስግደት', 'icon': '🙇', 'totalCount': 100, 'completedCount': 64, 'frequency': 'Daily', 'finished': false, 'id': 'demo1', 'reminderEnabled': true, 'reminderHour': 6, 'reminderMinute': 30},
    {'type': 'Reading Psalms (Dawit)', 'amharic': 'መዝሙረ ዳዊት ማንበብ', 'icon': '📖', 'totalCount': 7, 'completedCount': 2, 'frequency': 'Weekly', 'finished': false, 'id': 'demo2', 'reminderEnabled': false},
  ]));
  await prefs.setString('${k}confession_history', jsonEncode([
    {'date': now.subtract(const Duration(days: 18)).toIso8601String(), 'sins': [
      {'amharic': 'ጸሎትን መተው', 'english': 'Neglecting prayer', 'note': ''},
    ]},
  ]));
  await prefs.setBool('${k}preview_seeded', true);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {}
  // Timezones without initNotifications(): the gallery must not pop permission dialogs.
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Africa/Addis_Ababa'));
  await _seedDemoData();
  runApp(const _PreviewApp());
}

class _PreviewApp extends StatefulWidget {
  const _PreviewApp();
  @override
  State<_PreviewApp> createState() => _PreviewAppState();
}

class _PreviewAppState extends State<_PreviewApp> {
  bool _dark = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(dark: false),
      darkTheme: AppTheme.build(dark: true),
      themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
      home: _Gallery(dark: _dark, onToggle: () => setState(() => _dark = !_dark)),
    );
  }
}

class _Gallery extends StatelessWidget {
  final bool dark;
  final VoidCallback onToggle;
  const _Gallery({required this.dark, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final entries = <String, WidgetBuilder>{
      'Splash': (_) => SplashScreen(onDone: () {}),
      'Onboarding': (ctx) => OnboardingScreen(isDark: dark, onFinish: () => Navigator.pop(ctx)),
      'Sign in': (_) => SignInScreen(isDark: dark, onSaved: (_) {}),
      'Main (home)': (_) => MainScreen(isDark: dark, onToggleTheme: onToggle, profile: _demoProfile),
      'Confession guide': (_) => ConfessionGuideScreen(isDark: dark),
      'Confession history': (_) => ConfessionHistoryScreen(isDark: dark),
      'AI assistant': (_) => AiAssistantScreen(isDark: dark),
      'Family': (_) => FamilyScreen(isDark: dark),
      'Fasting tracker': (_) => FastingTrackerScreen(isDark: dark),
      'Focus mode': (_) => FocusSetupScreen(isDark: dark),
    };
    return Scaffold(
      appBar: AppBar(title: Text('Preview — ${dark ? 'dark' : 'light'}')),
      body: ListView(children: [
        SizedBox(height: 64, child: ListTile(title: const Text('Toggle dark mode'), onTap: onToggle)),
        for (final e in entries.entries)
          SizedBox(height: 64, child: ListTile(
            title: Text(e.key),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: e.value)),
          )),
      ]),
    );
  }
}
