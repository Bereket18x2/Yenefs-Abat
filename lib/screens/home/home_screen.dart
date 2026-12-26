import 'dart:async';
import 'dart:convert';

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
  List<PenanceItem> _penance = [];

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
    final lastConfStr = (await ProtectedStore.load()).getString('last_confession');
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

    final penance = <PenanceItem>[];
    final penanceRaw = (await ProtectedStore.load()).getString('penance_items');
    if (penanceRaw != null) {
      try {
        penance.addAll((jsonDecode(penanceRaw) as List).map((e) => PenanceItem.fromJson(Map<String, dynamic>.from(e as Map))));
      } catch (_) { /* Malformed local data: show the empty state rather than crash Home. */ }
    }
    // Stop reminders for penance whose date range has ended.
    unawaited(pruneEndedPenanceReminders(penance));
    // One-time: penance reminders scheduled by older versions carried the
    // penance name in a public notification. Re-schedule them with the
    // private, generic wording.
    // Best-effort: a scheduling failure must never stop Home from loading,
    // and the flag is only set once every reminder was re-scheduled.
    if (prefs.getBool('penance_reminders_private_v1') != true) {
      try {
        for (final item in penance.where((i) => i.reminderEnabled && !i.finished)) {
          await schedulePenanceReminder(item);
        }
        await prefs.setBool('penance_reminders_private_v1', true);
      } catch (e) {
        debugPrint('Penance reminder migration deferred: $e');
      }
    }

    if (!mounted) return;
    setState(() {
      _penance = penance;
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
    if (_daysSinceConfession >= 30) await maybeShowConfessionReminder();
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
      if (!mounted || !await ensureRemindersAllowed(context)) return;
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
                child: Text('Change', style: TextStyle(color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700))),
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
          colorScheme: ColorScheme.dark(primary: c.gold, onPrimary: AppColors(widget.isDark).onGold, surface: c.card, onSurface: c.text),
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
    await (await ProtectedStore.load()).setString('last_confession', now.toIso8601String());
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


  String _firstName() {
    final parts = widget.profile.name.trim().split(' ');
    return parts.isNotEmpty ? parts[0] : widget.profile.name;
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    final now = DateTime.now();
    return FadeTransition(
      opacity: _fa,
      child: Scaffold(
        backgroundColor: c.bg,
        body: ParchmentBackground(isDark: widget.isDark, child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: c.gold,
            backgroundColor: c.card,
            onRefresh: _loadData,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 96), // clear the floating angel
              children: [
                _topBar(c),
                _pad(_senayEntry(c), top: 12),
                _feastBanner(c),
                _pad(TodayCard(isDark: widget.isDark, now: now), top: 12),
                _label('PRAYER TIMES · የጸሎት ሰዓት', c),
                _pad(_prayerSection(c)),
                _label('PENANCE · ቀኖና', c),
                _pad(PenanceProgressCard(isDark: widget.isDark, items: _penance, onOpen: () => _go(MainTabs.penance))),
                _label('SPIRITUAL TOOLS · መንፈሳዊ መሣሪያዎች', c),
                _pad(QuickActionsGrid(isDark: widget.isDark, actions: _quickActions(), iconFor: _quickIcon)),
                _streakCard(c),
                _label('VERSE OF THE DAY · የዕለቱ ቃል', c),
                _verseCard(c),
                _label("TODAY'S SAINT · ስንክሳር", c),
                _saintCard(c),
                _label('CONFESSION · ንስሐ', c),
                _confCard(c),
              ],
            ),
          ),
        )),
      ),
    );
  }

  Widget _pad(Widget child, {double top = 0}) => Padding(padding: EdgeInsets.fromLTRB(14, top, 14, 0), child: child);

  void _go(int tab) {
    if (widget.onNavigate != null) widget.onNavigate!(tab);
  }

  void _push(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  List<QuickAction> _quickActions() => [
    QuickAction(label: 'Confess', amharic: 'ንስሐ', onTap: () => _go(MainTabs.confess)),
    QuickAction(label: 'Calendar', amharic: 'ቀን መቁጠሪያ', onTap: () => _go(MainTabs.calendar)),
    QuickAction(label: 'Fasting', amharic: 'ጾም', onTap: () => _push(FastingTrackerScreen(isDark: widget.isDark))),
    QuickAction(label: 'Focus', amharic: 'ጸሎት ጊዜ', onTap: () => _push(FocusSetupScreen(isDark: widget.isDark))),
    QuickAction(label: 'Senay AI', amharic: 'ሠናይ', onTap: () => _push(AiAssistantScreen(isDark: widget.isDark))),
    QuickAction(label: 'Church', amharic: 'ቤተ ክርስቲያን', onTap: () => _go(MainTabs.church)),
    QuickAction(label: 'Family', amharic: 'ቤተሰብ', onTap: () => _push(FamilyScreen(isDark: widget.isDark))),
    QuickAction(label: 'Journal', amharic: 'ማስታወሻ', onTap: () => _push(ReflectionJournalScreen(isDark: widget.isDark))),
  ];

  // Literal Icons.* per case so release icon tree-shaking can trace them.
  static IconData _quickIcon(int i) {
    switch (i) {
      case 0: return Icons.church_outlined;
      case 1: return Icons.calendar_month_outlined;
      case 2: return Icons.spa_outlined;
      case 3: return Icons.self_improvement_outlined;
      case 4: return Icons.auto_awesome_outlined;
      case 5: return Icons.location_on_outlined;
      case 6: return Icons.groups_outlined;
      default: return Icons.menu_book_outlined;
    }
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'እንደምን አደሩ';
    if (h < 18) return 'እንደምን ዋሉ';
    return 'እንደምን አመሹ';
  }

  static IconData _themeToggleIcon(bool dark) {
    switch (dark) {
      case true: return Icons.light_mode_outlined;
      default: return Icons.dark_mode_outlined;
    }
  }

  Widget _topBar(AppColors c) {
    final isFeastToday = nextMajorFeast().daysRemaining == 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 0),
      child: Row(children: [
        Container(
          width: 48, height: 48,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: c.gold, width: 1.4),
            // A warmer glow on the five major feast days.
            boxShadow: [BoxShadow(color: c.gold.withAlpha(isFeastToday ? 140 : 60), blurRadius: isFeastToday ? 18 : 10)],
          ),
          child: ClipOval(child: Image.asset('assets/images/logo.png', fit: BoxFit.cover, semanticLabel: 'Yenefs Abat logo')),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${_greeting()}፣ ${_firstName()}', maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 18, color: c.text, fontWeight: FontWeight.w800)),
          Text('Peace be upon you${widget.profile.role.isNotEmpty ? ' · ${widget.profile.role}' : ''}',
              maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: c.muted)),
        ])),
        IconButton(
          tooltip: widget.isDark ? 'Switch to light mode' : 'Switch to dark mode',
          onPressed: widget.onToggleTheme,
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, a) => RotationTransition(turns: Tween(begin: 0.75, end: 1.0).animate(a), child: FadeTransition(opacity: a, child: child)),
            child: Icon(_themeToggleIcon(widget.isDark), key: ValueKey(widget.isDark), color: c.goldText),
          ),
        ),
      ]),
    );
  }

  Widget _senayEntry(AppColors c) {
    const gold = Color(0xFFFFDF96);
    final radius = BorderRadius.circular(18);
    return Material(
      color: const Color(0xFF571C32),
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: c.gold.withAlpha(160)),
          gradient: const LinearGradient(colors: [Color(0xFF481629), Color(0xFF792D46)]),
        ),
        child: InkWell(
          onTap: () => _push(AiAssistantScreen(isDark: widget.isDark)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              const CircleAvatar(radius: 21, backgroundColor: Color(0x26FFDF96),
                child: Icon(Icons.forum_outlined, color: gold, size: 23)),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Senay  ·  ሠናይ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                Text('AI faith assistant', style: TextStyle(color: gold, fontSize: 13)),
              ])),
              const Icon(Icons.arrow_forward_rounded, color: gold),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _feastBanner(AppColors c) {
    final feast = nextMajorFeast();
    if (feast.daysRemaining != 0) return const SizedBox.shrink();
    final onGold = AppColors(widget.isDark).onGold;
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
          Text('የዕለቱ ቃል', style: TextStyle(fontSize: 12, color: c.goldText, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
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
        Text('— ${verse.refAm} / ${verse.refEn}', style: TextStyle(fontSize: 11, color: c.goldText, fontWeight: FontWeight.w600)),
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
                : Text('Check In', style: TextStyle(fontSize: 12, color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w800)),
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
              child: Center(child: Text(isAnnual ? '⭐' : '☩', style: TextStyle(fontSize: 20, color: c.goldText))),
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
                  child: Text('ዓመታዊ በዓል', style: TextStyle(fontSize: 10, color: c.goldText, fontWeight: FontWeight.w700)),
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
            Text('Tap to read more →', style: TextStyle(fontSize: 11, color: c.goldText, fontWeight: FontWeight.w600)),
          ],
        ]),
      ),
    );
  }

  Widget _prayerSection(AppColors c) {
    // Same storage keys and notification ids (0-3) as before.
    final slots = [
      ('Morning Prayer', 'የጥዋት ጸሎት', _morningTime, 'prayer_morning', 0),
      ('Noon Prayer', 'የቀትር ጸሎት', _noonTime, 'prayer_noon', 1),
      ('Evening Prayer', 'የሰዓት ጸሎት', _eveningTime, 'prayer_evening', 2),
      ('Night Prayer', 'የሌሊት ጸሎት', _nightTime, 'prayer_night', 3),
    ];
    return PrayerTimesCard(
      isDark: widget.isDark,
      slots: [
        for (final (label, amharic, time, key, id) in slots)
          PrayerSlot(
            label: label, amharic: amharic, time: time,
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
          ),
      ],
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
                style: TextStyle(fontSize: 11, color: isOverdue ? c.red : c.goldText, fontWeight: FontWeight.w600),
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
                style: TextStyle(fontSize: 13, color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700))),
          ),
        ),
      ]),
    );
  }
}
