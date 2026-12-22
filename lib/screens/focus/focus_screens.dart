import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemChrome, SystemUiMode;
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// FOCUS MODE — respectful in-app prayer/penance focus session
//
// This screen deliberately does NOT and CANNOT lock the device or block
// other apps — Flutter has no such capability without invasive
// device-administrator permissions that Google Play scrutinizes heavily
// and that this app does not request. It's an immersive, distraction-free
// screen the user can always leave via the "hold to exit" control.
// ═══════════════════════════════════════════════

class FocusSetupScreen extends StatefulWidget {
  final bool isDark;
  const FocusSetupScreen({super.key, required this.isDark});
  @override
  State<FocusSetupScreen> createState() => _FocusSetupScreenState();
}

class _FocusSetupScreenState extends State<FocusSetupScreen> {
  int _minutes = 10;

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(child: Column(children: [
        Container(
          color: c.hero, padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Row(children: [
            GestureDetector(onTap: () => Navigator.pop(context), child: Icon(Icons.arrow_back_ios, color: c.gold, size: 20)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('FOCUS MODE', style: TextStyle(fontSize: 16, color: c.text, letterSpacing: 2, fontWeight: FontWeight.w800)),
              Text('የማተኮሪያ ጊዜ', style: TextStyle(fontSize: 13, color: c.muted, fontStyle: FontStyle.italic)),
            ]),
          ]),
        ),
        ManuscriptBand(isDark: widget.isDark),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const SizedBox(height: 10),
            const Text('🕯️', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 18),
            Text('Set aside quiet time for prayer', style: TextStyle(fontSize: 18, color: c.text, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
            Text('ለጸሎት ጸጥ ያለ ጊዜ ይመድቡ', style: TextStyle(fontSize: 13, color: c.gold, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.gold, width: 0.5)),
              child: Text(
                'This is a gentle, respectful screen to help you set the phone aside during prayer — it cannot lock your device or block other apps. Hold the exit button at any time to leave.\n\nይህ ስልክዎን ወደ ጎን ለማድረግ የሚረዳ ገር ገጽ ነው። መሣሪያዎን ሊቆልፍ ወይም ሌሎች መተግበሪያዎችን ሊያግድ አይችልም። ለመውጣት በማንኛውም ጊዜ የመውጫ ቁልፉን ተጭነው ይያዙ።',
                style: TextStyle(color: c.text, fontSize: 12.5, height: 1.7), textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 28),
            Text('Choose a duration', style: TextStyle(color: c.muted, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1.5)),
            const SizedBox(height: 14),
            Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [5, 10, 15, 30].map((m) =>
              GestureDetector(
                onTap: () => setState(() => _minutes = m),
                child: Container(
                  width: 72, height: 72,
                  decoration: BoxDecoration(
                    gradient: _minutes == m ? const LinearGradient(colors: [Color(0xFFE3C878), Color(0xFFC9A84C), Color(0xFFA98937)]) : null,
                    color: _minutes == m ? null : c.card,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.gold, width: _minutes == m ? 0 : 0.5),
                  ),
                  child: Center(child: Text('$m\nmin', textAlign: TextAlign.center,
                    style: TextStyle(color: _minutes == m ? (widget.isDark ? const Color(0xFF1B120B) : Colors.white) : c.text, fontWeight: FontWeight.w700, fontSize: 13, height: 1.2))),
                ),
              ),
            ).toList()),
            const SizedBox(height: 32),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(
                fullscreenDialog: true,
                builder: (_) => FocusModeScreen(isDark: widget.isDark, duration: Duration(minutes: _minutes)),
              )),
              child: Container(
                width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFE3C878), Color(0xFFC9A84C), Color(0xFFA98937)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: c.gold.withAlpha(110), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: Center(child: Text('BEGIN FOCUS SESSION',
                  style: TextStyle(fontSize: 14, letterSpacing: 1.5, fontWeight: FontWeight.w800, color: widget.isDark ? const Color(0xFF1B120B) : Colors.white))),
              ),
            ),
          ]),
        )),
      ])),
    );
  }
}

