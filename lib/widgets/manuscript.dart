import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// MANUSCRIPT ORNAMENTS — the illuminated details that carry the theme:
// an interlace band, gold corner flourishes, a knotted rule, and a
// parchment wash. All drawn with CustomPainter; no image assets.
// ═══════════════════════════════════════════════

/// A thin band of manuscript interlace: alternating terracotta and teal
/// diamonds (each carrying a small light cross) strung between two gold
/// rules with gold dots at the joins — the border motif that runs along
/// the edges of illuminated Ge'ez manuscripts.
class ManuscriptBand extends StatelessWidget {
  final bool isDark;
  final double height;
  const ManuscriptBand({super.key, required this.isDark, this.height = 14});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: height, width: double.infinity,
    child: CustomPaint(painter: _ManuscriptBandPainter(AppColors(isDark))),
  );
}

class _ManuscriptBandPainter extends CustomPainter {
  final AppColors c;
  const _ManuscriptBandPainter(this.c);
  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final rule = Paint()..color = c.gold..strokeWidth = 1;
    canvas.drawLine(Offset(0, 0.8), Offset(size.width, 0.8), rule);
    canvas.drawLine(Offset(0, size.height - 0.8), Offset(size.width, size.height - 0.8), rule);
    final r = size.height * 0.36; // half-diagonal of each diamond
    final step = size.height * 1.5; // pitch between diamonds
    final pigments = [c.terracotta, c.teal];
    final fill = Paint();
    final outline = Paint()..color = c.gold..style = PaintingStyle.stroke..strokeWidth = 0.8;
    final cross = Paint()..color = c.card..strokeWidth = 1;
    final dot = Paint()..color = c.gold;
    int i = 0;
    for (double x = step / 2; x < size.width + r; x += step, i++) {
      final diamond = ui.Path()
        ..moveTo(x, midY - r)..lineTo(x + r, midY)..lineTo(x, midY + r)..lineTo(x - r, midY)..close();
      fill.color = pigments[i % 2];
      canvas.drawPath(diamond, fill);
      canvas.drawPath(diamond, outline);
      canvas.drawLine(Offset(x - r * 0.45, midY), Offset(x + r * 0.45, midY), cross);
      canvas.drawLine(Offset(x, midY - r * 0.45), Offset(x, midY + r * 0.45), cross);
      canvas.drawCircle(Offset(x + step / 2, midY), 1.2, dot);
    }
  }
  @override
  bool shouldRepaint(covariant _ManuscriptBandPainter old) => old.c.dark != c.dark;
}

/// Gold corner flourishes painted over a card's four corners — the
/// double-ruled L-shapes with a terracotta diamond knot that frame panels
/// in manuscript illumination. Wrap a rounded card in it; the card must
/// not carry its own outer margin (put that in a Padding outside instead)
/// so the corners land on the card's edge rather than the margin's.
class ManuscriptFrame extends StatelessWidget {
  final bool isDark;
  final Widget child;
  const ManuscriptFrame({super.key, required this.isDark, required this.child});
  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _ManuscriptCornerPainter(AppColors(isDark)),
    child: child,
  );
}

class _ManuscriptCornerPainter extends CustomPainter {
  final AppColors c;
  const _ManuscriptCornerPainter(this.c);
  @override
  void paint(Canvas canvas, Size size) {
    const inset = 7.0, len = 18.0, knotR = 3.0;
    final line = Paint()..color = c.gold..strokeWidth = 1.1..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final knot = Paint()..color = c.terracotta;
    final knotEdge = Paint()..color = c.gold..style = PaintingStyle.stroke..strokeWidth = 0.8;
    for (final corner in const [Alignment.topLeft, Alignment.topRight, Alignment.bottomLeft, Alignment.bottomRight]) {
      final sx = corner.x < 0 ? 1.0 : -1.0; // direction pointing into the card
      final sy = corner.y < 0 ? 1.0 : -1.0;
      final ox = corner.x < 0 ? inset : size.width - inset;
      final oy = corner.y < 0 ? inset : size.height - inset;
      // Outer L, then a shorter inner L nested inside it.
      canvas.drawLine(Offset(ox, oy + sy * 5), Offset(ox, oy + sy * len), line);
      canvas.drawLine(Offset(ox + sx * 5, oy), Offset(ox + sx * len, oy), line);
      final ix = ox + sx * 4, iy = oy + sy * 4;
      canvas.drawLine(Offset(ix, iy + sy * 3), Offset(ix, iy + sy * (len - 7)), line);
      canvas.drawLine(Offset(ix + sx * 3, iy), Offset(ix + sx * (len - 7), iy), line);
      // Diamond knot sitting in the corner itself.
      final kx = ox + sx * 1.2, ky = oy + sy * 1.2;
      final d = ui.Path()
        ..moveTo(kx, ky - knotR)..lineTo(kx + knotR, ky)..lineTo(kx, ky + knotR)..lineTo(kx - knotR, ky)..close();
      canvas.drawPath(d, knot);
      canvas.drawPath(d, knotEdge);
    }
  }
  @override
  bool shouldRepaint(covariant _ManuscriptCornerPainter old) => old.c.dark != c.dark;
}

