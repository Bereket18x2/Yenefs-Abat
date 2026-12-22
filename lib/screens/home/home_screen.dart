import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// HOME SCREEN
// ═══════════════════════════════════════════════

class HomeScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback onToggleTheme;
  final UserProfile profile;
  final Function(int)? onNavigate;
  const HomeScreen({super.key, required this.isDark, required this.onToggleTheme, required this.profile, this.onNavigate});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _ac;
  late Animation<double> _fa;
  late EthiopianDate _today;
  String _morningTime = '', _noonTime = '', _eveningTime = '', _nightTime = '';
  int _daysSinceConfession = 0;
  DateTime? _lastConfessionDate;
  int _streak = 0;
  int _longestStreak = 0;
  bool _checkedInToday = false;

  @override
  void initState() {
    super.initState();
    _today = EthiopianCalendar.today();
    _ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _fa = CurvedAnimation(parent: _ac, curve: Curves.easeInOut);
    _ac.forward();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await AccountPreferences.load();
    final lastConfStr = prefs.getString('last_confession');
    final lastCheckIn = prefs.getString('streak_last_checkin');
    final streak = prefs.getInt('streak_count') ?? 0;
    final longest = prefs.getInt('streak_longest') ?? 0;

    final todayStr = _dateKey(DateTime.now());
    bool checkedToday = lastCheckIn == todayStr;
    int currentStreak = streak;

    // If last check-in wasn't today or yesterday, streak is broken
    if (lastCheckIn != null && !checkedToday) {
      final lastDate = DateTime.parse(lastCheckIn);
      final daysSince = DateTime.now().difference(lastDate).inDays;
      if (daysSince > 1) {
        currentStreak = 0;
        await prefs.setInt('streak_count', 0);
      }
    }

    setState(() {
      _morningTime = prefs.getString('prayer_morning') ?? '';
      _noonTime = prefs.getString('prayer_noon') ?? '';
      _eveningTime = prefs.getString('prayer_evening') ?? '';
      _nightTime = prefs.getString('prayer_night') ?? '';
      if (lastConfStr != null) {
        _lastConfessionDate = DateTime.parse(lastConfStr);
        _daysSinceConfession = DateTime.now().difference(_lastConfessionDate!).inDays;
      }
      _streak = currentStreak;
      _longestStreak = longest;
      _checkedInToday = checkedToday;
    });
    if (_daysSinceConfession >= 30) await showConfessionNotification();
  }

  String _dateKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';

  Future<void> _checkInToday() async {
    if (_checkedInToday) return;
    final prefs = await AccountPreferences.load();
    final newStreak = _streak + 1;
    final newLongest = newStreak > _longestStreak ? newStreak : _longestStreak;
    final todayKey = _dateKey(DateTime.now());
    await prefs.setInt('streak_count', newStreak);
    await prefs.setInt('streak_longest', newLongest);
    await prefs.setString('streak_last_checkin', todayKey);
    unawaited(dualWriteStreakToFirestore(newStreak, newLongest, todayKey));
    setState(() {
      _streak = newStreak;
      _longestStreak = newLongest;
      _checkedInToday = true;
    });
    if (!mounted) return;
    String msg = '🔥 Day $newStreak! Keep it going.';
    if (newStreak == 7) msg = '🎉 7 day streak! A full week of devotion!';
    if (newStreak == 30) msg = '🏆 30 days! Amazing dedication!';
    if (newStreak == 100) msg = '👑 100 days! You are truly faithful!';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: TextStyle(color: AppColors(widget.isDark).text)),
      backgroundColor: AppColors(widget.isDark).card,
      duration: const Duration(seconds: 3),
    ));
    if (newStreak == 7 || newStreak == 30 || newStreak == 100) {
      celebrateMilestone(context, message: msg, color: AppColors(widget.isDark).gold, isDark: widget.isDark);
      await maybeUnlockAchievement(context, 'streak_$newStreak', widget.isDark);
    }
  }

  Future<void> _savePrayerTime(String key, String time, int notifId, String label) async {
    final prefs = await AccountPreferences.load();
    await prefs.setString(key, time);
    if (time.isNotEmpty) {
      if (mounted) await maybeUnlockAchievement(context, 'first_prayer', widget.isDark);
      final parts = time.split(':');
      await schedulePrayerNotification(notifId, int.parse(parts[0]), int.parse(parts[1]), label);
    } else {
      await cancelNotification(notifId);
    }
  }

  void _showTimeDialog(String label, String current, Function(String) onSave) async {
    final c = AppColors(widget.isDark);
    TimeOfDay initial = TimeOfDay.now();
    if (current.isNotEmpty) {
      final parts = current.split(':');
      if (parts.length == 2) {
        initial = TimeOfDay(hour: int.tryParse(parts[0]) ?? 0, minute: int.tryParse(parts[1]) ?? 0);
      }
    }
    if (current.isNotEmpty) {
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: c.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(label, style: TextStyle(color: c.text, fontWeight: FontWeight.w700)),
          content: Text('Current: $current. What would you like to do?', style: TextStyle(color: c.muted, fontSize: 13)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, 'remove'), child: Text('Remove', style: TextStyle(color: c.red))),
            TextButton(onPressed: () => Navigator.pop(ctx, 'cancel'), child: Text('Cancel', style: TextStyle(color: c.muted))),
            GestureDetector(
              onTap: () => Navigator.pop(ctx, 'change'),
              child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(8)),
                child: Text('Change', style: TextStyle(color: widget.isDark ? const Color(0xFF1B120B) : Colors.white, fontWeight: FontWeight.w700))),
            ),
          ],
        ),
      );
      if (action == 'remove') { onSave(''); return; }
      if (action == 'cancel' || action == null) return;
    }
    if (!mounted) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      initialEntryMode: TimePickerEntryMode.dial,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          timePickerTheme: TimePickerThemeData(
            backgroundColor: c.card,
            hourMinuteColor: c.goldBg,
            hourMinuteTextColor: c.text,
            dayPeriodColor: c.goldBg,
            dayPeriodTextColor: c.gold,
            dialBackgroundColor: c.strip,
            dialHandColor: c.gold,
            dialTextColor: c.text,
            entryModeIconColor: c.gold,
            confirmButtonStyle: ButtonStyle(foregroundColor: WidgetStateProperty.all(c.gold)),
            cancelButtonStyle: ButtonStyle(foregroundColor: WidgetStateProperty.all(c.muted)),
          ),
          colorScheme: ColorScheme.dark(primary: c.gold, onPrimary: widget.isDark ? const Color(0xFF1B120B) : Colors.white, surface: c.card, onSurface: c.text),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      final h = picked.hour.toString().padLeft(2, '0');
      final m = picked.minute.toString().padLeft(2, '0');
      onSave('$h:$m');
    }
  }

  Future<void> _markConfessed() async {
    final now = DateTime.now();
    final prefs = await AccountPreferences.load();
    await prefs.setString('last_confession', now.toIso8601String());
    setState(() { _lastConfessionDate = now; _daysSinceConfession = 0; });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('✝  Confession recorded. God bless you, ${widget.profile.name}.',
          style: TextStyle(color: AppColors(widget.isDark).text)),
      backgroundColor: AppColors(widget.isDark).card,
      duration: const Duration(seconds: 3),
    ));
    await maybeUnlockAchievement(context, 'first_confession', widget.isDark);
  }

  @override
  void didUpdateWidget(HomeScreen old) {
    super.didUpdateWidget(old);
    if (old.isDark != widget.isDark) _ac.forward(from: 0);
  }

  @override
  void dispose() { _ac.dispose(); super.dispose(); }

  String _mn(int m) => ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][m-1];

  String _firstName() {
    final parts = widget.profile.name.trim().split(' ');
    return parts.isNotEmpty ? parts[0] : widget.profile.name;
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    return FadeTransition(
      opacity: _fa,
      child: Scaffold(
        backgroundColor: c.bg,
        body: ParchmentBackground(isDark: widget.isDark, child: SafeArea(
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _hero(c), ManuscriptBand(isDark: widget.isDark), _feastBanner(c), _dateStrip(c),
              _streakCard(c),
              _label('VERSE OF THE DAY', c), _verseCard(c),
              _label('TODAY\'S SAINT', c), _saintCard(c),
              _label('PRAYER REMINDERS', c), _prayerSection(c),
              _label('CONFESSION', c), _confCard(c),
              _label('FASTING', c), _fastingCard(c),
              const SizedBox(height: 24),
            ]),
          ),
        )),
      ),
    );
  }

  Widget _feastBanner(AppColors c) {
    final feast = nextMajorFeast();
    if (feast.daysRemaining != 0) return const SizedBox.shrink();
    final onGold = widget.isDark ? const Color(0xFF1B120B) : Colors.white;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFE3C878), Color(0xFFC9A84C), Color(0xFFA98937)]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: c.gold.withAlpha(110), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Row(children: [
        const Text('✨', style: TextStyle(fontSize: 26)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Happy ${feast.nameEn}!', style: TextStyle(color: onGold, fontWeight: FontWeight.w800, fontSize: 14)),
          Text('መልካም ${feast.nameAm} በዓል!', style: TextStyle(color: onGold.withAlpha(210), fontSize: 12, fontStyle: FontStyle.italic)),
        ])),
      ]),
    );
  }

  Widget _hero(AppColors c) {
    final isFeastToday = nextMajorFeast().daysRemaining == 0;
    return Container(
    width: double.infinity,
    // Fades into the parchment wash underneath rather than ending in a
    // hard-edged solid block.
    decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.hero, c.hero.withAlpha(0)])),
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
    child: Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        GestureDetector(
          onTap: widget.onToggleTheme,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 56, height: 30,
            decoration: BoxDecoration(
              color: widget.isDark ? const Color(0xFF2A1010) : const Color(0xFFF0EBE0),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: c.gold, width: 1),
            ),
            child: Stack(children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300), curve: Curves.easeInOut,
                left: widget.isDark ? 28 : 2, top: 2,
                child: Container(
                  width: 24, height: 24,
                  decoration: BoxDecoration(color: c.gold, shape: BoxShape.circle),
                  child: Center(child: Text(widget.isDark ? '🌙' : '☀️', style: const TextStyle(fontSize: 13))),
                ),
              ),
            ]),
          ),
        ),
      ]),
      const SizedBox(height: 16),
      Container(
        width: 110, height: 110,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // A slightly warmer, wider glow on feast days — a subtle accent
          // shift rather than touching AppColors globally, so every other
          // screen's contrast stays exactly as it was.
          boxShadow: [BoxShadow(color: (isFeastToday ? const Color(0xFFFFD700) : c.gold).withAlpha(isFeastToday ? 100 : 60), blurRadius: isFeastToday ? 30 : 20, spreadRadius: isFeastToday ? 4 : 2)],
        ),
        child: ClipOval(
          child: Image.asset('assets/images/logo.png', fit: BoxFit.cover),
        ),
      ),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('☩', style: TextStyle(fontSize: 16, color: c.terracotta)),
        const SizedBox(width: 10),
        Text('YENEFS_ABAT', style: TextStyle(fontSize: 22, color: c.text, letterSpacing: 0, fontWeight: FontWeight.w800)),
        const SizedBox(width: 10),
        Text('☩', style: TextStyle(fontSize: 16, color: c.teal)),
      ]),
      const SizedBox(height: 4),
      Text('የነፍስ አባት', style: TextStyle(fontSize: 15, color: c.muted, fontStyle: FontStyle.italic)),
      const SizedBox(height: 12),
      ManuscriptRule(isDark: widget.isDark),
      const SizedBox(height: 12),
      Text('Peace be upon you, ${_firstName()}', style: TextStyle(fontSize: 13, color: c.muted)),
      const SizedBox(height: 4),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.gold.withAlpha(80), width: 0.5)),
        child: Text(widget.profile.role, style: TextStyle(fontSize: 11, color: c.gold, fontWeight: FontWeight.w600)),
      ),
      const SizedBox(height: 6),
      Text(_today.zemene, style: TextStyle(fontSize: 11, color: c.gold, letterSpacing: 1, fontStyle: FontStyle.italic)),
    ]),
  );
  }

  Widget _dateStrip(AppColors c) {
    final now = DateTime.now();
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: c.card, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border, width: 0.5),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${_today.monthName} ${_today.day}, ${_today.year}',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: c.text)),
          const SizedBox(height: 3),
          Text('${_mn(now.month)} ${now.day}, ${now.year}',
              style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic)),
          const SizedBox(height: 3),
          Text('Day ${_today.dayOfYear} of ${_today.totalDaysInYear}',
              style: TextStyle(fontSize: 11, color: c.muted)),
        ]),
        if (isFastingDay(now))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: c.teal.withAlpha(24), borderRadius: BorderRadius.circular(20), border: Border.all(color: c.teal, width: 0.8)),
            child: Text('✦ Fasting Day', style: TextStyle(fontSize: 11, color: c.teal, fontWeight: FontWeight.w700)),
          ),
      ]),
    );
  }

  Widget _label(String t, AppColors c) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
    child: ManuscriptHeading(t, c),
  );

  Widget _verseCard(AppColors c) {
    final verse = verseForToday();
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      child: ManuscriptFrame(isDark: widget.isDark, child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.goldBg, c.card]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.gold, width: 1),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('የዕለቱ ቃል', style: TextStyle(fontSize: 12, color: c.gold, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
          const Spacer(),
          GestureDetector(
            onTap: () => Share.share('${verse.textAm}\n\n${verse.textEn}\n\n— ${verse.refAm} / ${verse.refEn}'),
            child: Icon(Icons.ios_share_rounded, color: c.gold, size: 18),
          ),
        ]),
        const SizedBox(height: 10),
        Text('"${verse.textAm}"', style: TextStyle(fontSize: 14, color: c.text, height: 1.6, fontStyle: FontStyle.italic)),
        const SizedBox(height: 6),
        Text('"${verse.textEn}"', style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.5, fontStyle: FontStyle.italic)),
        const SizedBox(height: 8),
        Text('— ${verse.refAm} / ${verse.refEn}', style: TextStyle(fontSize: 11, color: c.gold, fontWeight: FontWeight.w600)),
      ]),
    )),
    );
  }

  Widget _streakCard(AppColors c) {
    final flameColor = _streak >= 30 ? const Color(0xFFFF6B35) : _streak >= 7 ? const Color(0xFFFFA726) : c.gold;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      child: ManuscriptFrame(isDark: widget.isDark, child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _checkedInToday
              ? [c.goldBg, c.goldBg]
              : [c.card, c.card],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _checkedInToday ? c.gold : c.border, width: _checkedInToday ? 1.5 : 0.5),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Row(children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.card,
            border: Border.all(color: flameColor, width: 2),
            boxShadow: _streak > 0 ? [BoxShadow(color: flameColor.withAlpha(80), blurRadius: 12, spreadRadius: 1)] : [],
          ),
          child: Center(child: Text(_streak > 0 ? '🔥' : '🕊️', style: const TextStyle(fontSize: 26))),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            TweenAnimationBuilder<double>(
              key: ValueKey(_streak),
              tween: Tween(begin: 1.4, end: 1.0),
              duration: const Duration(milliseconds: 450),
              curve: Curves.elasticOut,
              builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
              child: Text('$_streak', style: TextStyle(fontSize: 26, color: c.text, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 6),
            Text(_streak == 1 ? 'day streak' : 'day streak', style: TextStyle(fontSize: 13, color: c.muted, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 2),
          Text(
            _longestStreak > _streak ? 'Best: $_longestStreak days' : (_streak == 0 ? 'Start your streak today' : 'Personal best!'),
            style: TextStyle(fontSize: 11, color: c.muted, fontStyle: FontStyle.italic),
          ),
        ])),
        GestureDetector(
          onTap: _checkInToday,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _checkedInToday ? c.green.withAlpha(30) : c.gold,
              borderRadius: BorderRadius.circular(14),
              border: _checkedInToday ? Border.all(color: c.green, width: 1) : null,
            ),
            child: _checkedInToday
                ? Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.check_circle, color: c.green, size: 18),
                    const SizedBox(width: 4),
                    Text('Done', style: TextStyle(fontSize: 12, color: c.green, fontWeight: FontWeight.w700)),
                  ])
                : Text('Check In', style: TextStyle(fontSize: 12, color: widget.isDark ? const Color(0xFF1B120B) : Colors.white, fontWeight: FontWeight.w800)),
          ),
        ),
      ]),
    )),
    );
  }

  Widget _saintCard(AppColors c) {
    final todayFeast = getEotcDay(_today.month, _today.day);
    final isAnnual = todayFeast?.isAnnual ?? false;
    final synaxarium = getSynaxarium(_today.month, _today.day);

    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => SaintStoryScreen(
            isDark: widget.isDark,
            feastName: todayFeast?.name ?? 'No feast today',
            dateLabel: '${_today.monthNameAmharic} ${_today.day}, ${_today.year}',
            isAnnual: isAnnual,
            story: synaxarium?.fullStory,
          ),
        ));
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isAnnual ? c.goldBg : c.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isAnnual ? c.gold : c.border, width: isAnnual ? 1.5 : 0.5),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.gold, width: 0.5)),
              child: Center(child: Text(isAnnual ? '⭐' : '☩', style: TextStyle(fontSize: 20, color: c.gold))),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                todayFeast != null ? todayFeast.name : 'No feast today',
                style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                '${_today.monthNameAmharic} ${_today.day}, ${_today.year}',
                style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic),
              ),
              if (isAnnual) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: c.gold.withAlpha(30), borderRadius: BorderRadius.circular(8)),
                  child: Text('ዓመታዊ በዓል', style: TextStyle(fontSize: 10, color: c.gold, fontWeight: FontWeight.w700)),
                ),
              ],
            ])),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => ShareCardScreen(isDark: widget.isDark, initialTab: 1))),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Icon(Icons.ios_share_rounded, color: c.gold, size: 17),
              ),
            ),
            Icon(Icons.chevron_right, color: c.muted, size: 20),
          ]),
          if (synaxarium != null) ...[
            const SizedBox(height: 10),
            Container(height: 0.5, color: c.border),
            const SizedBox(height: 10),
            Text(
              synaxarium.snippet,
              style: TextStyle(fontSize: 12, color: c.muted, height: 1.5),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Text('Tap to read more →', style: TextStyle(fontSize: 11, color: c.gold, fontWeight: FontWeight.w600)),
          ],
        ]),
      ),
    );
  }

  Widget _prayerSection(AppColors c) {
    final slots = [
      {'label': 'Morning Prayer', 'amharic': 'የጥዋት ጸሎት', 'icon': '🌅', 'time': _morningTime, 'key': 'prayer_morning', 'id': 0},
      {'label': 'Noon Prayer', 'amharic': 'የቀትር ጸሎት', 'icon': '☀️', 'time': _noonTime, 'key': 'prayer_noon', 'id': 1},
      {'label': 'Evening Prayer', 'amharic': 'የሰዓት ጸሎት', 'icon': '🌇', 'time': _eveningTime, 'key': 'prayer_evening', 'id': 2},
      {'label': 'Night Prayer', 'amharic': 'የሌሊት ጸሎት', 'icon': '🌙', 'time': _nightTime, 'key': 'prayer_night', 'id': 3},
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      decoration: BoxDecoration(
        color: c.card, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border, width: 0.5),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(children: slots.asMap().entries.map((entry) {
        final i = entry.key;
        final slot = entry.value;
        final label = slot['label'] as String;
        final amharic = slot['amharic'] as String;
        final icon = slot['icon'] as String;
        final time = slot['time'] as String;
        final key = slot['key'] as String;
        final id = slot['id'] as int;
        final isLast = i == slots.length - 1;
        return Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              Text(icon, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w600)),
                Text(amharic, style: TextStyle(fontSize: 12, color: c.muted)),
              ])),
              GestureDetector(
                onTap: () => _showTimeDialog(label, time, (newTime) async {
                  setState(() {
                    if (key == 'prayer_morning') {
                      _morningTime = newTime;
                    } else if (key == 'prayer_noon') {
                      _noonTime = newTime;
                    } else if (key == 'prayer_evening') {
                      _eveningTime = newTime;
                    } else {
                      _nightTime = newTime;
                    }
                  });
                  await _savePrayerTime(key, newTime, id, label);
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: time.isNotEmpty ? c.goldBg : c.strip,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: time.isNotEmpty ? c.gold : c.border, width: 0.5),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(alarmIcon(time.isNotEmpty),
                        color: time.isNotEmpty ? c.gold : c.muted, size: 14),
                    const SizedBox(width: 6),
                    Text(time.isNotEmpty ? time : 'Set Time',
                        style: TextStyle(fontSize: 12, color: time.isNotEmpty ? c.gold : c.muted, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ]),
          ),
          if (!isLast) Divider(color: c.border, height: 0.5, indent: 16, endIndent: 16),
        ]);
      }).toList()),
    );
  }

  Widget _confCard(AppColors c) {
    final isOverdue = _daysSinceConfession >= 30;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.goldBg, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isOverdue ? c.red : c.gold.withAlpha(76), width: isOverdue ? 1.5 : 1),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(children: [
        Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.gold, width: 0.5)),
            child: const Center(child: Text('📿', style: TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('PREPARE FOR CONFESSION', style: TextStyle(fontSize: 12, color: c.text, letterSpacing: 0.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              _lastConfessionDate == null ? 'No confession recorded yet'
                  : 'Last confession $_daysSinceConfession day${_daysSinceConfession == 1 ? '' : 's'} ago',
              style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic),
            ),
            if (_lastConfessionDate != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (_daysSinceConfession / 30).clamp(0.0, 1.0),
                  backgroundColor: c.border,
                  valueColor: AlwaysStoppedAnimation<Color>(isOverdue ? c.red : c.gold),
                  minHeight: 5,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                isOverdue ? '⚠  30 days passed — time to confess!' : '${30 - _daysSinceConfession} days until 30-day reminder',
                style: TextStyle(fontSize: 11, color: isOverdue ? c.red : c.gold, fontWeight: FontWeight.w600),
              ),
            ],
          ])),
        ]),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: _markConfessed,
          child: Container(
            width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(12)),
            child: Center(child: Text('✝  I just confessed today',
                style: TextStyle(fontSize: 13, color: widget.isDark ? const Color(0xFF1B120B) : Colors.white, fontWeight: FontWeight.w700))),
          ),
        ),
      ]),
    );
  }

  Widget _fastingCard(AppColors c) {
    final now = DateTime.now();
    final period = currentFastingPeriod(now);
    final fasting = isFastingDay(now);
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => FastingTrackerScreen(isDark: widget.isDark))),
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: fasting ? c.goldBg : c.card, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: fasting ? c.gold : c.border, width: fasting ? 1.5 : 0.5),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.gold, width: 0.5)),
            child: const Center(child: Text('🕊', style: TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              period != null ? '${period.nameEnglish} — Day ${period.dayNumber(now)} of ${period.totalDays}'
                  : (fasting ? 'Fasting Day' : 'Fasting Tracker'),
              style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              period != null ? period.nameAmharic : (fasting ? 'ጾም ቀን — Wednesday/Friday fast' : 'Track your fasting streak'),
              style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic),
            ),
          ])),
          Icon(Icons.chevron_right, color: c.muted, size: 20),
        ]),
      ),
    );
  }

}
