import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'manuscript.dart';
import '../core/notifications.dart';

/// Shared building blocks for the manuscript visual language, so screens
/// stop hand-rolling the same headers, buttons and cards with slightly
/// different paddings, radii and colours.

/// Standard top-of-screen header: optional back button, a burgundy diamond
/// knot, title + Amharic subtitle, optional trailing actions, and the
/// interlace band underneath.
class AppScreenHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool isDark;
  final bool showBack;
  final List<Widget> actions;
  final bool showBand;
  const AppScreenHeader({
    super.key,
    required this.title,
    required this.isDark,
    this.subtitle,
    this.showBack = false,
    this.actions = const [],
    this.showBand = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors(isDark);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        color: c.hero,
        padding: EdgeInsets.fromLTRB(showBack ? 4 : 18, 10, 10, 12),
        child: Row(children: [
          if (showBack)
            IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.maybePop(context),
              icon: Icon(Icons.arrow_back_rounded, color: c.goldText),
            )
          else ...[
            const DiamondKnot(size: 9),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Semantics(
              header: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 18, color: c.text, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
                if (subtitle != null)
                  Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: c.muted)),
              ]),
            ),
          ),
          ...actions,
        ]),
      ),
      if (showBand) ManuscriptBand(isDark: isDark, height: 10),
    ]);
  }
}

/// The small rotated diamond used as a bullet/knot throughout the theme.
class DiamondKnot extends StatelessWidget {
  final double size;
  final Color? color;
  const DiamondKnot({super.key, this.size = 7, this.color});
  @override
  Widget build(BuildContext context) {
    final c = AppColors(Theme.of(context).brightness == Brightness.dark);
    return Transform.rotate(
      angle: math.pi / 4,
      child: Container(width: size, height: size,
          decoration: BoxDecoration(color: color ?? c.terracotta, border: Border.all(color: c.gold, width: 0.8))),
    );
  }
}

/// Primary call-to-action: burgundy with parchment text in light mode, gold
/// with ink text in dark mode — both well above WCAG AA contrast.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isDark;
  final bool loading;
  final IconData? icon;
  final bool expand;
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.isDark,
    this.loading = false,
    this.icon,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors(isDark);
    final child = loading
        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: c.onPrimary))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 18, color: c.onPrimary), const SizedBox(width: 8)],
            Flexible(child: Text(label, textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 0.4, color: c.onPrimary))),
          ]);
    final button = FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        disabledBackgroundColor: c.primary.withAlpha(150),
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: c.gold.withAlpha(isDark ? 0 : 140))),
        elevation: 0,
      ),
      child: child,
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// A parchment card with the shared radius, hairline border and soft shadow.
/// `highlight` switches to the gilded variant used for "active" states;
/// `framed` adds the gold manuscript corner flourishes.
class SectionCard extends StatelessWidget {
  final bool isDark;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highlight;
  final bool framed;
  final VoidCallback? onTap;
  final String? semanticLabel;
  const SectionCard({
    super.key,
    required this.isDark,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.highlight = false,
    this.framed = false,
    this.onTap,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors(isDark);
    final radius = BorderRadius.circular(18);
    Widget card = Material(
      color: highlight ? c.goldBg : c.card,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: highlight ? c.gold : c.border, width: highlight ? 1.2 : 0.7),
          ),
          child: child,
        ),
      ),
    );
    card = DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, boxShadow: [
        BoxShadow(color: Colors.black.withAlpha(isDark ? 50 : 14), blurRadius: 14, offset: const Offset(0, 4)),
      ]),
      child: card,
    );
    if (framed) card = ManuscriptFrame(isDark: isDark, child: card);
    if (semanticLabel != null || onTap != null) {
      card = Semantics(button: onTap != null, label: semanticLabel, child: card);
    }
    return card;
  }
}

/// A round gold-ringed icon badge.
class IconBadge extends StatelessWidget {
  final IconData icon;
  final bool isDark;
  final double size;
  final Color? color;
  const IconBadge({super.key, required this.icon, required this.isDark, this.size = 44, this.color});
  @override
  Widget build(BuildContext context) {
    final c = AppColors(isDark);
    final tint = color ?? c.goldText;
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tint.withAlpha(isDark ? 40 : 26),
        border: Border.all(color: c.gold.withAlpha(150), width: 0.8),
      ),
      child: Icon(icon, color: tint, size: size * 0.48),
    );
  }
}

/// Circular progress ring with a centred label — used for penance progress.
class ProgressRing extends StatelessWidget {
  final double value; // 0..1
  final double size;
  final double stroke;
  final Color color;
  final Color track;
  final Widget? center;
  const ProgressRing({
    super.key,
    required this.value,
    required this.color,
    required this.track,
    this.size = 64,
    this.stroke = 6,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => SizedBox(
        width: size, height: size,
        child: CustomPaint(
          painter: _RingPainter(v, color, track, stroke),
          child: Center(child: center),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color, track;
  final double stroke;
  _RingPainter(this.value, this.color, this.track, this.stroke);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset(stroke / 2, stroke / 2) & Size(size.width - stroke, size.height - stroke);
    final base = Paint()..color = track..style = PaintingStyle.stroke..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    final arc = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = stroke..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, arc);
  }
  @override
  bool shouldRepaint(covariant _RingPainter old) => old.value != value || old.color != color || old.track != track;
}

/// Friendly empty state: icon in a gilded ring, a title and a hint.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool isDark;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, required this.isDark, this.subtitle, this.action});
  @override
  Widget build(BuildContext context) {
    final c = AppColors(isDark);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IconBadge(icon: icon, isDark: isDark, size: 76),
          const SizedBox(height: 18),
          Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: c.text, fontWeight: FontWeight.w700)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: c.muted, height: 1.5)),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ]),
      ),
    );
  }
}

/// Themed confirmation dialog. Resolves to true only when confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required bool isDark,
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final c = AppColors(isDark);
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancelLabel, style: TextStyle(color: c.muted))),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
            backgroundColor: destructive ? c.red : c.primary,
            foregroundColor: c.onPrimary,
            minimumSize: const Size(64, 44),
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Requests notification permission in context (iOS prompts here the first
/// time) and, if reminders are blocked, tells the user how to allow them.
/// Callers retain the chosen time so it can be restored after permission is granted.
Future<bool> ensureRemindersAllowed(BuildContext context) async {
  final granted = await ensureNotificationPermission();
  if (granted || !context.mounted) return granted;
  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
    duration: Duration(seconds: 6),
    content: Text('Notifications are turned off for Yenefs Abat. To get reminders, allow notifications in your phone\'s Settings.\n'
        'ማስታወሻ ለማግኘት በስልክዎ መቼቶች ውስጥ ማሳወቂያዎችን ይፍቀዱ።'),
  ));
  return false;
}
