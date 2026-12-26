import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// PENANCE SCREEN
// ═══════════════════════════════════════════════

class PenanceScreen extends StatefulWidget {
  final bool isDark;
  const PenanceScreen({super.key, required this.isDark});
  @override
  State<PenanceScreen> createState() => _PenanceScreenState();
}

class _PenanceScreenState extends State<PenanceScreen> {
  List<PenanceItem> _items = [];

  @override
  void initState() { super.initState(); _loadData(); }

  Future<void> _loadData() async {
    final prefs = await ProtectedStore.load();
    final raw = prefs.getString('penance_items');
    if (raw != null) {
      final list = jsonDecode(raw) as List;
      final hadMissingId = list.any((e) => (e as Map)['id'] == null);
      setState(() => _items = list.map((e) => PenanceItem.fromJson(e)).toList());
      // Items saved before the 'id' field existed get a freshly-generated
      // one in PenanceItem.fromJson — persist it now so it's stable from
      // here on, instead of regenerating on every future launch.
      if (hadMissingId) await _saveData();
      // Repeating reminders can't carry an end date: stop ended ones now.
      unawaited(pruneEndedPenanceReminders(_items));
    }
  }

  Future<void> _saveData() async {
    final prefs = await ProtectedStore.load();
    await prefs.setString('penance_items', jsonEncode(_items.map((e) => e.toJson()).toList()));
  }

