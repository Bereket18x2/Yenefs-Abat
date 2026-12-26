import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

/// Private, unrestricted journal. Free-writing entries (any language,
/// multiline) can be created, edited and deleted; Focus Mode reflections
/// appear alongside them and can be deleted. Everything is stored in the
/// encrypted, per-account `reflection_journal` entry.
class ReflectionJournalScreen extends StatefulWidget {
  final bool isDark;
  const ReflectionJournalScreen({super.key, required this.isDark});
  @override
  State<ReflectionJournalScreen> createState() => _ReflectionJournalScreenState();
}

class _ReflectionJournalScreenState extends State<ReflectionJournalScreen> {
  List<ReflectionJournalEntry> _entries = [];
  bool _loaded = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final list = await loadReflectionJournal();
    // Newest first.
    list.sort((a, b) => b.date.compareTo(a.date));
    if (mounted) setState(() { _entries = list; _loaded = true; });
  }

  Future<void> _open([ReflectionJournalEntry? entry]) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => JournalEntryEditor(isDark: widget.isDark, entry: entry),
    ));
    if (changed == true) await _load();
  }

  Future<void> _delete(ReflectionJournalEntry e) async {
    final ok = await showConfirmDialog(context,
      isDark: widget.isDark,
      title: 'Delete this entry?',
      message: 'It will be removed from this phone and cannot be recovered.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await deleteReflectionJournalEntry(e.id);
    await _load();
  }

  static String _date(DateTime d) => ReflectionJournalScreenFormats.date(d);

  // Sensitive: FLAG_SECURE on Android + app-switcher cover (see SensitiveScreen).
  @override
  Widget build(BuildContext context) =>
      SensitiveScreen(isDark: widget.isDark, child: Builder(builder: _buildContent));

  Widget _buildContent(BuildContext context) {
    final c = AppColors(widget.isDark);
    return Scaffold(
      backgroundColor: c.bg,
      floatingActionButton: _loaded
          ? FloatingActionButton.extended(
              onPressed: () => _open(),
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('New entry · አዲስ', style: TextStyle(fontWeight: FontWeight.w700)),
            )
          : null,
      body: SafeArea(child: Column(children: [
        Container(
          color: c.hero, padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Row(children: [
            GestureDetector(onTap: () => Navigator.pop(context), child: Icon(Icons.arrow_back_ios, color: c.gold, size: 20)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('REFLECTION JOURNAL', style: TextStyle(fontSize: 16, color: c.text, letterSpacing: 2, fontWeight: FontWeight.w800)),
              Text('የማሰላሰያ ማስታወሻ — private, only for you', style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic)),
            ])),
          ]),
        ),
        ManuscriptBand(isDark: widget.isDark),
        Expanded(
          child: !_loaded
              ? Center(child: CircularProgressIndicator(color: c.gold))
              : _entries.isEmpty
                  ? EmptyState(
                      icon: Icons.edit_note_rounded,
                      isDark: widget.isDark,
                      title: 'Write freely',
                      subtitle: 'Your thoughts, prayers and reflections — in Amharic or English. Only you can read them.\nሐሳብዎን በነፃነት ይጻፉ።',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 96),
                      itemCount: _entries.length,
                      itemBuilder: (context, i) {
                        final e = _entries[i];
                        return e.isFreeWriting ? _freeCard(c, e) : _sessionCard(c, e);
                      },
                    ),
        ),
      ])),
    );
  }

  Widget _freeCard(AppColors c, ReflectionJournalEntry e) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: SectionCard(
      isDark: widget.isDark,
      onTap: () => _open(e),
      semanticLabel: 'Journal entry ${e.title.isNotEmpty ? e.title : ''}, ${_date(e.date)}. Opens to edit.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(_date(e.date), style: TextStyle(color: c.goldText, fontWeight: FontWeight.w700, fontSize: 12.5))),
          IconButton(
            tooltip: 'Delete entry',
            visualDensity: VisualDensity.compact,
            onPressed: () => _delete(e),
            icon: Icon(Icons.delete_outline, color: c.muted, size: 20),
          ),
        ]),
        if (e.title.isNotEmpty) ...[
          Text(e.title, style: TextStyle(color: c.text, fontWeight: FontWeight.w800, fontSize: 15.5)),
          const SizedBox(height: 4),
        ],
        Text(e.body.isEmpty ? '(empty)' : e.body, maxLines: 5, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: c.text, fontSize: 14, height: 1.5)),
      ]),
    ),
  );

  Widget _sessionCard(AppColors c, ReflectionJournalEntry e) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
    decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border, width: 0.5)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('${_date(e.date)} · Focus reflection',
            style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 13))),
        Text('${e.minutesCompleted}/${e.sessionMinutes} min', style: TextStyle(color: c.goldText, fontSize: 12, fontWeight: FontWeight.w600)),
        IconButton(
          tooltip: 'Delete entry',
          visualDensity: VisualDensity.compact,
          onPressed: () => _delete(e),
          icon: Icon(Icons.delete_outline, color: c.muted, size: 20),
        ),
      ]),
      const Divider(height: 12),
      ...e.answers.map((a) => Padding(
            padding: const EdgeInsets.only(bottom: 10, right: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a['prompt'] ?? '', style: TextStyle(color: c.muted, fontSize: 12, fontStyle: FontStyle.italic)),
              const SizedBox(height: 3),
              Text((a['answer']?.isEmpty ?? true) ? '(left blank)' : a['answer']!,
                  style: TextStyle(color: c.text, fontSize: 13.5, height: 1.4)),
            ]),
          )),
    ]),
  );
}

