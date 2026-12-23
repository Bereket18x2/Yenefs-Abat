import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// FLOATING GUARDIAN ANGEL — draggable AI companion overlay
// ═══════════════════════════════════════════════

/// Draws a stylized, iconography-inspired angel: a robed silhouette, halo
/// ring, and a pair of gently swaying wings — abstract brushwork rather
/// than a cartoon mascot, in keeping with the app's reverent tone. Wings
/// are built from layered individual feathers (fanning and shading each
/// one separately) rather than a single solid shape, and the figure has
/// folded hands, a draped robe with fold-lines, and a soft, almond-eyed
/// face — closer to the restrained figures in Ethiopian iconography.
class AngelPainter extends CustomPainter {
  final double wingPhase; // 0..1, drives the wing sway
  final double haloPhase; // 0..1, drives the halo's soft pulse
  const AngelPainter({required this.wingPhase, required this.haloPhase});

  static const Color _gold = Color(0xFFF0D68C);
  static const Color _goldMid = Color(0xFFD9B65E);
  static const Color _goldDeep = Color(0xFF9A7A32);
  static const Color _ivory = Color(0xFFFFF6DE);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.56);
    final bw = size.width * 0.20, bh = size.height * 0.38;

    // Soft outer glow.
    canvas.drawCircle(center, size.width * 0.38,
        Paint()..color = _gold.withAlpha((55 + haloPhase * 35).round())..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15));

    // Wings, swaying gently on a sine cycle, drawn behind the body.
    final sway = math.sin(wingPhase * 2 * math.pi) * 0.14;
    final shoulder = Offset(center.dx, center.dy - bh * 0.12);
    _wing(canvas, shoulder, size, sway, mirrored: false);
    _wing(canvas, shoulder, size, sway, mirrored: true);

    // Halo — two concentric rings for depth, floating above the head.
    final haloCenter = Offset(center.dx, center.dy - bh * 1.14);
    final haloRect = Rect.fromCenter(center: haloCenter, width: size.width * 0.30, height: size.height * 0.095);
    canvas.drawOval(haloRect.inflate(2.2), Paint()
      ..color = _gold.withAlpha((70 + haloPhase * 60).round())
      ..style = PaintingStyle.stroke..strokeWidth = 3.2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4));
    canvas.drawOval(haloRect, Paint()
      ..color = _ivory.withAlpha((190 + haloPhase * 65).round())
      ..style = PaintingStyle.stroke..strokeWidth = 1.3);

    // Robed body — a bell-shaped silhouette, shaded with a radial
    // gradient so it reads as rounded rather than a flat cutout.
    final bodyTop = Offset(center.dx, center.dy - bh * 0.22);
    final bodyPath = ui.Path()
      ..moveTo(bodyTop.dx, bodyTop.dy)
      ..quadraticBezierTo(center.dx + bw, center.dy, center.dx + bw * 0.62, center.dy + bh * 0.66)
      ..quadraticBezierTo(center.dx, center.dy + bh * 0.86, center.dx - bw * 0.62, center.dy + bh * 0.66)
      ..quadraticBezierTo(center.dx - bw, center.dy, bodyTop.dx, bodyTop.dy)
      ..close();
    canvas.drawPath(bodyPath, Paint()..shader = RadialGradient(center: const Alignment(-0.3, -0.6), radius: 1.1, colors: [_ivory, _gold, _goldDeep])
        .createShader(bodyPath.getBounds()));
    // Drapery fold lines — a few soft strokes to suggest fabric.
    final foldPaint = Paint()..color = _goldDeep.withAlpha(90)..style = PaintingStyle.stroke..strokeWidth = 1.1;
    for (final dx in [-0.28, 0.0, 0.30]) {
      final fx = center.dx + bw * dx;
      canvas.drawPath(
        ui.Path()
          ..moveTo(fx, center.dy - bh * 0.05)
          ..quadraticBezierTo(fx + bw * 0.08, center.dy + bh * 0.35, fx + bw * 0.04, center.dy + bh * 0.72),
        foldPaint,
      );
    }

    // Folded hands / sleeves, crossed at the chest — a common gesture in
    // icon painting, and it reads as more figure-like than bare arms.
    final handsCenter = Offset(center.dx, center.dy - bh * 0.02);
    canvas.drawOval(Rect.fromCenter(center: handsCenter, width: bw * 0.62, height: bh * 0.16),
        Paint()..shader = LinearGradient(colors: [_gold, _goldMid]).createShader(Rect.fromCenter(center: handsCenter, width: bw * 0.62, height: bh * 0.16)));

    // Head — softly shaded, with the faintest suggestion of a serene,
    // almond-eyed face rather than literal cartoon features.
    final headCenter = Offset(center.dx, center.dy - bh * 0.48);
    final headRadius = size.width * 0.10;
    canvas.drawOval(Rect.fromCenter(center: headCenter, width: headRadius * 1.86, height: headRadius * 2.15),
        Paint()..shader = RadialGradient(center: const Alignment(-0.25, -0.4), colors: [_ivory, _gold, _goldMid]).createShader(Rect.fromCircle(center: headCenter, radius: headRadius)));
    final eyePaint = Paint()..color = _goldDeep.withAlpha(150)..style = PaintingStyle.stroke..strokeWidth = 1.0..strokeCap = StrokeCap.round;
    for (final dx in [-0.34, 0.34]) {
      final ex = headCenter.dx + headRadius * dx;
      final ey = headCenter.dy - headRadius * 0.02;
      canvas.drawArc(Rect.fromCenter(center: Offset(ex, ey), width: headRadius * 0.5, height: headRadius * 0.28), 0.15, math.pi - 0.3, false, eyePaint);
    }
  }

  void _wing(Canvas canvas, Offset shoulder, Size size, double sway, {required bool mirrored}) {
    final dir = mirrored ? -1.0 : 1.0;
    canvas.save();
    canvas.translate(shoulder.dx, shoulder.dy);
    canvas.rotate(dir * (0.30 + sway));
    final span = size.width * 0.50;
    // Five layered feathers fanning from the shoulder, each its own
    // tapered path so the wing reads as plumage rather than one shape.
    const feathers = [0.42, 0.62, 0.80, 0.95, 1.0];
    for (int i = 0; i < feathers.length; i++) {
      final t = i / (feathers.length - 1); // 0 (top/leading) .. 1 (bottom/trailing)
      final angle = -0.55 + t * 0.95;
      final len = span * feathers[i];
      final width = size.width * (0.10 - t * 0.02);
      canvas.save();
      canvas.rotate(dir * angle);
      final feather = ui.Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(dir * len * 0.55, -width, dir * len, 0)
        ..quadraticBezierTo(dir * len * 0.55, width * 0.55, 0, 0)
        ..close();
      final shade = (i / feathers.length);
      canvas.drawPath(
        feather,
        Paint()
          ..shader = LinearGradient(colors: [
            Color.lerp(_gold, _goldMid, shade)!.withAlpha(235),
            Color.lerp(_goldMid, _goldDeep, shade)!.withAlpha(170),
          ]).createShader(feather.getBounds()),
      );
      canvas.drawPath(feather, Paint()..color = _goldDeep.withAlpha(60)..style = PaintingStyle.stroke..strokeWidth = 0.6);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant AngelPainter old) => old.wingPhase != wingPhase || old.haloPhase != haloPhase;
}