  void _addPenance() {
    final c = AppColors(widget.isDark);
    PenanceType? selected;
    final countCtrl = TextEditingController();
    String frequency = 'Daily';
    bool reminderOn = false;
    TimeOfDay reminderTime = const TimeOfDay(hour: 6, minute: 0);
    DateTime? startDate, endDate;
    String? scheduleError;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: c.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Add Penance', style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 16)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Type of Penance', style: TextStyle(color: c.muted, fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.border)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<PenanceType>(
                    value: selected, isExpanded: true,
                    hint: Text('Select penance type', style: TextStyle(color: c.muted, fontSize: 13)),
                    dropdownColor: c.card,
                    items: penanceTypes.map((p) => DropdownMenuItem(
                      value: p,
                      child: Row(children: [
                        Text(p.icon, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p.name, style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w600)),
                          Text(p.amharic, style: TextStyle(color: c.muted, fontSize: 11)),
                        ])),
                      ]),
                    )).toList(),
                    onChanged: (v) => setLocal(() => selected = v),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('How many times ordered?', style: TextStyle(color: c.muted, fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: countCtrl, keyboardType: TextInputType.number,
                style: TextStyle(color: c.text),
                decoration: InputDecoration(
                  hintText: 'e.g. 100', hintStyle: TextStyle(color: c.muted),
                  filled: true, fillColor: c.bg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.gold, width: 1.5)),
                ),
              ),
              const SizedBox(height: 16),
              Text('How often?', style: TextStyle(color: c.muted, fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: ['Daily', 'Weekly', 'Once total'].map((f) =>
                GestureDetector(
                  onTap: () => setLocal(() => frequency = f),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: frequency == f ? c.gold : c.strip,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(f, style: TextStyle(
                      color: frequency == f ? (AppColors(widget.isDark).onGold) : c.muted,
                      fontSize: 12, fontWeight: FontWeight.w600,
                    )),
                  ),
                )
              ).toList()),
              if (frequency != 'Once total') ...[
                const SizedBox(height: 16),
                PenanceDateRangeFields(
                  isDark: widget.isDark,
                  start: startDate,
                  end: endDate,
                  error: scheduleError,
                  onChanged: (s, e) => setLocal(() { startDate = s; endDate = e; scheduleError = null; }),
                ),
              ],
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: Text(frequency == 'Weekly' && startDate != null ? 'Weekly reminder' : 'Daily reminder',
                    style: TextStyle(color: c.muted, fontSize: 12, fontWeight: FontWeight.w600))),
                Switch(value: reminderOn, onChanged: (v) => setLocal(() => reminderOn = v), activeThumbColor: c.gold),
              ]),
              if (reminderOn)
                GestureDetector(
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: ctx, initialTime: reminderTime, initialEntryMode: TimePickerEntryMode.dial,
                      builder: (context, child) => Theme(
                        data: Theme.of(context).copyWith(
                          timePickerTheme: TimePickerThemeData(
                            backgroundColor: c.card, hourMinuteColor: c.goldBg, hourMinuteTextColor: c.text,
                            dayPeriodColor: c.goldBg, dayPeriodTextColor: c.gold, dialBackgroundColor: c.strip,
                            dialHandColor: c.gold, dialTextColor: c.text, entryModeIconColor: c.gold,
                            confirmButtonStyle: ButtonStyle(foregroundColor: WidgetStateProperty.all(c.gold)),
                            cancelButtonStyle: ButtonStyle(foregroundColor: WidgetStateProperty.all(c.muted)),
                          ),
                          colorScheme: ColorScheme.dark(primary: c.gold, onPrimary: AppColors(widget.isDark).onGold, surface: c.card, onSurface: c.text),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) setLocal(() => reminderTime = picked);
                  },
                  child: Container(
                    width: double.infinity, margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                    decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.border)),
                    child: Row(children: [
                      Icon(Icons.access_time, color: c.gold, size: 18),
                      const SizedBox(width: 10),
                      Text('${reminderTime.hour.toString().padLeft(2, '0')}:${reminderTime.minute.toString().padLeft(2, '0')}',
                          style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: c.muted))),
            GestureDetector(
              onTap: () {
                if (selected == null || countCtrl.text.isEmpty) return;
                final count = int.tryParse(countCtrl.text) ?? 0;
                if (count <= 0) return;
                final useDates = frequency != 'Once total';
                final err = validatePenanceSchedule(
                  frequency: frequency,
                  start: useDates ? startDate : null,
                  end: useDates ? endDate : null,
                  today: DateTime.now(),
                );
                if (err != null) { setLocal(() => scheduleError = err); return; }
                final newItem = PenanceItem(
                  type: selected!.name, amharic: selected!.amharic,
                  icon: selected!.icon, totalCount: count,
                  completedCount: 0, frequency: frequency,
                  reminderEnabled: reminderOn,
                  reminderHour: reminderOn ? reminderTime.hour : null,
                  reminderMinute: reminderOn ? reminderTime.minute : null,
                  startDate: useDates ? startDate : null,
                  endDate: useDates ? endDate : null,
                );
                setState(() => _items.add(newItem));
                _saveData();
                if (reminderOn) {
                  ensureRemindersAllowed(context).then((allowed) async { if (allowed) await schedulePenanceReminder(newItem); });
                }
                Navigator.pop(ctx);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(8)),
                child: Text('Add', style: TextStyle(color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _incrementPenance(int index) {
    setState(() {
      final item = _items[index];
      if (item.completedCount < item.totalCount) {
        item.completedCount++;
        if (item.completedCount >= item.totalCount) {
          item.finished = true;
          // Completed: stop its reminder (previously it kept firing).
          if (item.reminderEnabled) unawaited(cancelPenanceReminder(item.id));
          _showFinishedDialog(item);
        }
      }
    });
    _saveData();
  }

  Future<void> _editSchedule(int index) async {
    final c = AppColors(widget.isDark);
    final item = _items[index];
    DateTime? start = item.startDate, end = item.endDate;
    String? error;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setLocal) => AlertDialog(
        title: Text('Penance dates · ቀናት', style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 16)),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${item.type} — ${item.amharic} · ${item.frequency}', style: TextStyle(color: c.muted, fontSize: 13)),
          const SizedBox(height: 12),
          PenanceDateRangeFields(
            isDark: widget.isDark, start: start, end: end, error: error,
            onChanged: (s, e) => setLocal(() { start = s; end = e; error = null; }),
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: c.muted))),
          FilledButton(
            onPressed: () {
              final err = validatePenanceSchedule(frequency: item.frequency, start: start, end: end, today: DateTime.now(), isNewItem: false);
              if (err != null) { setLocal(() => error = err); return; }
              Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      )),
    );
    if (saved != true || !mounted) return;
    setState(() { item.startDate = start; item.endDate = end; });
    await _saveData();
    if (item.reminderEnabled) await schedulePenanceReminder(item);
  }

  String _scheduleSummary(PenanceItem item) {
    final s = item.startDate!, e = item.endDate!;
    String g(DateTime d) => '${englishMonthsShort[d.month - 1]} ${d.day}';
    String et(DateTime d) { final x = EthiopianCalendar.fromGregorian(d); return '${x.monthNameAmharic} ${x.day}'; }
    final today = DateTime.now();
    final days = penanceRangeDays(s, e);
    final String status;
    switch (item.statusOn(today)) {
      case PenanceScheduleStatus.notStarted:
        final wait = penanceRangeDays(today, s) - 1;
        status = 'Starts in $wait day${wait == 1 ? '' : 's'}';
      case PenanceScheduleStatus.ended:
        status = 'Ended · አብቅቷል';
      case PenanceScheduleStatus.active:
        final n = penanceRangeDays(s, today);
        status = item.isWeekly
            ? 'Week ${((n - 1) ~/ 7) + 1} of ${(days + 6) ~/ 7}'
            : 'Day $n of $days';
    }
    return '${g(s)} – ${g(e)}, ${e.year} · ${et(s)} – ${et(e)}\n$status';
  }

  void _showFinishedDialog(PenanceItem item) {
    final c = AppColors(widget.isDark);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('🎉 Penance Complete!', style: TextStyle(color: c.goldText, fontWeight: FontWeight.w700, fontSize: 18), textAlign: TextAlign.center),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(item.icon, style: const TextStyle(fontSize: 48), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text('You have completed your penance of:', style: TextStyle(color: c.muted, fontSize: 13), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text('${item.type}\n${item.amharic}', style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 15), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.gold, width: 0.5)),
            child: Text('Go to your priest and tell him you have completed your penance.\n\nወደ አባ ሂደህ ፍቃደ እግዚአብሔርን ተቀበል።',
                style: TextStyle(color: c.text, fontSize: 13, height: 1.6), textAlign: TextAlign.center),
          ),
        ]),
        actions: [
          GestureDetector(
            onTap: () => Navigator.pop(ctx),
            child: Container(
              width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(10)),
              child: Text('Understood ✝', style: TextStyle(color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700, fontSize: 14), textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteItem(int index) async {
    final item = _items[index];
    final ok = await showConfirmDialog(context,
      isDark: widget.isDark,
      title: 'Remove this penance?',
      message: '${item.amharic} · ${item.completedCount}/${item.totalCount} done.\nIts progress and reminder will be removed.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!ok || !mounted) return;
    cancelPenanceReminder(_items[index].id);
    setState(() => _items.removeAt(index));
    _saveData();
  }

  void _showReminderDialog(int index) {
    final c = AppColors(widget.isDark);
    final item = _items[index];
    bool enabled = item.reminderEnabled;
    TimeOfDay time = TimeOfDay(hour: item.reminderHour ?? 6, minute: item.reminderMinute ?? 0);
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: c.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Reminder', style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 16)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${item.type} — ${item.amharic}', style: TextStyle(color: c.muted, fontSize: 13)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: Text('Daily reminder', style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600))),
              Switch(value: enabled, onChanged: (v) => setLocal(() => enabled = v), activeThumbColor: c.gold),
            ]),
            if (enabled) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () async {
                  final picked = await showTimePicker(
                    context: ctx, initialTime: time, initialEntryMode: TimePickerEntryMode.dial,
                    builder: (context, child) => Theme(
                      data: Theme.of(context).copyWith(
                        timePickerTheme: TimePickerThemeData(
                          backgroundColor: c.card, hourMinuteColor: c.goldBg, hourMinuteTextColor: c.text,
                          dayPeriodColor: c.goldBg, dayPeriodTextColor: c.gold, dialBackgroundColor: c.strip,
                          dialHandColor: c.gold, dialTextColor: c.text, entryModeIconColor: c.gold,
                          confirmButtonStyle: ButtonStyle(foregroundColor: WidgetStateProperty.all(c.gold)),
                          cancelButtonStyle: ButtonStyle(foregroundColor: WidgetStateProperty.all(c.muted)),
                        ),
                        colorScheme: ColorScheme.dark(primary: c.gold, onPrimary: AppColors(widget.isDark).onGold, surface: c.card, onSurface: c.text),
                      ),
                      child: child!,
                    ),
                  );
                  if (picked != null) setLocal(() => time = picked);
                },
                child: Container(
                  width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                  decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.border)),
                  child: Row(children: [
                    Icon(Icons.access_time, color: c.gold, size: 18),
                    const SizedBox(width: 10),
                    Text('${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                        style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ],
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: c.muted))),
            GestureDetector(
              onTap: () async {
                setState(() {
                  item.reminderEnabled = enabled;
                  item.reminderHour = enabled ? time.hour : null;
                  item.reminderMinute = enabled ? time.minute : null;
                });
                await _saveData();
                if (enabled) {
                  if (mounted && await ensureRemindersAllowed(context)) await schedulePenanceReminder(item);
                } else {
                  await cancelPenanceReminder(item.id);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(8)),
                child: Text('Save', style: TextStyle(color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Sensitive: FLAG_SECURE on Android + app-switcher cover (see SensitiveScreen).
  @override
  Widget build(BuildContext context) =>
      SensitiveScreen(isDark: widget.isDark, child: Builder(builder: _buildContent));

  Widget _buildContent(BuildContext context) {
    final c = AppColors(widget.isDark);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(children: [
          Container(
            color: c.hero, padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const DiamondKnot(size: 9),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Semantics(header: true, child: Text('Penance', style: TextStyle(fontSize: 18, color: c.text, fontWeight: FontWeight.w800))),
                  Text('የተሠጦት ቅኖና', style: TextStyle(fontSize: 12.5, color: c.muted)),
                ]),
                const Spacer(),
                GestureDetector(
                  onTap: _addPenance,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.gold, width: 0.5)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.add, color: c.gold, size: 16),
                      const SizedBox(width: 4),
                      Text('Add', style: TextStyle(fontSize: 12, color: c.goldText, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ]),
            ]),
          ),
          ManuscriptBand(isDark: widget.isDark),
          Expanded(
            child: _items.isEmpty
                ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('📜', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 16),
                    Text('No penance assigned yet', style: TextStyle(fontSize: 15, color: c.muted, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text('Tap + Add after visiting your priest', style: TextStyle(fontSize: 13, color: c.muted, fontStyle: FontStyle.italic)),
                  ]))
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _items.length,
                    itemBuilder: (context, i) {
                      final item = _items[i];
                      final progress = item.totalCount > 0 ? item.completedCount / item.totalCount : 0.0;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: item.finished ? c.goldBg : c.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: item.finished ? c.gold : c.border, width: item.finished ? 1.5 : 0.5),
                          boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Text(item.icon, style: const TextStyle(fontSize: 28)),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(item.type, style: TextStyle(fontSize: 15, color: c.text, fontWeight: FontWeight.w700)),
                                Text(item.amharic, style: TextStyle(fontSize: 12, color: c.muted)),
                                if (item.hasSchedule) ...[
                                  const SizedBox(height: 4),
                                  Text(_scheduleSummary(item), style: TextStyle(fontSize: 11.5, color: c.goldText, height: 1.35, fontWeight: FontWeight.w600)),
                                ],
                                const SizedBox(height: 4),
                                Wrap(crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 6, children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(color: c.strip, borderRadius: BorderRadius.circular(10)),
                                    child: Text(item.frequency, style: TextStyle(fontSize: 11, color: c.muted, fontWeight: FontWeight.w600)),
                                  ),
                                  const SizedBox(width: 8),
                                  if (item.finished)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                      decoration: BoxDecoration(color: c.green.withAlpha(30), borderRadius: BorderRadius.circular(10)),
                                      child: Text('✓ Complete', style: TextStyle(fontSize: 11, color: c.green, fontWeight: FontWeight.w700)),
                                    ),
                                  const SizedBox(width: 8),
                                  if (item.frequency != 'Once total' && !item.finished) ...[
                                    GestureDetector(
                                      onTap: () => _editSchedule(i),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: item.hasSchedule ? c.goldBg : c.strip,
                                          borderRadius: BorderRadius.circular(10),
                                          border: item.hasSchedule ? Border.all(color: c.gold, width: 0.5) : null,
                                        ),
                                        child: Semantics(
                                          button: true,
                                          label: item.hasSchedule ? 'Edit penance dates' : 'Set penance dates',
                                          child: Icon(Icons.date_range_outlined, color: item.hasSchedule ? c.gold : c.muted, size: 12),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  GestureDetector(
                                    onTap: () => _showReminderDialog(i),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: item.reminderEnabled ? c.goldBg : c.strip,
                                        borderRadius: BorderRadius.circular(10),
                                        border: item.reminderEnabled ? Border.all(color: c.gold, width: 0.5) : null,
                                      ),
                                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                                        Icon(reminderIcon(item.reminderEnabled),
                                            color: item.reminderEnabled ? c.gold : c.muted, size: 12),
                                        if (item.reminderEnabled) ...[
                                          const SizedBox(width: 4),
                                          Text(
                                            '${item.reminderHour!.toString().padLeft(2, '0')}:${item.reminderMinute!.toString().padLeft(2, '0')}',
                                            style: TextStyle(fontSize: 11, color: c.goldText, fontWeight: FontWeight.w600),
                                          ),
                                        ],
                                      ]),
                                    ),
                                  ),
                                ]),
                              ])),
                              GestureDetector(
                                onTap: () => _deleteItem(i),
                                child: Semantics(button: true, label: 'Remove penance', child: Padding(padding: const EdgeInsets.all(6), child: Icon(Icons.delete_outline, color: c.muted, size: 20))),
                              ),
                            ]),
                            const SizedBox(height: 14),
                            Row(children: [
                              Expanded(child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  backgroundColor: c.border,
                                  valueColor: AlwaysStoppedAnimation<Color>(item.finished ? c.green : c.gold),
                                  minHeight: 8,
                                ),
                              )),
                              const SizedBox(width: 12),
                              Text('${item.completedCount}/${item.totalCount}',
                                  style: TextStyle(fontSize: 13, color: c.goldText, fontWeight: FontWeight.w700)),
                            ]),
                            const SizedBox(height: 14),
                            if (!item.finished)
                              GestureDetector(
                                onTap: () => _incrementPenance(i),
                                child: Container(
                                  width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 11),
                                  decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(10)),
                                  child: Center(child: Text('+ Mark One Done',
                                      style: TextStyle(fontSize: 13, color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700))),
                                ),
                              )
                            else
                              Container(
                                width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 11),
                                decoration: BoxDecoration(color: c.green.withAlpha(30), borderRadius: BorderRadius.circular(10), border: Border.all(color: c.green, width: 0.5)),
                                child: Center(child: Text('✓ Go tell your priest you are done!',
                                    style: TextStyle(fontSize: 13, color: c.green, fontWeight: FontWeight.w700))),
                              ),
                          ]),
                        ),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}