/// Full-screen editor for one free-writing entry. Returns true from the
/// route when something was saved or deleted.
class JournalEntryEditor extends StatefulWidget {
  final bool isDark;
  final ReflectionJournalEntry? entry;
  const JournalEntryEditor({super.key, required this.isDark, this.entry});
  @override
  State<JournalEntryEditor> createState() => _JournalEntryEditorState();
}

class _JournalEntryEditorState extends State<JournalEntryEditor> {
  late final TextEditingController _title = TextEditingController(text: widget.entry?.title ?? '');
  late final TextEditingController _body = TextEditingController(text: widget.entry?.body ?? '');
  ReflectionJournalEntry? _entry;
  bool _dirty = false;
  bool _saving = false;
  bool _changedAnything = false;

  @override
  void initState() {
    super.initState();
    _entry = widget.entry;
    _title.addListener(_markDirty);
    _body.addListener(_markDirty);
  }

  void _markDirty() { if (!_dirty && mounted) setState(() => _dirty = true); }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  bool get _isEmpty => _title.text.trim().isEmpty && _body.text.trim().isEmpty;

  Future<bool> _save({bool showToast = true}) async {
    if (_isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Write something first · መጀመሪያ ይጻፉ')));
      return false;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final base = _entry ?? ReflectionJournalEntry(date: now, sessionMinutes: 0, minutesCompleted: 0, answers: const []);
    final stored = await upsertReflectionJournalEntry(base.copyWith(title: _title.text.trim(), body: _body.text, updatedAt: now));
    if (!mounted) return true;
    setState(() { _entry = stored; _dirty = false; _saving = false; _changedAnything = true; });
    if (showToast) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(duration: Duration(seconds: 2), content: Text('Saved · ተቀምጧል')));
    }
    return true;
  }

  Future<void> _delete() async {
    final e = _entry;
    if (e == null) { Navigator.pop(context, _changedAnything); return; }
    final ok = await showConfirmDialog(context,
      isDark: widget.isDark,
      title: 'Delete this entry?',
      message: 'It will be removed from this phone and cannot be recovered.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await deleteReflectionJournalEntry(e.id);
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _handleBack() async {
    if (!_dirty || _isEmpty) { Navigator.pop(context, _changedAnything); return; }
    final c = AppColors(widget.isDark);
    final choice = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Save your changes?'),
      content: const Text('You have unsaved writing in this entry.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, 'discard'), child: Text('Discard', style: TextStyle(color: c.red))),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Keep editing', style: TextStyle(color: c.muted))),
        FilledButton(onPressed: () => Navigator.pop(ctx, 'save'), child: const Text('Save')),
      ],
    ));
    if (!mounted) return;
    if (choice == 'discard') Navigator.pop(context, _changedAnything);
    if (choice == 'save' && await _save(showToast: false) && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    return SensitiveScreen(
      isDark: widget.isDark,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) { if (!didPop) _handleBack(); },
        child: Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(child: Column(children: [
            Container(
              color: c.hero,
              padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
              child: Row(children: [
                IconButton(tooltip: 'Back', onPressed: _handleBack, icon: Icon(Icons.arrow_back_rounded, color: c.goldText)),
                Expanded(child: Text(_entry == null ? 'New entry · አዲስ ማስታወሻ' : 'Edit entry',
                    style: TextStyle(fontSize: 17, color: c.text, fontWeight: FontWeight.w800))),
                if (_entry != null)
                  IconButton(tooltip: 'Delete entry', onPressed: _delete, icon: Icon(Icons.delete_outline, color: c.muted)),
                FilledButton.icon(
                  onPressed: _saving ? null : () => _save(),
                  icon: _saving
                      ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: c.onPrimary))
                      : Icon(Icons.check_rounded, size: 18, color: c.onPrimary),
                  label: Text('Save', style: TextStyle(color: c.onPrimary, fontWeight: FontWeight.w700)),
                  style: FilledButton.styleFrom(backgroundColor: c.primary, minimumSize: const Size(0, 42)),
                ),
              ]),
            ),
            ManuscriptBand(isDark: widget.isDark, height: 10),
            Expanded(child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              children: [
                Text(_entry == null
                    ? ReflectionJournalScreenFormats.date(DateTime.now())
                    : ReflectionJournalScreenFormats.date(_entry!.date),
                    style: TextStyle(color: c.goldText, fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                TextField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  maxLines: 2,
                  minLines: 1,
                  style: TextStyle(color: c.text, fontSize: 19, fontWeight: FontWeight.w800, height: 1.35),
                  decoration: InputDecoration(
                    hintText: 'Title (optional) · ርዕስ',
                    hintStyle: TextStyle(color: c.muted, fontSize: 18, fontWeight: FontWeight.w600),
                    filled: false,
                    border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const SizedBox(height: 8),
                Container(height: 0.7, color: c.border),
                const SizedBox(height: 8),
                TextField(
                  controller: _body,
                  autofocus: _entry == null,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 12,
                  maxLines: null,
                  style: TextStyle(color: c.text, fontSize: 16, height: 1.6),
                  decoration: InputDecoration(
                    hintText: 'Write freely… · በነፃነት ይጻፉ…',
                    hintStyle: TextStyle(color: c.muted, fontSize: 15.5),
                    filled: false,
                    border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            )),
          ])),
        ),
      ),
    );
  }
}

/// Shared date formatting for the journal list and editor.
class ReflectionJournalScreenFormats {
  ReflectionJournalScreenFormats._();
  static String date(DateTime d) =>
      '${englishMonthsShort[d.month - 1]} ${d.day}, ${d.year} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
