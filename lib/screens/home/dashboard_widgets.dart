import 'dart:async';

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

/// Dashboard building blocks for the Home screen: today's date + fast/feast
/// status, the next prayer, penance progress, and quick access tiles.

// ── Today ────────────────────────────────────────────────────────────────

class TodayCard extends StatelessWidget {
  final bool isDark;
  final DateTime now;
  const TodayCard({super.key, required this.isDark, required this.now});

  @override
  Widget build(BuildContext context) {
    final c = AppColors(isDark);
    final eth = EthiopianCalendar.fromGregorian(now);
    final period = currentFastingPeriod(now);
    final fasting = isFastingDay(now);
    final feast = nextMajorFeast(from: now);
    final commemoration = getEotcDay(eth.month, eth.day);
    final weekday = now.weekday - 1;

    final fastTitle = period != null
        ? '${period.nameAmharic} · ${period.nameEnglish}'
        : fasting ? 'የረቡዕ/ዓርብ ጾም · Weekly fast day' : 'ጾም የለም · No fast today';
    final fastDetail = period != null ? 'Day ${period.dayNumber(now)} of ${period.totalDays}' : null;
    final feastLine = feast.daysRemaining == 0
        ? 'Today: ${feast.nameAm} · ${feast.nameEn}'
        : '${feast.nameAm} in ${feast.daysRemaining} day${feast.daysRemaining == 1 ? '' : 's'} · ${feast.nameEn}';

    return Semantics(
      container: true,
      label: 'Today. Ethiopian date ${eth.monthName} ${eth.day}, ${eth.year}. '
          'Gregorian ${englishWeekdays[weekday]}, ${englishMonthsShort[now.month - 1]} ${now.day}. $fastTitle. $feastLine.',
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF3A1419), Color(0xFF24100F)]
                    : const [Color(0xFF7B1E2C), Color(0xFF5A1420)],
              ),
              border: Border.all(color: c.gold.withAlpha(170), width: 1),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Stack(children: [
              // Faint oversized Ge'ez day numeral as a watermark.
              Positioned(
                right: -6, top: -18,
                child: Text(toGeezNumeral(eth.day),
                    style: TextStyle(fontSize: 120, height: 1, color: const Color(0xFFE9C77B).withAlpha(30), fontWeight: FontWeight.w900)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('ዛሬ', style: TextStyle(fontSize: 12, color: Color(0xFFE9C77B), fontWeight: FontWeight.w800, letterSpacing: 1)),
                    const SizedBox(width: 8),
                    Expanded(child: Container(height: 0.8, color: const Color(0xFFE9C77B).withAlpha(90))),
                    const SizedBox(width: 8),
                    Text(eth.zemene, style: const TextStyle(fontSize: 11, color: Color(0xFFE9C77B), fontStyle: FontStyle.italic)),
                  ]),
                  const SizedBox(height: 10),
                  Text('${amharicWeekdays[weekday]}፣ ${eth.monthNameAmharic} ${toGeezNumeral(eth.day)} ቀን ${toGeezNumeral(eth.year)} ዓ.ም.',
                      style: const TextStyle(fontSize: 21, height: 1.3, color: Color(0xFFFFF4DC), fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text('${eth.monthName} ${eth.day}, ${eth.year}  ·  ${englishWeekdays[weekday]}, ${englishMonthsShort[now.month - 1]} ${now.day}, ${now.year}',
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFFEBD9B4))),
                  const SizedBox(height: 14),
                  _statusRow(
                    icon: _fastIcon(fasting),
                    title: fastTitle,
                    detail: fastDetail,
                  ),
                  if (commemoration != null) ...[
                    const SizedBox(height: 8),
                    _statusRow(icon: Icons.auto_awesome_outlined, title: commemoration.name, detail: commemoration.isAnnual ? 'ዓመታዊ በዓል · Annual feast' : 'የወር መታሰቢያ · Monthly commemoration'),
                  ],
                  const SizedBox(height: 8),
                  _statusRow(icon: Icons.celebration_outlined, title: feastLine),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // Switch-based so the release icon tree-shaker can trace literal icons.
  static IconData _fastIcon(bool fasting) {
    switch (fasting) {
      case true: return Icons.spa_outlined;
      default: return Icons.restaurant_outlined;
    }
  }

  Widget _statusRow({required IconData icon, required String title, String? detail}) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 28, height: 28,
        decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFE9C77B).withAlpha(36), border: Border.all(color: const Color(0xFFE9C77B).withAlpha(120), width: 0.7)),
        child: Icon(icon, size: 15, color: const Color(0xFFF1D28E)),
      ),
      const SizedBox(width: 10),
      Expanded(child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 13, height: 1.35, color: Color(0xFFFFF4DC), fontWeight: FontWeight.w600)),
          if (detail != null) Text(detail, style: const TextStyle(fontSize: 11.5, color: Color(0xFFD9C29A))),
        ]),
      )),
    ]);
  }
}