/// A circular "light burst" reveal, expanding outward from [center] — used
/// as the transition when the angel unfolds into the chat screen.
class _CircleRevealClipper extends CustomClipper<ui.Path> {
  final double fraction;
  final Offset center;
  const _CircleRevealClipper({required this.fraction, required this.center});
  @override
  ui.Path getClip(Size size) {
    final maxRadius = math.sqrt(size.width * size.width + size.height * size.height);
    return ui.Path()..addOval(Rect.fromCircle(center: center, radius: maxRadius * fraction));
  }
  @override
  bool shouldReclip(covariant _CircleRevealClipper old) => old.fraction != fraction;
}

/// True while the user is scrolling the current tab: the angel steps aside
/// so it never sits on top of whatever the user is reaching for. Driven by
/// MainScreen's scroll listener.
final ValueNotifier<bool> angelSuppressedNotifier = ValueNotifier<bool>(false);

class FloatingAngelOverlay extends StatefulWidget {
  final bool isDark;
  const FloatingAngelOverlay({super.key, required this.isDark});
  @override
  State<FloatingAngelOverlay> createState() => _FloatingAngelOverlayState();
}

class _FloatingAngelOverlayState extends State<FloatingAngelOverlay> with SingleTickerProviderStateMixin {
  static const double _size = 64;
  /// Fraction of the angel kept on screen while docked at an edge.
  static const double _visible = 0.62;
  late final AnimationController _floatController;
  bool _onRight = true;
  double? _y; // top offset while docked
  Offset? _dragPosition; // free position while dragging
  Offset _dragStart = Offset.zero;
  Offset _positionAtDragStart = Offset.zero;
  bool _dragging = false;
  String? _blessing;
  Timer? _blessingTimer;