class FocusModeScreen extends StatefulWidget {
  final bool isDark;
  final Duration duration;
  const FocusModeScreen({super.key, required this.isDark, required this.duration});
  @override
  State<FocusModeScreen> createState() => _FocusModeScreenState();
}

class _FocusModeScreenState extends State<FocusModeScreen> with SingleTickerProviderStateMixin {
  late Duration _remaining;
  Timer? _timer;
  bool _finished = false;
  bool _exiting = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _remaining = widget.duration;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WakelockPlus.enable();
    _pulseController = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    if (_remaining.inSeconds <= 1) {
      _timer?.cancel();
      setState(() { _remaining = Duration.zero; _finished = true; });
      _complete();
    } else {
      setState(() => _remaining -= const Duration(seconds: 1));
    }
  }

  Future<void> _complete() async {
    final prefs = await AccountPreferences.load();
    final count = (prefs.getInt('focus_sessions_completed') ?? 0) + 1;
    await prefs.setInt('focus_sessions_completed', count);
    if (!mounted) return;
    await maybeUnlockAchievement(context, 'focus_1', widget.isDark);
    if (count >= 10 && mounted) await maybeUnlockAchievement(context, 'focus_10', widget.isDark);
  }

  Future<void> _restoreSystemUi() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await WakelockPlus.disable();
  }

  // Completed sessions exit straight away. Leaving early — back button,
  // exit gesture, or the Exit button — opens the Reflection Gate first;
  // only once that concludes (finished or urgent-exited) do we actually
  // pop out of the focus session.
  Future<void> _attemptExit() async {
    if (_finished) { await _exit(); return; }
    if (_exiting) return;
    _exiting = true;
    final proceeded = await Navigator.push<bool>(context, MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => ReflectionGateScreen(isDark: widget.isDark, sessionDuration: widget.duration, remaining: _remaining),
    ));
    _exiting = false;
    if (proceeded == true) await _exit();
  }

  Future<void> _exit() async {
    await _restoreSystemUi();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    _restoreSystemUi();
    super.dispose();
  }

  String get _timeText {
    final m = _remaining.inMinutes.toString().padLeft(2, '0');
    final s = (_remaining.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) { if (!didPop) _attemptExit(); },
      child: Scaffold(
        backgroundColor: const Color(0xFF07060F),
        body: SafeArea(
          child: Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) => Opacity(
                  opacity: 0.55 + 0.45 * _pulseController.value,
                  child: Transform.scale(scale: 0.94 + 0.08 * _pulseController.value, child: child),
                ),
                child: Text(_finished ? '✝️' : '🕯️', style: const TextStyle(fontSize: 90)),
              ),
              const SizedBox(height: 32),
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(colors: [Color(0xFFE3C878), Color(0xFFC9A84C), Color(0xFFA98937)]).createShader(bounds),
                child: Text(_finished ? 'Amen' : _timeText,
                    style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 2)),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  _finished
                      ? 'Your focus session is complete. May God accept your prayer.\n\nየማተኮሪያ ጊዜዎ ተጠናቋል። እግዚአብሔር ጸሎትዎን ይቀበል።'
                      : 'Set your phone aside. Pray, or perform your penance, without distraction.\n\nስልክዎን ወደ ጎን ያድርጉ። ያለ ምንም መዘናጋት ይጸልዩ ወይም ንስሐዎን ይፈጽሙ።',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFC9BFA8), fontSize: 13.5, height: 1.8),
                ),
              ),
              const SizedBox(height: 48),
              if (_finished)
                GestureDetector(
                  onTap: _exit,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFE3C878), Color(0xFFC9A84C), Color(0xFFA98937)]), borderRadius: BorderRadius.circular(30)),
                    child: const Text('Done', style: TextStyle(color: Color(0xFF1B120B), fontWeight: FontWeight.w800, fontSize: 15)),
                  ),
                )
              else
                GestureDetector(
                  onTap: _attemptExit,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white24, width: 1)),
                    child: const Text('Exit', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