/// Start/end date fields for a Daily/Weekly penance. Each field opens the
/// Material date picker (calendar, with its built-in switch to typed date
/// entry) and shows the Ethiopian date underneath, using the app's
/// Ethiopian calendar conversion.
class PenanceDateRangeFields extends StatelessWidget {
  final bool isDark;
  final DateTime? start;
  final DateTime? end;
  final String? error;
  final void Function(DateTime? start, DateTime? end) onChanged;
  const PenanceDateRangeFields({super.key, required this.isDark, required this.start, required this.end, required this.onChanged, this.error});

  static String _gregorian(DateTime d) => '${englishWeekdays[d.weekday - 1].substring(0, 3)}, ${englishMonthsShort[d.month - 1]} ${d.day}, ${d.year}';
  static String _ethiopian(DateTime d) {
    final e = EthiopianCalendar.fromGregorian(d);
    return '${e.monthNameAmharic} ${e.day}፣ ${e.year} ዓ.ም.';
  }

  Future<DateTime?> _pick(BuildContext context, DateTime? current, {DateTime? notBefore}) {
    final today = penanceDay(DateTime.now());
    return showDatePicker(
      context: context,
      initialDate: current ?? notBefore ?? today,
      firstDate: DateTime(today.year - 5),
      lastDate: DateTime(today.year + 6),
      initialEntryMode: DatePickerEntryMode.calendar, // pencil icon switches to typing
      helpText: 'Choose a date · ቀን ይምረጡ',
      fieldHintText: 'mm/dd/yyyy',
      errorFormatText: 'Enter a valid date',
      errorInvalidText: 'Date is out of range',
    );
  }

