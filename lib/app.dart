import 'dart:async';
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
  static void requestSignIn(BuildContext context, {Widget? destination}) {
    final app = context.findAncestorStateOfType<_YenefsAbatAppState>();
    Navigator.of(context).popUntil((route) => route.isFirst);
    app?._beginSignIn(destination);
  }

  @override
  State<YenefsAbatApp> createState() => _YenefsAbatAppState();
}

class _YenefsAbatAppState extends State<YenefsAbatApp> with WidgetsBindingObserver {
  bool _profileLoaded = false;
  UserProfile? _profile;
  final _navigator = GlobalKey<NavigatorState>();
  Widget? _destination;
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

    try {
      // Reconcile any deletion started on this phone: a reserved receipt the
      // server knows (lost response) or an accepted one whose local cleanup
      // never finished is cleaned up now, even if signed out.
      await AccountDeletionService.reconcile();
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Reload to get latest emailVerified status
        await user.reload().timeout(const Duration(seconds: 5));
        final fresh = FirebaseAuth.instance.currentUser;
        if (fresh != null && !fresh.emailVerified) {
          // Not verified → do not grant access
          setState(() { _profileLoaded = true; _needsLogin = false; _profile = null; });
          return;
        }
        final doc = await FirebaseFirestore.instance.collection('users').doc(fresh!.uid).get().timeout(const Duration(seconds: 5));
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
      if (kDebugMode) debugPrint('Cloud profile unavailable');
    }
    setState(() { _profileLoaded = true; _needsLogin = false; _profile = null; });
  }

  void _onProfileSaved(UserProfile p) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    // Logout cancelled every reminder: bring this account's back.
    await notificationsPlugin.cancelAll();
    if (uid != null) await ReminderRestorer.restoreForAccount(uid);
    final showTour = uid != null && await _tourNotSeenBy(uid);
    if (!mounted) return;
    setState(() { _profile = p; _needsLogin = false; _showOnboarding = showTour; });
    if (!showTour) _openDestination();
  }

  Future<void> _finishOnboarding() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final prefs = await AccountPreferences.load();
      await prefs.setBool('onboarding_done_$uid', true);
    }
    setState(() => _showOnboarding = false);
    _openDestination();
  }

  // Called after Settings has cancelled reminders and signed out of
  // Firebase: return to the sign-in screen within this same app instance
  // (previously a second MaterialApp was pushed on top of the first).
  void _onSignedOut() {
    unawaited(ReminderRestorer.restoreForAccount('guest'));
    setState(() { _profile = null; _needsLogin = false; _showOnboarding = false; });
  }

  void _beginSignIn(Widget? destination) {
    setState(() { _destination = destination; _needsLogin = true; });
  }

  void _openDestination() {
    final next = _destination;
    _destination = null;
    if (next != null) WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigator.currentState?.push(MaterialPageRoute(builder: (_) => next));
    });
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
    if (_needsLogin) {
      return Scaffold(key: const ValueKey('signin'), body: SafeArea(child: Column(children: [
        Align(alignment: Alignment.centerLeft, child: TextButton.icon(
          icon: const Icon(Icons.arrow_back), label: const Text('Continue offline · ይመለሱ'),
          onPressed: () async {
            await FirebaseAuth.instance.signOut();
            if (mounted) setState(() { _needsLogin = false; _profile = null; _destination = null; });
          })),
        Expanded(child: SignInScreen(onSaved: _onProfileSaved, isDark: _isDark)),
      ])));
    }
    return MainScreen(key: const ValueKey('main'), isDark: _isDark, onToggleTheme: _toggleTheme, profile: _profile ?? UserProfile(name: 'Friend', contact: '', age: 0, gender: '', role: ''), onSignedOut: _onSignedOut);
  }

  @override
  Widget build(BuildContext context) {
    final mode = themeModeNotifier.value;
    return MaterialApp(
      navigatorKey: _navigator,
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
          child: AppLockGate(showSplash: _showSplash, child: child!),
        ),
      ),
    );
  }
}
