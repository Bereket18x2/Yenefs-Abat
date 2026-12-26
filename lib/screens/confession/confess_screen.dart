import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// CONFESS SCREEN
// ═══════════════════════════════════════════════

class ConfessScreen extends StatefulWidget {
  final bool isDark;
  const ConfessScreen({super.key, required this.isDark});
  @override
  State<ConfessScreen> createState() => _ConfessScreenState();
}

class _ConfessScreenState extends State<ConfessScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  // Keyed by Sin.number (the entry number in the source list), so saved
  // checks and notes stay attached to the right sin.
  final Map<int, bool> _checked = {};
  final Map<int, TextEditingController> _notes = {};
  bool _saved = false;
  DateTime? _savedAt;
  // History: list of saved confession snapshots
  List<Map<String, dynamic>> _history = [];

  static String _checkKey(int n) => 'sin_v2_$n';
  static String _noteKey(int n) => 'sin_v2_note_$n';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadData();
  }

  final Map<int, Timer> _noteTimers = {};

  @override
  void dispose() {
    // Flush pending note saves so nothing typed is lost on navigation.
    for (final e in _noteTimers.entries) {
      e.value.cancel();
      _writeNote(e.key, _notes[e.key]?.text ?? '');
    }
    for (final c in _notes.values) { c.dispose(); }
    _tabCtrl.dispose();
    super.dispose();
  }

  /// Drafts made with the pre-Phase-2 list were saved by list position
  /// (`sin_<index>`, `sin_note_<index>`). Those positions do not correspond to
  /// the new list, so rather than guess a mapping, any such draft is kept
  /// verbatim — with its original names — as a saved confession in History,
  /// and the old keys are then removed.
  Future<void> _preserveLegacyDraft(ProtectedStore prefs) async {
    final legacy = <Map<String, String>>[];
    var anyKey = false;
    for (var i = 0; i < legacySins.length; i++) {
      final checked = prefs.getBool('sin_$i');
      final note = prefs.getString('sin_note_$i');
      if (checked != null || note != null) anyKey = true;
      if (checked == true || (note != null && note.trim().isNotEmpty)) {
        legacy.add({'amharic': legacySins[i].amharic, 'english': legacySins[i].english, 'note': note ?? ''});
      }
    }
    if (!anyKey) return;
    if (legacy.isNotEmpty) {
      final history = jsonDecode(prefs.getString('confession_history') ?? '[]') as List;
      history.insert(0, {
        'date': (prefs.getString('confession_saved_at') ?? DateTime.now().toIso8601String()),
        'sins': legacy,
        'legacyList': true,
      });
      await prefs.setString('confession_history', jsonEncode(history));
    }
    // Only after the history write succeeded.
    for (var i = 0; i < legacySins.length; i++) {
      await prefs.remove('sin_$i');
      await prefs.remove('sin_note_$i');
    }
  }

  Future<void> _loadData() async {
    final prefs = await ProtectedStore.load();
    await _preserveLegacyDraft(prefs);
    final savedAtStr = prefs.getString('confession_saved_at');
    final historyRaw = prefs.getString('confession_history');
    if (!mounted) return;
    setState(() {
      for (final sin in sins) {
        _checked[sin.number] = prefs.getBool(_checkKey(sin.number)) ?? false;
        _notes[sin.number] = TextEditingController(text: prefs.getString(_noteKey(sin.number)) ?? '');
      }
      _saved = prefs.getBool('confession_saved') ?? false;
      if (savedAtStr != null) _savedAt = DateTime.tryParse(savedAtStr);
      if (historyRaw != null) {
        _history = List<Map<String, dynamic>>.from(jsonDecode(historyRaw));
      }
    });
  }

  Future<void> _saveCheck(int n, bool val) async {
    final prefs = await ProtectedStore.load();
    await prefs.setBool(_checkKey(n), val);
    setState(() => _checked[n] = val);
  }

  // Notes are encrypted through the platform keystore; debounce so we
  // write once per pause in typing instead of on every keystroke.
  void _saveNote(int n, String val) {
    _noteTimers[n]?.cancel();
    _noteTimers[n] = Timer(const Duration(milliseconds: 600), () {
      _noteTimers.remove(n);
      _writeNote(n, val);
    });
  }

  /// Explicit save from the note's Done button: write now.
  Future<void> _saveNoteNow(int n) async {
    _noteTimers.remove(n)?.cancel();
    await _writeNote(n, _notes[n]?.text ?? '');
  }

  Future<void> _writeNote(int n, String val) async {
    final prefs = await ProtectedStore.load();
    await prefs.setString(_noteKey(n), val);
  }

  Map<String, Object> _snapshotEntry(Sin sin) => {
    'number': sin.number,
    'amharic': sin.amharic,
    'english': sin.english,
    'note': _notes[sin.number]?.text ?? '',
  };

  Future<void> _saveAll() async {
    final prefs = await ProtectedStore.load();
    for (final sin in sins) {
      await prefs.setBool(_checkKey(sin.number), _checked[sin.number] ?? false);
      await prefs.setString(_noteKey(sin.number), _notes[sin.number]?.text ?? '');
    }
    final now = DateTime.now();
    await prefs.setBool('confession_saved', true);
    await prefs.setString('confession_saved_at', now.toIso8601String());
    // Save snapshot to history
    final checkedSins = [for (final sin in sins) if (_checked[sin.number] == true) _snapshotEntry(sin)];
    if (checkedSins.isNotEmpty) {
      final historyRaw = prefs.getString('confession_history') ?? '[]';
      final history = jsonDecode(historyRaw) as List;
      history.insert(0, {
        'date': now.toIso8601String(),
        'sins': checkedSins,
      });
      // Keep only last 50 saves
      if (history.length > 50) history.removeRange(50, history.length);
      await prefs.setString('confession_history', jsonEncode(history));
    }
    setState(() { _saved = true; _savedAt = now; });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('✝  Saved. You can add more sins anytime.',
          style: TextStyle(color: AppColors(widget.isDark).text)),
      backgroundColor: AppColors(widget.isDark).card,
      duration: const Duration(seconds: 2),
    ));
  }

  Future<void> _markConfessedAndClear() async {
    final prefs = await ProtectedStore.load();
    // Save final snapshot to history before clearing
    final now = DateTime.now();
    final snapshot = <String, dynamic>{
      'date': now.toIso8601String(),
      'savedAt': now.toIso8601String(),
      'confessedAt': now.toIso8601String(),
      'sins': [for (final sin in sins) {..._snapshotEntry(sin), 'checked': _checked[sin.number] ?? false}],
    };
    _history.insert(0, snapshot);
    await prefs.setString('confession_history', jsonEncode(_history));

    for (final sin in sins) {
      await prefs.setBool(_checkKey(sin.number), false);
      await prefs.setString(_noteKey(sin.number), '');
      _notes[sin.number]?.clear();
    }
    await prefs.setBool('confession_saved', false);
    await prefs.remove('confession_saved_at');
    await prefs.setString('last_confession', now.toIso8601String());
    setState(() {
      for (final sin in sins) {
        _checked[sin.number] = false;
      }
      _saved = false; _savedAt = null;
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('✝  Confession recorded. God bless you.',
          style: TextStyle(color: AppColors(widget.isDark).text)),
      backgroundColor: AppColors(widget.isDark).card,
      duration: const Duration(seconds: 3),
    ));
  }

  Future<void> _clearAll() async {
    final prefs = await ProtectedStore.load();
    for (final sin in sins) {
      await prefs.setBool(_checkKey(sin.number), false);
      await prefs.setString(_noteKey(sin.number), '');
      _notes[sin.number]?.clear();
    }
    await prefs.setBool('confession_saved', false);
    await prefs.remove('confession_saved_at');
    setState(() {
      for (final sin in sins) {
        _checked[sin.number] = false;
      }
      _saved = false; _savedAt = null;
    });
  }

  Widget _asteriskNote(AppColors c) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
    decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.gold.withAlpha(120), width: 0.7)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(sinsListTitle, style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text(sinsAsteriskNoteAm, style: TextStyle(fontSize: 12, color: c.text, height: 1.45)),
      const SizedBox(height: 4),
      Text(sinsAsteriskNoteEn, style: TextStyle(fontSize: 11.5, color: c.muted, height: 1.4)),
    ]),
  );

  String _formatDate(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[d.month-1]} ${d.day}, ${d.year} at ${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}';
  }

  // Sensitive: FLAG_SECURE on Android + app-switcher cover (see SensitiveScreen).
  @override
  Widget build(BuildContext context) =>
      SensitiveScreen(isDark: widget.isDark, child: Builder(builder: _buildContent));

  Widget _buildContent(BuildContext context) {
    final c = AppColors(widget.isDark);
    final checkedCount = _checked.values.where((v) => v).length;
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
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Semantics(header: true, child: Text('Confession', style: TextStyle(fontSize: 18, color: c.text, fontWeight: FontWeight.w800))),
                  Text('ኑዛዜ ዝግጅት · Prepare your heart', style: TextStyle(fontSize: 12.5, color: c.muted)),
                ])),
              ]),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => ConfessionGuideScreen(isDark: widget.isDark))),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(gradient: LinearGradient(colors: [c.gold.withAlpha(70), c.goldBg]), borderRadius: BorderRadius.circular(14), border: Border.all(color: c.gold, width: 1)),
                  child: Row(children: [
                    Icon(Icons.menu_book_rounded, color: c.gold, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Why We Confess', style: TextStyle(fontSize: 15, color: c.goldText, fontWeight: FontWeight.w900)),
                      Text('ስለ ንስሐ — Learn the meaning & verses', style: TextStyle(fontSize: 11, color: c.muted)),
                    ])),
                    Icon(Icons.chevron_right, color: c.gold, size: 20),
                  ]),
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => ConfessionHistoryScreen(isDark: widget.isDark))),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.gold, width: 0.5)),
                    child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.history, color: c.gold, size: 14),
                      const SizedBox(width: 4),
                      Text('History', style: TextStyle(fontSize: 12, color: c.goldText, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                )),
                const SizedBox(width: 10),
                Expanded(child: GestureDetector(
                  onTap: () => showDialog(context: context, builder: (ctx) => AlertDialog(
                    backgroundColor: c.card,
                    title: Text('Clear All', style: TextStyle(color: c.text)),
                    content: Text('Clear all checked sins and notes?', style: TextStyle(color: c.muted)),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: c.muted))),
                      TextButton(onPressed: () { Navigator.pop(ctx); _clearAll(); }, child: Text('Clear', style: TextStyle(color: c.red))),
                    ],
                  )),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: c.strip, borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.delete_outline, color: c.muted, size: 14),
                      const SizedBox(width: 4),
                      Text('Clear All', style: TextStyle(fontSize: 12, color: c.muted, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                )),
              ]),
              const SizedBox(height: 10),
              Text('ኑዛዜ ዝርዝር — Review before confessing', style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic)),
              const SizedBox(height: 10),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.gold, width: 0.5)),
                  child: Text('$checkedCount of ${sins.length} checked', style: TextStyle(fontSize: 12, color: c.goldText, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 8),
                if (_saved && _savedAt != null)
                  Expanded(child: Text('Saved ${_formatDate(_savedAt!)}',
                      style: TextStyle(fontSize: 10, color: c.muted, fontStyle: FontStyle.italic))),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: GestureDetector(
                  onTap: _saveAll,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.gold, width: 0.5)),
                    child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.save_outlined, color: c.gold, size: 16),
                      const SizedBox(width: 6),
                      Text('Save', style: TextStyle(fontSize: 13, color: c.goldText, fontWeight: FontWeight.w700)),
                    ])),
                  ),
                )),
                const SizedBox(width: 10),
                Expanded(child: GestureDetector(
                  onTap: () => showDialog(context: context, builder: (ctx) => AlertDialog(
                    backgroundColor: c.card,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    title: Text('I Have Confessed', style: TextStyle(color: c.goldText, fontWeight: FontWeight.w700)),
                    content: Text('This will record your confession and clear all saved sins. Are you sure?', style: TextStyle(color: c.muted, fontSize: 13)),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: c.muted))),
                      GestureDetector(
                        onTap: () { Navigator.pop(ctx); _markConfessedAndClear(); },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(8)),
                          child: Text('Yes, Confessed', style: TextStyle(color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  )),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(10)),
                    child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.church_outlined, color: AppColors(widget.isDark).onGold, size: 16),
                      const SizedBox(width: 6),
                      Flexible(child: Text('Confessed ✝', maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700))),
                    ])),
                  ),
                )),
              ]),
            ]),
          ),
          Divider(color: c.border, height: 0.5),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              // Item 0 explains the asterisk, exactly as in the source list.
              itemCount: sins.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) return _asteriskNote(c);
                final sin = sins[i - 1];
                final isChecked = _checked[sin.number] ?? false;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: isChecked ? c.goldBg : c.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isChecked ? c.gold : c.border, width: isChecked ? 1 : 0.5),
                    boxShadow: [BoxShadow(color: Colors.black.withAlpha(8), blurRadius: 6, offset: const Offset(0, 2))],
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SizedBox(
                          width: 26,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text('${sin.number}', style: TextStyle(fontSize: 12, color: c.goldText, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(sin.indirect ? '${sin.amharic} *' : sin.amharic,
                              style: TextStyle(fontSize: 15, color: c.text, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(sin.english, style: TextStyle(fontSize: 12, color: c.muted)),
                          const SizedBox(height: 6),
                          Semantics(
                            label: 'Bible reference: ${sin.referenceEn}',
                            child: ExcludeSemantics(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Padding(padding: const EdgeInsets.only(top: 2), child: Icon(Icons.menu_book_outlined, size: 13, color: c.gold)),
                              const SizedBox(width: 6),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(sin.referenceAm, style: TextStyle(fontSize: 12, color: c.goldText, height: 1.35)),
                                Text(sin.referenceEn, style: TextStyle(fontSize: 11.5, color: c.muted, height: 1.35)),
                              ])),
                            ])),
                          ),
                        ])),
                        Transform.scale(
                          scale: 1.2,
                          child: Checkbox(
                            value: isChecked,
                            onChanged: (v) => _saveCheck(sin.number, v ?? false),
                            activeColor: c.gold,
                            checkColor: AppColors(widget.isDark).onGold,
                            side: BorderSide(color: c.muted, width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          ),
                        ),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: SinNoteEditor(
                        key: ValueKey('note-${sin.number}'),
                        controller: _notes[sin.number] ?? TextEditingController(),
                        isDark: widget.isDark,
                        onChanged: (v) => _saveNote(sin.number, v),
                        onSave: () => _saveNoteNow(sin.number),
                      ),
                    ),
                  ]),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}


