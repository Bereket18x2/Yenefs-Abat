import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:yenefs_abat/app_exports.dart';

/// Window-level privacy for sensitive screens.
///
/// Android: sets FLAG_SECURE (via MainActivity's `yenefs_abat/privacy`
/// channel) while at least one sensitive screen is mounted — screenshots
/// and screen recordings come out black and the recent-apps preview is
/// blank. Reference-counted, so pushing History on top of Confession keeps
/// the flag until both are gone.
class ScreenPrivacy {
  ScreenPrivacy._();
  static const MethodChannel _channel = MethodChannel('yenefs_abat/privacy');
  static int _holders = 0;

  static Future<void> acquire() async {
    _holders++;
    if (_holders == 1) await _setSecure(true);
  }

  static Future<void> release() async {
    if (_holders == 0) return;
    _holders--;
    if (_holders == 0) await _setSecure(false);
  }

  static Future<void> _setSecure(bool secure) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('setSecure', {'secure': secure});
    } on MissingPluginException {
      // Not running inside MainActivity (e.g. widget tests).
    } on PlatformException {
      // Never block the screen over a failed privacy flag.
    }
  }
}

/// Wrap a sensitive screen's content. Besides the Android flag above, it
/// paints an opaque cover whenever the app is not in the foreground, so
/// the iOS app-switcher snapshot (taken as the app becomes inactive) shows
/// nothing private either.
class SensitiveScreen extends StatefulWidget {
  final bool isDark;
  final Widget child;
  const SensitiveScreen({super.key, required this.isDark, required this.child});
  @override
  State<SensitiveScreen> createState() => _SensitiveScreenState();
}

class _SensitiveScreenState extends State<SensitiveScreen> with WidgetsBindingObserver {
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ScreenPrivacy.acquire();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cover = state != AppLifecycleState.resumed;
    if (cover != _covered) setState(() => _covered = cover);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ScreenPrivacy.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    return Stack(children: [
      widget.child,
      if (_covered)
        Positioned.fill(
          child: ColoredBox(
            color: c.bg,
            child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.lock_outline_rounded, size: 40, color: c.goldText),
              const SizedBox(height: 10),
              Text('የነፍስ አባት', style: TextStyle(color: c.text, fontSize: 20, fontWeight: FontWeight.w800, decoration: TextDecoration.none)),
            ])),
          ),
        ),
    ]);
  }
}
