import 'dart:async';

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// FASTING TRACKER
// ═══════════════════════════════════════════════

class FastingTrackerScreen extends StatefulWidget {
  final bool isDark;
  const FastingTrackerScreen({super.key, required this.isDark});
  @override
  State<FastingTrackerScreen> createState() => _FastingTrackerScreenState();
}

class _FastingTrackerScreenState extends State<FastingTrackerScreen> {
  int _streak = 0;
  int _longest = 0;
  bool _checkedInToday = false;
  bool _loaded = false;
  final Set<int> _expandedReasons = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _dateKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  DateTime? _mostRecentFastDayBefore(DateTime date) {
    var d = dateOnly(date).subtract(const Duration(days: 1));
    for (int i = 0; i < 400; i++) {
      if (isFastingDay(d)) return d;
      d = d.subtract(const Duration(days: 1));
    }
    return null;
  }

  Future<void> _load() async {
    final prefs = await AccountPreferences.load();
    final streak = prefs.getInt('fast_streak_count') ?? 0;
    final longest = prefs.getInt('fast_streak_longest') ?? 0;
    final lastKey = prefs.getString('fast_streak_last_checkin');
    final now = DateTime.now();
    final todayKey = _dateKey(now);

    int currentStreak = streak;
    final checkedToday = lastKey == todayKey;

    if (!checkedToday && lastKey != null) {
      // The streak survives if their last check-in was on the most recent
      // fasting day before today — i.e. they haven't missed one since.
      final prevFastDay = _mostRecentFastDayBefore(now);
      final expectedKey = prevFastDay != null ? _dateKey(prevFastDay) : null;
      if (lastKey != expectedKey) {
        currentStreak = 0;
        await prefs.setInt('fast_streak_count', 0);
      }
    }

    if (!mounted) return;
    setState(() {
      _streak = currentStreak;
      _longest = longest;
      _checkedInToday = checkedToday;
      _loaded = true;
    });
  }

