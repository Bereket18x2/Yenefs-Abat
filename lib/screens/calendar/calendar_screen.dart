
import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// CALENDAR SCREEN
// ═══════════════════════════════════════════════




class CalendarScreen extends StatefulWidget {
  final bool isDark;
  const CalendarScreen({super.key, required this.isDark});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late EthiopianDate _today;
  late int _viewMonth, _viewYear;
  int? _selectedDay;

  final _gregDayCtrl = TextEditingController();
  final _gregMonthCtrl = TextEditingController();
  final _gregYearCtrl = TextEditingController();
  final _ethDayCtrl = TextEditingController();
  final _ethMonthCtrl = TextEditingController();
  final _ethYearCtrl = TextEditingController();
  String _convResult = '';
  bool _convToEth = true;

  @override
  void initState() {
    super.initState();
    _today = EthiopianCalendar.today();
    _viewMonth = _today.month;
    _viewYear = _today.year;
    _selectedDay = _today.day;
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) maybeUnlockAchievement(context, 'calendar_explorer', widget.isDark);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _gregDayCtrl.dispose(); _gregMonthCtrl.dispose(); _gregYearCtrl.dispose();
    _ethDayCtrl.dispose(); _ethMonthCtrl.dispose(); _ethYearCtrl.dispose();
    super.dispose();
  }

  AppColors get c => AppColors(widget.isDark);

  void _prevMonth() => setState(() {
    if (_viewMonth == 1) { _viewMonth = 13; _viewYear--; } else { _viewMonth--; }
    _selectedDay = null;
  });

  void _nextMonth() => setState(() {
    if (_viewMonth == 13) { _viewMonth = 1; _viewYear++; } else { _viewMonth++; }
    _selectedDay = null;
  });

  String _amharicDow(int weekday) {
    const days = ['ሰኞ','ማክሰኞ','ረቡዕ','ሐሙስ','ዓርብ','ቅዳሜ','እሁድ'];
    return days[weekday - 1];
  }

  String _formatGregorian(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    return '${days[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  bool _isToday(int day) => day == _today.day && _viewMonth == _today.month && _viewYear == _today.year;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(children: [
          Container(
            color: c.hero, padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(children: [
              Row(children: [
                Icon(Icons.calendar_month_outlined, color: c.gold, size: 22),
                const SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    '${_amharicDow(DateTime.now().weekday)} ${EthiopianCalendar.monthsAmharic[_today.month - 1]} ${_today.day}, ${_today.year}',
                    style: TextStyle(fontSize: 16, color: c.text, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(_formatGregorian(DateTime.now()), style: TextStyle(fontSize: 12, color: c.muted)),
                ]),
              ]),
              const SizedBox(height: 12),
              TabBar(
                controller: _tabController,
                labelColor: c.gold, unselectedLabelColor: c.muted,
                indicatorColor: c.gold, indicatorWeight: 2,
                labelStyle: const TextStyle(fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w700),
                tabs: const [Tab(text: 'CALENDAR'), Tab(text: 'CONVERTER')],
              ),
            ]),
          ),
          Expanded(child: TabBarView(controller: _tabController, children: [_buildCalendarTab(), _buildConverterTab()])),
        ]),
      ),
    );
  }

  Widget _buildCalendarTab() {
    final daysInMonth = EthiopianCalendar.daysInMonth(_viewMonth, _viewYear);
    final monthAmharic = EthiopianCalendar.monthsAmharic[_viewMonth - 1];
    final firstGreg = EthiopianCalendar.toGregorian(1, _viewMonth, _viewYear);
    final startCol = firstGreg.weekday - 1;
    return SingleChildScrollView(
      child: Column(children: [
        Container(
          color: c.hero, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            _navArrow(Icons.chevron_left, _prevMonth),
            Expanded(child: Column(children: [
              Text('$monthAmharic $_viewYear', style: TextStyle(fontSize: 17, color: c.text, fontWeight: FontWeight.w700)),
              if (_viewMonth != _today.month || _viewYear != _today.year)
                GestureDetector(
                  onTap: () => setState(() { _viewMonth = _today.month; _viewYear = _today.year; _selectedDay = _today.day; }),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('↺ Back to today · ዛሬ', style: TextStyle(fontSize: 12, color: c.goldText, fontWeight: FontWeight.w700)),
                  ),
                ),
            ])),
            _navArrow(Icons.chevron_right, _nextMonth),
          ]),
        ),
        Container(
          color: c.hero, padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: Row(
            children: ['ሰኞ','ማክ','ረቡ','ሐሙ','ዓር','ቅዳ','እሁ'].map((name) =>
              Expanded(child: Center(child: Text(name, style: TextStyle(fontSize: 13, color: c.muted, fontWeight: FontWeight.w600))))
            ).toList(),
          ),
        ),
        Container(height: 0.5, color: c.border),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: GridView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 0, childAspectRatio: 1.8,
            ),
            itemCount: startCol + daysInMonth,
            itemBuilder: (context, index) {
              if (index < startCol) return const SizedBox();
              final day = index - startCol + 1;
              final today = _isToday(day);
              final selected = _selectedDay == day && !today;
              final eotcDay = getEotcDay(_viewMonth, day);
              final isAnnual = eotcDay?.isAnnual ?? false;
              return GestureDetector(
                onTap: () => setState(() => _selectedDay = day),
                child: Container(
                  margin: const EdgeInsets.all(1),
                  decoration: BoxDecoration(
                    color: isAnnual && !today ? c.goldBg.withAlpha(100) : null,
                    border: today ? Border.all(color: c.burgundy, width: 1.5)
                        : selected ? Border.all(color: c.gold, width: 1.5)
                        : isAnnual ? Border.all(color: c.gold.withAlpha(80), width: 0.5) : null,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Stack(alignment: Alignment.center, children: [
                    Text('$day', style: TextStyle(
                      fontSize: 14,
                      color: today ? c.burgundy : isAnnual ? c.goldText : c.text,
                      fontWeight: today || isAnnual ? FontWeight.w800 : FontWeight.w400,
                    )),
                    if (eotcDay != null) Positioned(bottom: 2, child: Container(
                      width: 4, height: 4,
                      decoration: BoxDecoration(
                        color: isAnnual ? c.gold : c.muted.withAlpha(120),
                        shape: BoxShape.circle,
                      ),
                    )),
                  ]),
                ),
              );
            },
          ),
        ),
        Container(height: 0.5, color: c.border),
        // ── Selected day feast card ──
        if (_selectedDay != null)
          Builder(builder: (ctx) {
            final feast = getEotcDay(_viewMonth, _selectedDay!);
            final isAnnual = feast?.isAnnual ?? false;
            final synaxarium = getSynaxarium(_viewMonth, _selectedDay!);
            // The visible "Tap to read…" line was removed; keep the action
            // discoverable for screen readers.
            return Semantics(
              button: true,
              hint: synaxarium != null ? 'Opens the Synaxarium reading' : 'Opens details for this day',
              child: GestureDetector(
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => SaintStoryScreen(
                    isDark: widget.isDark,
                    feastName: feast?.name ?? 'No feast recorded for this day',
                    dateLabel: '$monthAmharic $_selectedDay',
                    isAnnual: isAnnual,
                    story: synaxarium?.fullStory,
                  ),
                ));
              },
              child: Container(
                margin: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isAnnual ? c.goldBg : c.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: isAnnual ? c.gold : c.border, width: isAnnual ? 1.5 : 0.5),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.gold, width: 0.5)),
                      child: Center(child: Text(isAnnual ? '⭐' : '☩', style: TextStyle(fontSize: 20, color: c.goldText))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('$monthAmharic $_selectedDay', style: TextStyle(fontSize: 11, color: c.muted)),
                      const SizedBox(height: 4),
                      Text(feast != null ? feast.name : 'No feast recorded for this day',
                        style: TextStyle(fontSize: 15, color: c.text, fontWeight: FontWeight.w700)),
                      if (isAnnual) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: c.gold.withAlpha(30), borderRadius: BorderRadius.circular(8)),
                          child: Text('ዓመታዊ በዓል', style: TextStyle(fontSize: 10, color: c.goldText, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ])),
                    Icon(Icons.chevron_right, color: c.muted, size: 20),
                  ]),
                  if (synaxarium != null) ...[
                    const SizedBox(height: 10),
                    Container(height: 0.5, color: c.border),
                    const SizedBox(height: 10),
                    Text(
                      synaxarium.snippet,
                      style: TextStyle(fontSize: 12, color: c.muted, height: 1.5),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ] else if (feast != null) ...[
                    const SizedBox(height: 8),
                    Text('📖 Tap to view details', style: TextStyle(fontSize: 11, color: c.muted, fontStyle: FontStyle.italic)),
                  ],
                ]),
              ),
            ));
          }),
        // ── Annual feasts list ──
        Builder(builder: (ctx) {
          final annualFeasts = getAnnualFeasts(_viewMonth);
          if (annualFeasts.isEmpty) return const SizedBox();
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Row(children: [
                Container(width: 3, height: 14, color: c.gold, margin: const EdgeInsets.only(right: 8)),
                Text('ዓመታዊ በዓላት - $monthAmharic', style: TextStyle(fontSize: 10, color: c.label, letterSpacing: 2, fontWeight: FontWeight.w700)),
              ]),
            ),
            ...annualFeasts.map((feast) => GestureDetector(
              onTap: () => setState(() => _selectedDay = feast.day),
              child: Container(
                margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: c.goldBg, borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.gold.withAlpha(80), width: 0.5),
                ),
                child: Row(children: [
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.gold, width: 0.5)),
                    child: Center(child: Text(feast.day.toString(), style: TextStyle(fontSize: 14, color: c.goldText, fontWeight: FontWeight.w800))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(feast.name, style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w600)),
                    Text('$monthAmharic ${feast.day}', style: TextStyle(fontSize: 11, color: c.muted)),
                  ])),
                  const Text('⭐', style: TextStyle(fontSize: 16)),
                ]),
              ),
            )),
          ]);
        }),
        const SizedBox(height: 20),
      ]),
    );
  }

  Widget _navArrow(IconData icon, VoidCallback onTap) => IconButton(
    onPressed: onTap,
    tooltip: icon == Icons.chevron_left ? 'Previous month' : 'Next month',
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    icon: Icon(icon, color: c.burgundy, size: 28),
  );

  void _convert() {
    setState(() {
      try {
        if (_convToEth) {
          final y = int.parse(_gregYearCtrl.text.trim()), m = int.parse(_gregMonthCtrl.text.trim()), d = int.parse(_gregDayCtrl.text.trim());
          final g = DateTime(y, m, d);
          // DateTime silently rolls Feb 30 over into March; reject instead.
          if (y < 1 || g.year != y || g.month != m || g.day != d) throw ArgumentError('Invalid Gregorian date');
          final eth = EthiopianCalendar.fromGregorian(g);
          _convResult = '✝  ${eth.monthName} ${eth.day}, ${eth.year}\n${eth.monthNameAmharic} ${eth.day}, ${eth.year}\n${eth.zemene}';
        } else {
          final greg = EthiopianCalendar.toGregorian(
            int.parse(_ethDayCtrl.text.trim()), int.parse(_ethMonthCtrl.text.trim()), int.parse(_ethYearCtrl.text.trim()));
          const months = ['January','February','March','April','May','June','July','August','September','October','November','December'];
          _convResult = '📅  ${months[greg.month - 1]} ${greg.day}, ${greg.year}';
        }
      } catch (e) { _convResult = '⚠  That date does not exist. Check the day and month.\nቀኑን እና ወሩን ያረጋግጡ።'; }
    });
  }

  Widget _buildConverterTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.border, width: 0.5)),
          child: Row(children: [
            Expanded(child: GestureDetector(
              onTap: () => setState(() => _convToEth = true),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: _convToEth ? c.gold : Colors.transparent, borderRadius: BorderRadius.circular(10)),
                child: Center(child: Text('Gregorian → Ethiopian', style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600,
                  color: _convToEth ? (AppColors(widget.isDark).onGold) : c.muted,
                ))),
              ),
            )),
            Expanded(child: GestureDetector(
              onTap: () => setState(() => _convToEth = false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: !_convToEth ? c.gold : Colors.transparent, borderRadius: BorderRadius.circular(10)),
                child: Center(child: Text('Ethiopian → Gregorian', style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600,
                  color: !_convToEth ? (AppColors(widget.isDark).onGold) : c.muted,
                ))),
              ),
            )),
          ]),
        ),
        const SizedBox(height: 20),
        if (_convToEth) ...[
          _convLabel('GREGORIAN DATE'), const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _field('Day', _gregDayCtrl)),
            const SizedBox(width: 8),
            Expanded(child: _field('Month', _gregMonthCtrl)),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: _field('Year', _gregYearCtrl)),
          ]),
        ] else ...[
          _convLabel('ETHIOPIAN DATE'), const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _field('Day', _ethDayCtrl)),
            const SizedBox(width: 8),
            Expanded(child: _field('Month (1-13)', _ethMonthCtrl)),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: _field('Year', _ethYearCtrl)),
          ]),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
            child: Wrap(spacing: 8, runSpacing: 6, children: List.generate(13, (i) =>
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(8), border: Border.all(color: c.gold.withAlpha(80))),
                child: Text('${i+1}. ${EthiopianCalendar.months[i]}', style: TextStyle(fontSize: 10, color: c.goldText)),
              )
            )),
          ),
        ],
        const SizedBox(height: 20),
        GestureDetector(
          onTap: _convert,
          child: Container(
            width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: c.gold.withAlpha(80), blurRadius: 12, offset: const Offset(0, 4))]),
            child: Center(child: Text('CONVERT ✦', style: TextStyle(fontSize: 13,
                color: AppColors(widget.isDark).onGold, letterSpacing: 3, fontWeight: FontWeight.w800))),
          ),
        ),
        if (_convResult.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity, padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.gold, width: 1), boxShadow: [BoxShadow(color: c.gold.withAlpha(40), blurRadius: 16)]),
            child: Column(children: [
              Text('RESULT', style: TextStyle(fontSize: 9, color: c.label, letterSpacing: 3)),
              const SizedBox(height: 10),
              Text(_convResult, textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: c.text, fontWeight: FontWeight.w600, height: 1.6)),
            ]),
          ),
        ],
        const SizedBox(height: 24),
      ]),
    );
  }

  Widget _convLabel(String t) => Text(t, style: TextStyle(fontSize: 9, color: c.label, letterSpacing: 3, fontWeight: FontWeight.w700));

  Widget _field(String hint, TextEditingController ctrl) => TextField(
    controller: ctrl, keyboardType: TextInputType.number,
    style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w500),
    decoration: InputDecoration(
      hintText: hint, hintStyle: TextStyle(fontSize: 11, color: c.muted),
      filled: true, fillColor: c.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border, width: 0.5)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border, width: 0.5)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.gold, width: 1.5)),
    ),
  );
}