  Widget _field(BuildContext context, AppColors c, String label, DateTime? value, VoidCallback onTap) {
    return Expanded(child: Semantics(
      button: true,
      label: '$label date, ${value == null ? 'not set' : _gregorian(value)}',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: value != null ? c.gold : c.border)),
          child: ExcludeSemantics(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(color: c.muted, fontSize: 11, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(value == null ? 'Choose…' : _gregorian(value),
                style: TextStyle(color: value == null ? c.goldText : c.text, fontSize: 12.5, fontWeight: FontWeight.w700)),
            if (value != null)
              Text(_ethiopian(value), style: TextStyle(color: c.muted, fontSize: 11.5)),
          ])),
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(isDark);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('Dates (optional) · ቀናት', style: TextStyle(color: c.muted, fontSize: 12, fontWeight: FontWeight.w600))),
        if (start != null || end != null)
          TextButton(
            onPressed: () => onChanged(null, null),
            style: TextButton.styleFrom(minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 8)),
            child: const Text('Clear', style: TextStyle(fontSize: 12)),
          ),
      ]),
      const SizedBox(height: 6),
      Row(children: [
        _field(context, c, 'Start · መጀመሪያ', start, () async {
          final d = await _pick(context, start);
          if (d != null) onChanged(penanceDay(d), end);
        }),
        const SizedBox(width: 8),
        _field(context, c, 'End · መጨረሻ', end, () async {
          final d = await _pick(context, end, notBefore: start);
          if (d != null) onChanged(start, penanceDay(d));
        }),
      ]),
      if (error != null) ...[
        const SizedBox(height: 6),
        Text(error!, style: TextStyle(color: c.red, fontSize: 12, height: 1.35)),
      ],
    ]);
  }
}
