import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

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
    final prefs = await ProtectedStore.load();
    final raw = prefs.getString('reflection_journal');
    if (raw != null) {
      final list = jsonDecode(raw) as List;
      _entries = list.map((e) => ReflectionJournalEntry.fromJson(e)).toList().reversed.toList();
    }
    if (mounted) setState(() => _loaded = true);
  }

  // Sensitive: FLAG_SECURE on Android + app-switcher cover (see SensitiveScreen).
  @override
  Widget build(BuildContext context) =>
      SensitiveScreen(isDark: widget.isDark, child: Builder(builder: _buildContent));

  Widget _buildContent(BuildContext context) {
    final c = AppColors(widget.isDark);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(child: Column(children: [
        Container(
          color: c.hero, padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Row(children: [
            GestureDetector(onTap: () => Navigator.pop(context), child: Icon(Icons.arrow_back_ios, color: c.gold, size: 20)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('REFLECTION JOURNAL', style: TextStyle(fontSize: 16, color: c.text, letterSpacing: 2, fontWeight: FontWeight.w800)),
              Text('የማሰላሰያ ማስታወሻ — private, only for you', style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic)),
            ]),
          ]),
        ),
        ManuscriptBand(isDark: widget.isDark),
        Expanded(
          child: !_loaded
              ? Center(child: CircularProgressIndicator(color: c.gold))
              : _entries.isEmpty
                  ? Center(child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Text('📔', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 16),
                        Text('Nothing here yet', style: TextStyle(fontSize: 15, color: c.muted, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Text('Entries appear when you leave a focus session early', style: TextStyle(fontSize: 13, color: c.muted, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
                      ]),
                    ))
                  : ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: _entries.length,
                      itemBuilder: (context, i) {
                        final e = _entries[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border, width: 0.5)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Text('${e.date.year}-${e.date.month.toString().padLeft(2, '0')}-${e.date.day.toString().padLeft(2, '0')}',
                                  style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 13)),
                              const Spacer(),
                              Text('${e.minutesCompleted}/${e.sessionMinutes} min', style: TextStyle(color: c.goldText, fontSize: 12, fontWeight: FontWeight.w600)),
                            ]),
                            const Divider(height: 20),
                            ...e.answers.map((a) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(a['prompt'] ?? '', style: TextStyle(color: c.muted, fontSize: 12, fontStyle: FontStyle.italic)),
                                    const SizedBox(height: 3),
                                    Text((a['answer']?.isEmpty ?? true) ? '(left blank)' : a['answer']!,
                                        style: TextStyle(color: c.text, fontSize: 13.5, height: 1.4)),
                                  ]),
                                )),
                          ]),
                        );
                      },
                    ),
        ),
      ])),
    );
  }
}
