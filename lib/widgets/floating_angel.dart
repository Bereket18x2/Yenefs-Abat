import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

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