// ── Prayer times ─────────────────────────────────────────────────────────

class PrayerSlot {
  final String label, amharic, time; // time is 'HH:mm' or ''
  final VoidCallback onTap;
  const PrayerSlot({required this.label, required this.amharic, required this.time, required this.onTap});
}

class PrayerTimesCard extends StatefulWidget {
  final bool isDark;
  final List<PrayerSlot> slots; // morning, noon, evening, night
  const PrayerTimesCard({super.key, required this.isDark, required this.slots});
  @override
  State<PrayerTimesCard> createState() => _PrayerTimesCardState();
}

class _PrayerTimesCardState extends State<PrayerTimesCard> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Keep the "in 2 h 10 min" countdown fresh without rebuilding every second.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) { if (mounted) setState(() {}); });
  }

  @override
  void dispose() { _tick?.cancel(); super.dispose(); }

  static IconData _slotIcon(int i) {
    switch (i) {
      case 0: return Icons.wb_twilight_rounded;
      case 1: return Icons.wb_sunny_outlined;
      case 2: return Icons.brightness_4_outlined;
      default: return Icons.nights_stay_outlined;
    }
  }

  /// Index + DateTime of the next upcoming set prayer, or null when none set.
  (int, DateTime)? _next(DateTime now) {
    (int, DateTime)? best;
    for (var i = 0; i < widget.slots.length; i++) {
      final t = widget.slots[i].time;
      final parts = t.split(':');
      if (parts.length != 2) continue;
      final h = int.tryParse(parts[0]), m = int.tryParse(parts[1]);
      if (h == null || m == null) continue;
      var at = DateTime(now.year, now.month, now.day, h, m);
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      if (best == null || at.isBefore(best.$2)) best = (i, at);
    }
    return best;
  }

  String _countdown(Duration d) {
    final h = d.inHours, m = d.inMinutes % 60;
    if (h == 0) return 'in $m min';
    return m == 0 ? 'in $h h' : 'in $h h $m min';
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    final now = DateTime.now();
    final next = _next(now);
    return SectionCard(
      isDark: widget.isDark,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconBadge(icon: Icons.notifications_active_outlined, isDark: widget.isDark, size: 40),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(next == null ? 'Set your prayer times' : 'Next: ${widget.slots[next.$1].label}',
                style: TextStyle(fontSize: 15, color: c.text, fontWeight: FontWeight.w700)),
            Text(next == null ? 'የጸሎት ሰዓትዎን ይወስኑ — a gentle bell will call you'
                : '${widget.slots[next.$1].amharic} · ${widget.slots[next.$1].time} · ${_countdown(next.$2.difference(now))}',
                style: TextStyle(fontSize: 12.5, color: c.muted)),
          ])),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          for (var i = 0; i < widget.slots.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: _slotTile(c, i, isNext: next?.$1 == i)),
          ],
        ]),
      ]),
    );
  }

  Widget _slotTile(AppColors c, int i, {required bool isNext}) {
    final s = widget.slots[i];
    final set = s.time.isNotEmpty;
    return Semantics(
      button: true,
      label: '${s.label}, ${set ? 'set for ${s.time}' : 'not set'}. Tap to ${set ? 'change' : 'set'}.',
      child: Material(
        color: isNext ? c.goldBg : (set ? c.card : c.strip.withAlpha(140)),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: s.onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: isNext ? c.gold : c.border, width: isNext ? 1.2 : 0.7),
            ),
            child: ExcludeSemantics(child: Column(children: [
              Icon(_slotIcon(i), size: 20, color: set ? c.goldText : c.muted),
              const SizedBox(height: 4),
              Text(s.amharic.split(' ').first, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: c.muted)),
              const SizedBox(height: 2),
              Text(set ? s.time : 'Set', style: TextStyle(fontSize: 13, color: set ? c.text : c.goldText, fontWeight: FontWeight.w700)),
            ])),
          ),
        ),
      ),
    );
  }
}