  static const List<Map<String, String>> _blessings = [
    {'am': 'እግዚአብሔር ይባርክዎ 🕊️', 'en': 'God bless you 🕊️'},
    {'am': 'ጸሎትዎ ይሰማ 🙏', 'en': 'May your prayer be heard 🙏'},
    {'am': 'ሰላመ እግዚአብሔር ይብዛላችሁ ✨', 'en': "May God's peace be with you ✨"},
    {'am': 'በእምነት ጸንተው ይኑሩ ☩', 'en': 'Stand firm in faith ☩'},
    {'am': 'ዛሬም መልካም ቀን ይሁንልዎ 🌅', 'en': 'May today be blessed 🌅'},
  ];

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    angelSuppressedNotifier.addListener(_onSuppressedChanged);
    _scheduleBlessing();
  }

  // Rarely, and only when the angel is at rest, a short blessing appears
  // for a few seconds and fades away on its own — never a prompt to act on.
  void _scheduleBlessing() {
    _blessingTimer?.cancel();
    _blessingTimer = Timer(Duration(minutes: 3 + math.Random().nextInt(6)), () {
      if (!mounted) return;
      if (_dragging) { _scheduleBlessing(); return; }
      final b = _blessings[math.Random().nextInt(_blessings.length)];
      setState(() => _blessing = '${b['am']}\n${b['en']}');
      Timer(const Duration(seconds: 4), () { if (mounted) setState(() => _blessing = null); });
      _scheduleBlessing();
    });
  }

  @override
  void dispose() {
    angelSuppressedNotifier.removeListener(_onSuppressedChanged);
    _floatController.dispose();
    _blessingTimer?.cancel();
    super.dispose();
  }

  void _openChat(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null
        ? box.localToGlobal(const Offset(_size / 2, _size / 2))
        : MediaQuery.of(context).size.center(Offset.zero);
    Navigator.push(context, PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 650),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, _, _) => AiAssistantScreen(isDark: widget.isDark),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return AnimatedBuilder(
          animation: curved,
          builder: (context, _) => ClipPath(clipper: _CircleRevealClipper(fraction: curved.value, center: origin), child: child),
          child: child,
        );
      },
    ));
  }

  void _onSuppressedChanged() { if (mounted) setState(() {}); }

  double _dockedX(Size screen, {required bool hidden}) {
    if (hidden) return _onRight ? screen.width + 8 : -_size - 8;
    return _onRight ? screen.width - _size * _visible : -_size * (1 - _visible);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final screenSize = mq.size;
    final minY = mq.padding.top + 8, maxY = screenSize.height - _size - 110; // stay above the tab bar
    _y = (_y ?? screenSize.height * 0.58).clamp(minY, maxY < minY ? minY : maxY);
    // Step aside while scrolling or typing, so it never covers what the
    // user is trying to reach.
    final hidden = !_dragging && (angelSuppressedNotifier.value || mq.viewInsets.bottom > 0);
    final left = _dragging ? _dragPosition!.dx : _dockedX(screenSize, hidden: hidden);
    final top = _dragging ? _dragPosition!.dy : _y!;
    return AnimatedPositioned(
      duration: _dragging ? Duration.zero : const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      left: left, top: top,
      child: IgnorePointer(
        ignoring: hidden,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: hidden ? 0 : 1,
          child: Semantics(
            button: true,
            label: 'Senay, spiritual assistant. Double tap to open. Drag to move to the other side.',
            child: GestureDetector(
              onPanStart: (d) => setState(() {
                _dragging = true;
                _dragStart = d.globalPosition;
                _positionAtDragStart = Offset(_dockedX(screenSize, hidden: false), _y!);
                _dragPosition = _positionAtDragStart;
              }),
              onPanUpdate: (d) => setState(() {
                final next = _positionAtDragStart + (d.globalPosition - _dragStart);
                _dragPosition = Offset(next.dx.clamp(0, screenSize.width - _size), next.dy.clamp(minY, maxY < minY ? minY : maxY));
              }),
              // Snap to the nearest edge, tucked partly off-screen.
              onPanEnd: (_) => setState(() {
                _onRight = _dragPosition!.dx + _size / 2 > screenSize.width / 2;
                _y = _dragPosition!.dy;
                _dragging = false;
              }),
              onTap: () => _openChat(context),
              child: AnimatedBuilder(
                animation: _floatController,
                builder: (context, child) {
                  final t = _floatController.value;
                  final floatY = math.sin(t * 2 * math.pi) * 5;
                  final haloPhase = (math.sin(t * 2 * math.pi * 1.3) + 1) / 2;
                  return Transform.translate(
                    offset: Offset(0, floatY),
                    child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
                      if (_blessing != null && !_dragging)
                        Positioned(top: -58, right: _onRight ? _size * (1 - _visible) : null, left: _onRight ? null : _size * (1 - _visible),
                            child: _blessingBubble(_blessing!)),
                      SizedBox(width: _size, height: _size, child: CustomPaint(painter: AngelPainter(wingPhase: t, haloPhase: haloPhase))),
                    ]),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _blessingBubble(String text) => Container(
    constraints: const BoxConstraints(maxWidth: 180),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: widget.isDark ? const Color(0xFF1E0A0A) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFC9A84C), width: 0.8),
      boxShadow: [BoxShadow(color: Colors.black.withAlpha(60), blurRadius: 10, offset: const Offset(0, 3))],
    ),
    child: Text(text, textAlign: TextAlign.center,
        style: TextStyle(fontSize: 11, height: 1.4, fontStyle: FontStyle.italic, color: widget.isDark ? const Color(0xFFE8D5A0) : const Color(0xFF2C1810))),
  );
}