/// Personal note for one sin. Return inserts a new line (Amharic and
/// English notes can span several lines); a clear Done/Save button saves
/// immediately and closes the keyboard. Typing still autosaves (debounced)
/// and the screen flushes pending saves when it closes.
class SinNoteEditor extends StatefulWidget {
  final TextEditingController controller;
  final bool isDark;
  final ValueChanged<String> onChanged;
  final Future<void> Function() onSave;
  const SinNoteEditor({super.key, required this.controller, required this.isDark, required this.onChanged, required this.onSave});
  @override
  State<SinNoteEditor> createState() => _SinNoteEditorState();
}

class _SinNoteEditorState extends State<SinNoteEditor> {
  final FocusNode _focus = FocusNode();
  bool _justSaved = false;
  Timer? _savedTimer;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() { if (mounted) setState(() {}); });
  }

  @override
  void dispose() {
    _savedTimer?.cancel();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    await widget.onSave();
    if (!mounted) return;
    _focus.unfocus();
    setState(() => _justSaved = true);
    _savedTimer?.cancel();
    _savedTimer = Timer(const Duration(seconds: 2), () { if (mounted) setState(() => _justSaved = false); });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    final editing = _focus.hasFocus;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        controller: widget.controller,
        focusNode: _focus,
        onChanged: (v) { widget.onChanged(v); if (_justSaved) setState(() => _justSaved = false); },
        keyboardType: TextInputType.multiline,
        textInputAction: TextInputAction.newline,
        minLines: 2,
        maxLines: 6,
        style: TextStyle(fontSize: 13, color: c.text, height: 1.4),
        decoration: InputDecoration(
          hintText: 'Add personal notes here... · የግል ማስታወሻ',
          hintStyle: TextStyle(fontSize: 11.5, color: c.muted),
          filled: true, fillColor: c.bg,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border, width: 0.5)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border, width: 0.5)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.gold, width: 1.5)),
        ),
      ),
      if (editing || _justSaved)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(children: [
            Expanded(child: Text(
              _justSaved ? '✓ Saved · ተቀምጧል' : 'Return adds a new line',
              style: TextStyle(fontSize: 11, color: _justSaved ? c.teal : c.muted),
            )),
            if (editing)
              FilledButton.icon(
                onPressed: _done,
                icon: Icon(Icons.check_rounded, size: 18, color: c.onPrimary),
                label: Text('Done · Save', style: TextStyle(color: c.onPrimary, fontWeight: FontWeight.w700, fontSize: 13)),
                style: FilledButton.styleFrom(
                  backgroundColor: c.primary,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
          ]),
        ),
    ]);
  }
}