/// A short gold rule with a terracotta diamond knot at its centre — the
/// divider ornament used under headings.
class ManuscriptRule extends StatelessWidget {
  final bool isDark;
  final double width;
  const ManuscriptRule({super.key, required this.isDark, this.width = 120});
  @override
  Widget build(BuildContext context) {
    final c = AppColors(isDark);
    final line = Expanded(child: Container(height: 1.2, color: c.gold));
    return SizedBox(width: width, child: Row(children: [
      line,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Transform.rotate(angle: math.pi / 4,
          child: Container(width: 7, height: 7, decoration: BoxDecoration(color: c.terracotta, border: Border.all(color: c.gold, width: 0.8)))),
      ),
      line,
    ]));
  }
}

/// The small diamond knot used to open a section heading (in place of a
/// plain coloured bar), followed by the heading text and a faint gold
/// rule that runs out to the right edge.
class ManuscriptHeading extends StatelessWidget {
  final String text;
  final AppColors c;
  const ManuscriptHeading(this.text, this.c, {super.key});
  @override
  // The text is capped (ellipsis) so long bilingual headings never overflow
  // on narrow screens / large text, while the gold rule still fills the rest.
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: LayoutBuilder(builder: (context, box) => Row(children: [
      Transform.rotate(angle: math.pi / 4,
        child: Container(width: 7, height: 7, decoration: BoxDecoration(color: c.terracotta, border: Border.all(color: c.gold, width: 0.8)))),
      const SizedBox(width: 10),
      ConstrainedBox(
        constraints: BoxConstraints(maxWidth: math.max(0, box.maxWidth - 51)),
        child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: c.label, letterSpacing: 3, fontWeight: FontWeight.w700)),
      ),
      const SizedBox(width: 10),
      Expanded(child: Container(height: 1, color: c.gold.withAlpha(110))),
    ])),
  );
}

/// Parchment background: a warm radial wash with a scatter of faint fibre
/// specks, so a screen reads as aged vellum rather than a flat colour.
class ParchmentBackground extends StatelessWidget {
  final bool isDark;
  final Widget child;
  const ParchmentBackground({super.key, required this.isDark, required this.child});
  @override
  Widget build(BuildContext context) {
    final c = AppColors(isDark);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: RadialGradient(
        center: const Alignment(-0.4, -0.7), radius: 1.5,
        colors: [c.card, c.bg, isDark ? const Color(0xFF140D08) : const Color(0xFFE6D5AE)],
      )),
      child: CustomPaint(painter: _ParchmentSpecksPainter(c), child: child),
    );
  }
}

class _ParchmentSpecksPainter extends CustomPainter {
  final AppColors c;
  const _ParchmentSpecksPainter(this.c);
  @override
  void paint(Canvas canvas, Size size) {
    final rand = math.Random(7); // fixed seed: the same fibres every frame
    final speck = Paint()..color = (c.dark ? Colors.white : c.text).withAlpha(c.dark ? 10 : 14);
    for (int i = 0; i < 700; i++) {
      canvas.drawCircle(Offset(rand.nextDouble() * size.width, rand.nextDouble() * size.height), rand.nextDouble() * 1.1 + 0.3, speck);
    }
  }
  @override
  bool shouldRepaint(covariant _ParchmentSpecksPainter old) => old.c.dark != c.dark;
}