// ── Penance progress ─────────────────────────────────────────────────────

class PenanceProgressCard extends StatelessWidget {
  final bool isDark;
  final List<PenanceItem> items;
  final VoidCallback onOpen;
  const PenanceProgressCard({super.key, required this.isDark, required this.items, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final c = AppColors(isDark);
    final active = items.where((i) => !i.finished).toList();
    final total = items.fold<int>(0, (s, i) => s + i.totalCount);
    final done = items.fold<int>(0, (s, i) => s + i.completedCount.clamp(0, i.totalCount));
    final overall = total == 0 ? 0.0 : done / total;

    if (items.isEmpty) {
      return SectionCard(
        isDark: isDark,
        onTap: onOpen,
        semanticLabel: 'Penance. No penance assigned yet. Opens the penance tracker.',
        child: Row(children: [
          IconBadge(icon: Icons.auto_stories_outlined, isDark: isDark),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('No penance assigned', style: TextStyle(fontSize: 14.5, color: c.text, fontWeight: FontWeight.w700)),
            Text('ቀኖና ሲሰጥዎ እዚህ ይከታተሉ — add it after visiting your priest', style: TextStyle(fontSize: 12, color: c.muted, height: 1.4)),
          ])),
          Icon(Icons.chevron_right_rounded, color: c.muted),
        ]),
      );
    }

    return SectionCard(
      isDark: isDark,
      onTap: onOpen,
      semanticLabel: 'Penance progress, ${(overall * 100).round()} percent overall, ${active.length} active. Opens the penance tracker.',
      child: Row(children: [
        ProgressRing(
          value: overall, size: 68, stroke: 7,
          color: overall >= 1 ? c.teal : c.gold, track: c.border.withAlpha(140),
          center: Text('${(overall * 100).round()}%', style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(active.isEmpty ? 'All penance complete ✝' : '${active.length} active · $done of $total done',
              style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final item in (active.isEmpty ? items : active).take(2)) ...[
            Row(children: [
              Expanded(child: Text(item.amharic, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.muted))),
              Text('${item.completedCount}/${item.totalCount}', style: TextStyle(fontSize: 12, color: c.goldText, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: item.totalCount == 0 ? 0 : item.completedCount / item.totalCount,
                minHeight: 5, backgroundColor: c.border.withAlpha(140),
                valueColor: AlwaysStoppedAnimation(item.finished ? c.teal : c.gold),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ])),
      ]),
    );
  }
}

// ── Quick access ─────────────────────────────────────────────────────────

class QuickAction {
  final String label, amharic;
  final VoidCallback onTap;
  const QuickAction({required this.label, required this.amharic, required this.onTap});
}

/// A grid of shortcut tiles. Icons are chosen by index through [iconFor]
/// (a switch over literal Icons.* constants) so release icon tree-shaking
/// can trace them — see lib/core/icon_pickers.dart.
class QuickActionsGrid extends StatelessWidget {
  final bool isDark;
  final List<QuickAction> actions;
  final IconData Function(int index) iconFor;
  const QuickActionsGrid({super.key, required this.isDark, required this.actions, required this.iconFor});

  @override
  Widget build(BuildContext context) {
    final c = AppColors(isDark);
    return LayoutBuilder(builder: (context, box) {
      final columns = box.maxWidth >= 560 ? 6 : 4;
      final textScale = MediaQuery.textScalerOf(context).scale(1);
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: actions.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns, mainAxisSpacing: 10, crossAxisSpacing: 10,
          // Taller tiles when the user has enlarged text in Settings.
          childAspectRatio: textScale > 1.15 ? 0.62 : 0.74,
        ),
        itemBuilder: (context, i) {
          final a = actions[i];
          return Semantics(
            button: true,
            label: '${a.label}, ${a.amharic}',
            child: Material(
              color: c.card,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: a.onTap,
                child: Container(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border, width: 0.7)),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: ExcludeSemantics(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    IconBadge(icon: iconFor(i), isDark: isDark, size: 40),
                    const SizedBox(height: 6),
                    Text(a.amharic, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.5, color: c.text, fontWeight: FontWeight.w700)),
                    Text(a.label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 10, color: c.muted)),
                  ])),
                ),
              ),
            ),
          );
        },
      );
    });
  }
}
