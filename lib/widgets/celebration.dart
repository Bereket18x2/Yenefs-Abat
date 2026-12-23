import 'dart:math' as math;

import 'package:flutter/material.dart';


// ═══════════════════════════════════════════════
// CELEBRATION BURST — gold confetti + banner shown on a streak milestone
// ═══════════════════════════════════════════════

class _Particle {
  final double angle, speed, size;
  final Color color;
  _Particle({required this.angle, required this.speed, required this.color, required this.size});
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double t; // animation progress, 0..1
  _ConfettiPainter(this.particles, this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final progress = Curves.easeOut.transform(t);
    final opacity = (1 - t).clamp(0.0, 1.0);
    for (final p in particles) {
      final dist = p.speed * progress;
      final dx = math.cos(p.angle) * dist;
      final dy = math.sin(p.angle) * dist + 60 * progress * progress; // gentle fall
      final paint = Paint()..color = p.color.withAlpha((opacity * 255).round());
      canvas.drawCircle(center + Offset(dx, dy), p.size * (1 - t * 0.3), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => oldDelegate.t != t;
}

class _CelebrationBurst extends StatefulWidget {
  final String message;
  final Color color;
  final bool isDark;
  final VoidCallback onDone;
  const _CelebrationBurst({required this.message, required this.color, required this.isDark, required this.onDone});
  @override
  State<_CelebrationBurst> createState() => _CelebrationBurstState();
}

class _CelebrationBurstState extends State<_CelebrationBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  late final List<_Particle> _particles = List.generate(36, (i) {
    final rnd = math.Random(i * 7919 + DateTime.now().millisecond);
    final colors = [widget.color, const Color(0xFFFFD700), const Color(0xFFFFF3C4), Colors.white];
    return _Particle(
      angle: rnd.nextDouble() * 2 * math.pi,
      speed: 80 + rnd.nextDouble() * 140,
      color: colors[rnd.nextInt(colors.length)],
      size: 4 + rnd.nextDouble() * 5,
    );
  });

  @override
  void initState() {
    super.initState();
    _ctrl.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) {
          final bannerOpacity = Curves.easeOut.transform((1 - (_ctrl.value - 0.15).abs() / 0.5).clamp(0.0, 1.0)).clamp(0.0, 1.0);
          final bannerScale = 0.6 + 0.4 * Curves.easeOutBack.transform(math.min(1, _ctrl.value / 0.35));
          return Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _ConfettiPainter(_particles, _ctrl.value))),
            Center(
              child: Opacity(
                opacity: bannerOpacity,
                child: Transform.scale(
                  scale: bannerScale,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                    decoration: BoxDecoration(
                      color: widget.isDark ? const Color(0xFF1E0A0A) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: widget.color, width: 1.5),
                      boxShadow: [BoxShadow(color: widget.color.withAlpha(120), blurRadius: 24, spreadRadius: 2)],
                    ),
                    child: Text(widget.message, textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: widget.isDark ? const Color(0xFFE8D5A0) : const Color(0xFF2C1810))),
                  ),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

void celebrateMilestone(BuildContext context, {required String message, required Color color, required bool isDark}) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => _CelebrationBurst(message: message, color: color, isDark: isDark, onDone: () => entry.remove()));
  overlay.insert(entry);
}
