import 'dart:ui' show PlatformDispatcher;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// APP
// ═══════════════════════════════════════════════

class YenefsAbatApp extends StatefulWidget {
  const YenefsAbatApp({super.key});
  @override
  State<YenefsAbatApp> createState() => _YenefsAbatAppState();
}

class _YenefsAbatAppState extends State<YenefsAbatApp> with WidgetsBindingObserver {
  bool _profileLoaded = false;
  UserProfile? _profile;
  bool _needsLogin = false;
  bool _showOnboarding = false;
  bool _showSplash = true;
  Brightness _platformBrightness = PlatformDispatcher.instance.platformBrightness;

  bool get _isDark {
    switch (themeModeNotifier.value) {
      case ThemeMode.dark: return true;
      case ThemeMode.light: return false;
      case ThemeMode.system: return _platformBrightness == Brightness.dark;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    themeModeNotifier.addListener(_onThemeChanged);
    _loadProfile();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    setState(() => _platformBrightness = PlatformDispatcher.instance.platformBrightness);
  }

  void _onThemeChanged() => setState(() {});

  // Onboarding is tracked per-account (per Firebase uid), not per-device —
  // otherwise, once any account dismisses the tour, a brand new account
  // signing up on the same phone would never see it.
  Future<bool> _tourNotSeenBy(String uid) async {
    final prefs = await AccountPreferences.load();
    return !(prefs.getBool('onboarding_done_$uid') ?? false);
  }

  Future<void> _loadProfile() async {
    final prefs = await AccountPreferences.load();
    fontSizeNotifier.value = prefs.getDouble('font_size') ?? 1.0;
    angelVisibleNotifier.value = prefs.getBool('angel_visible') ?? true;
    try {
      // If a deletion was accepted but the app stopped before local cleanup,
      // finish it now (erase protected data, cancel reminders, sign out).
      final erasure = await AccountDeletionService.pending();
      final signedIn = FirebaseAuth.instance.currentUser;
      if (erasure != null && erasure.accepted && signedIn?.uid == erasure.uid) {
        await AccountDeletionService.finishLocalCleanup(erasure.uid);
      }
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Reload to get latest emailVerified status
        await user.reload();
        final fresh = FirebaseAuth.instance.currentUser;
        if (fresh != null && !fresh.emailVerified) {
          // Not verified → do not grant access
          setState(() { _profileLoaded = true; _needsLogin = true; _profile = null; });
          return;
        }
        final doc = await FirebaseFirestore.instance.collection('users').doc(fresh!.uid).get();
        if (doc.exists) {
          final data = doc.data()!;
          final showTour = await _tourNotSeenBy(fresh.uid);
          setState(() {
            _profile = UserProfile(
              name: data['name'] ?? '',
              contact: fresh.email ?? data['contact'] ?? '',
              age: data['age'] ?? 0,
              gender: data['gender'] ?? '',
              role: data['role'] ?? '',
              verified: fresh.emailVerified,
            );
            _needsLogin = false;
            _showOnboarding = showTour;
            _profileLoaded = true;
          });
          return;
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('loadProfile error: $e');
    }
    setState(() { _profileLoaded = true; _needsLogin = false; _profile = null; });
  }

  void _onProfileSaved(UserProfile p) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final showTour = uid != null && await _tourNotSeenBy(uid);
    setState(() { _profile = p; _needsLogin = false; _showOnboarding = showTour; });
  }

  Future<void> _finishOnboarding() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final prefs = await AccountPreferences.load();
      await prefs.setBool('onboarding_done_$uid', true);
    }
    setState(() => _showOnboarding = false);
  }

  // Called after Settings has cancelled reminders and signed out of
  // Firebase: return to the sign-in screen within this same app instance
  // (previously a second MaterialApp was pushed on top of the first).
  void _onSignedOut() {
    setState(() { _profile = null; _needsLogin = false; _showOnboarding = false; });
  }

  void _toggleTheme() => setThemeMode(_isDark ? ThemeMode.light : ThemeMode.dark);

  Widget _home() {
    if (_showSplash) {
      return SplashScreen(key: const ValueKey('splash'), isDark: _isDark, onDone: () => setState(() => _showSplash = false));
    }
    if (!_profileLoaded) {
      return Scaffold(key: const ValueKey('loading'), body: Center(child: CircularProgressIndicator(color: AppColors(_isDark).gold)));
    }
    if (_showOnboarding) {
      return OnboardingScreen(key: const ValueKey('onboarding'), isDark: _isDark, onFinish: _finishOnboarding);
    }
    if (_profile == null || _needsLogin) {
      return SignInScreen(key: const ValueKey('signin'), onSaved: _onProfileSaved, isDark: _isDark);
    }
    return MainScreen(key: const ValueKey('main'), isDark: _isDark, onToggleTheme: _toggleTheme, profile: _profile!, onSignedOut: _onSignedOut);
  }

  @override
  Widget build(BuildContext context) {
    final mode = themeModeNotifier.value;
    return MaterialApp(
      title: 'Yenefs Abat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(dark: false),
      darkTheme: AppTheme.build(dark: true),
      // Screens are driven by the resolved isDark flag; keep the Material
      // theme in lock-step so dialogs and pickers match.
      themeMode: mode == ThemeMode.system ? ThemeMode.system : (_isDark ? ThemeMode.dark : ThemeMode.light),
      themeAnimationDuration: const Duration(milliseconds: 350),
      // Cross-fade between splash → sign-in → home instead of hard cuts.
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: _home(),
      ),
      builder: (context, child) => ValueListenableBuilder<double>(
        valueListenable: fontSizeNotifier,
        builder: (context, scale, _) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    );
  }
}