  Future<void> _checkIn() async {
    if (_checkedInToday || !isFastingDay(DateTime.now())) return;
    final prefs = await AccountPreferences.load();
    final newStreak = _streak + 1;
    final newLongest = newStreak > _longest ? newStreak : _longest;
    await prefs.setInt('fast_streak_count', newStreak);
    await prefs.setInt('fast_streak_longest', newLongest);
    await prefs.setString('fast_streak_last_checkin', _dateKey(DateTime.now()));
    setState(() { _streak = newStreak; _longest = newLongest; _checkedInToday = true; });
    if (!mounted) return;
    String msg = '🕊 Day $newStreak of fasting faithfulness!';
    if (newStreak == 7) msg = '🎉 A full week of fasting!';
    if (newStreak == 40) msg = '⛪ 40 days — the length of Great Lent!';
    if (newStreak == 100) msg = '👑 100 fasting days. Truly faithful!';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: TextStyle(color: AppColors(widget.isDark).text)),
      backgroundColor: AppColors(widget.isDark).card,
      duration: const Duration(seconds: 3),
    ));
    if (newStreak == 7 || newStreak == 40 || newStreak == 100) {
      celebrateMilestone(context, message: msg, color: AppColors(widget.isDark).gold, isDark: widget.isDark);
    }
  }

  String _fmt(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[d.month - 1]} ${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    final now = DateTime.now();
    final period = currentFastingPeriod(now);
    final fasting = isFastingDay(now);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(child: Column(children: [
        Container(
          color: c.hero, padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Row(children: [
            GestureDetector(onTap: () => Navigator.pop(context), child: Icon(Icons.arrow_back_ios, color: c.gold, size: 20)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('FASTING TRACKER', style: TextStyle(fontSize: 15, color: c.text, letterSpacing: 2, fontWeight: FontWeight.w800)),
              Text('የጾም ክትትል', style: TextStyle(fontSize: 11, color: c.muted, fontStyle: FontStyle.italic)),
            ])),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => ShareCardScreen(isDark: widget.isDark, initialTab: 0))),
              child: Icon(Icons.ios_share_rounded, color: c.gold, size: 20),
            ),
          ]),
        ),
        Divider(color: c.border, height: 0.5),
        Expanded(child: !_loaded ? Center(child: CircularProgressIndicator(color: c.gold)) : SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: fasting ? c.goldBg : c.card, borderRadius: BorderRadius.circular(18),
                border: Border.all(color: fasting ? c.gold : c.border, width: fasting ? 1.5 : 0.5),
              ),
              child: Column(children: [
                Text(fasting ? '✦ Today is a Fasting Day' : 'Not a fasting day today',
                  style: TextStyle(fontSize: 15, color: c.text, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(fasting ? 'ዛሬ የጾም ቀን ነው' : 'ዛሬ የጾም ቀን አይደለም', style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic)),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: fasting ? _checkIn : null,
                  child: Container(
                    width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: !fasting ? c.border : (_checkedInToday ? c.green.withAlpha(40) : c.gold),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(child: _checkedInToday
                      ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.check_circle, color: c.green, size: 18), const SizedBox(width: 6),
                          Text('Fasted Today', style: TextStyle(fontSize: 14, color: c.green, fontWeight: FontWeight.w800)),
                        ])
                      : Text(fasting ? "I'm Fasting Today" : 'No fast today',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
                            color: fasting ? (widget.isDark ? const Color(0xFF1B120B) : Colors.white) : c.muted)),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            if (period != null) ...[
              Container(
                width: double.infinity, padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border, width: 0.5)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text('${period.nameEnglish} (${period.nameAmharic})', style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w700))),
                    Text('Day ${period.dayNumber(now)}/${period.totalDays}', style: TextStyle(fontSize: 12, color: c.gold, fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 10),
                  ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
                    value: (period.dayNumber(now) / period.totalDays).clamp(0.0, 1.0),
                    backgroundColor: c.border, valueColor: AlwaysStoppedAnimation<Color>(c.gold), minHeight: 6,
                  )),
                ]),
              ),
              const SizedBox(height: 16),
            ],
            Row(children: [
              Expanded(child: _statTile('🔥', '$_streak', 'Current Streak', c)),
              const SizedBox(width: 12),
              Expanded(child: _statTile('🏆', '$_longest', 'Longest Streak', c)),
            ]),
            const SizedBox(height: 20),
            Text("THIS YEAR'S FASTS", style: TextStyle(fontSize: 11, color: c.label, letterSpacing: 2, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            ...fastingPeriodsForYear(now.year).map((p) => _periodRow(p, now, c)),
            const SizedBox(height: 24),
            Text('WHY WE FAST', style: TextStyle(fontSize: 11, color: c.label, letterSpacing: 2, fontWeight: FontWeight.w700)),
            Text('የጾም ምክንያት', style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic)),
            const SizedBox(height: 10),
            ...fastExplanations.asMap().entries.map((e) => _reasonCard(e.key, e.value, c)),
            const SizedBox(height: 24),
          ]),
        )),
      ])),
    );
  }

  Widget _reasonCard(int index, FastExplanation f, AppColors c) {
    final expanded = _expandedReasons.contains(index);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: expanded ? c.gold : c.border, width: expanded ? 1 : 0.5)),
      child: Column(children: [
        GestureDetector(
          onTap: () => setState(() => expanded ? _expandedReasons.remove(index) : _expandedReasons.add(index)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Expanded(child: Text('${f.nameEn} (${f.nameAm})', style: TextStyle(fontSize: 13.5, color: c.text, fontWeight: FontWeight.w600))),
              AnimatedRotation(turns: expanded ? 0.5 : 0, duration: const Duration(milliseconds: 200),
                  child: Icon(Icons.keyboard_arrow_down, color: c.gold, size: 20)),
            ]),
          ),
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 220),
          crossFadeState: expanded ? CrossFadeState.showFirst : CrossFadeState.showSecond,
          firstChild: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(height: 0.5, color: c.border, margin: const EdgeInsets.only(bottom: 12)),
              _reasonRow('Why', 'ምክንያት', f.reasonEn, f.reasonAm, c),
              const SizedBox(height: 10),
              _reasonRow('Duration', 'ጊዜ', f.durationEn, f.durationAm, c),
              const SizedBox(height: 10),
              _reasonRow('Practice', 'አጠባበቅ', f.practiceEn, f.practiceAm, c),
            ]),
          ),
          secondChild: const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }

  Widget _reasonRow(String labelEn, String labelAm, String textEn, String textAm, AppColors c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$labelEn / $labelAm', style: TextStyle(fontSize: 10.5, color: c.gold, letterSpacing: 1, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text(textEn, style: TextStyle(fontSize: 12.5, color: c.text, height: 1.6)),
      const SizedBox(height: 3),
      Text(textAm, style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.6)),
    ],
  );

  Widget _statTile(String emoji, String value, String label, AppColors c) => Container(
    padding: const EdgeInsets.symmetric(vertical: 18),
    decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border, width: 0.5)),
    child: Column(children: [
      Text(emoji, style: const TextStyle(fontSize: 22)),
      const SizedBox(height: 6),
      Text(value, style: TextStyle(fontSize: 20, color: c.text, fontWeight: FontWeight.w800)),
      const SizedBox(height: 2),
      Text(label, style: TextStyle(fontSize: 11, color: c.muted)),
    ]),
  );

  Widget _periodRow(FastingPeriod p, DateTime now, AppColors c) {
    final active = p.contains(now);
    final past = now.isAfter(p.end);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: active ? c.goldBg : c.card, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: active ? c.gold : c.border, width: active ? 1 : 0.5),
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${p.nameEnglish} (${p.nameAmharic})', style: TextStyle(fontSize: 13, color: c.text, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text('${_fmt(p.start)} – ${_fmt(p.end)} · ${p.totalDays} days', style: TextStyle(fontSize: 11, color: c.muted)),
        ])),
        if (active)
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(8)),
            child: Text('NOW', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: widget.isDark ? const Color(0xFF1B120B) : Colors.white)))
        else if (past)
          Icon(Icons.check_circle_outline, color: c.muted, size: 16)
        else
          Icon(Icons.schedule, color: c.muted, size: 16),
      ]),
    );
  }
}
