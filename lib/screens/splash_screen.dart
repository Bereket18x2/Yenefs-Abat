import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// SPLASH SCREEN
// ═══════════════════════════════════════════════

/// Parchment splash: the logo rises inside a gilded ring, then the Ge'ez
/// title, the knotted rule and the Latin wordmark arrive in sequence.
/// Honors the system "remove animations" setting.
class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  final bool isDark;
  const SplashScreen({super.key, required this.onDone, this.isDark = false});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  late final Animation<double> _logo = CurvedAnimation(parent: _ctrl, curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic));
  late final Animation<double> _title = CurvedAnimation(parent: _ctrl, curve: const Interval(0.30, 0.75, curve: Curves.easeOutCubic));
  late final Animation<double> _rule = CurvedAnimation(parent: _ctrl, curve: const Interval(0.50, 0.90, curve: Curves.easeOutCubic));
  late final Animation<double> _tagline = CurvedAnimation(parent: _ctrl, curve: const Interval(0.65, 1.0, curve: Curves.easeOut));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.of(context).disableAnimations) {
        _ctrl.value = 1;
      } else {
        _ctrl.forward();
      }
    });
    // Hold on screen for ~2s total regardless of how fast the entrance
    // animation finishes, then hand off to the real routing decision.
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _rise(Animation<double> a, Widget child, {double dy = 14}) => AnimatedBuilder(
        animation: a,
        builder: (_, c) => Opacity(opacity: a.value, child: Transform.translate(offset: Offset(0, dy * (1 - a.value)), child: c)),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    return Scaffold(
      backgroundColor: c.bg,
      body: ParchmentBackground(
        isDark: widget.isDark,
        child: Semantics(
          label: 'Yenefs Abat, የነፍስ አባት. Loading.',
          child: Column(children: [
            SafeArea(bottom: false, child: ManuscriptBand(isDark: widget.isDark, height: 12)),
            Expanded(
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  AnimatedBuilder(
                    animation: _logo,
                    builder: (_, child) => Opacity(
                      opacity: _logo.value,
                      child: Transform.scale(scale: 0.82 + 0.18 * _logo.value, child: child),
                    ),
                    child: Container(
                      width: 148, height: 148,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const SweepGradient(colors: [Color(0xFFE9C77B), Color(0xFFA6772A), Color(0xFFF3DDA0), Color(0xFFA6772A), Color(0xFFE9C77B)]),
                        boxShadow: [BoxShadow(color: c.gold.withAlpha(widget.isDark ? 90 : 110), blurRadius: 40, spreadRadius: 4)],
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(shape: BoxShape.circle, color: c.card),
                        child: ClipOval(child: Image.asset('assets/images/logo.png', fit: BoxFit.cover)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  _rise(_title, Text('የነፍስ አባት',
                      style: TextStyle(fontSize: 34, height: 1.2, color: c.text, fontWeight: FontWeight.w800))),
                  const SizedBox(height: 12),
                  AnimatedBuilder(
                    animation: _rule,
                    builder: (_, _) => Opacity(opacity: _rule.value, child: ManuscriptRule(isDark: widget.isDark, width: 40 + 110 * _rule.value)),
                  ),
                  const SizedBox(height: 12),
                  _rise(_tagline, Column(children: [
                    Text('YENEFS ABAT', style: TextStyle(fontSize: 14, color: c.goldText, letterSpacing: 6, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text('መንፈሳዊ አጋርዎ · Your spiritual companion', style: TextStyle(fontSize: 12.5, color: c.muted)),
                  ]), dy: 8),
                ]),
              ),
            ),
            SafeArea(top: false, child: ManuscriptBand(isDark: widget.isDark, height: 12)),
          ]),
        ),
      ),
    );
  }
}
