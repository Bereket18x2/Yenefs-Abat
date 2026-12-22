import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

class ConfessionHistoryScreen extends StatefulWidget {
  final bool isDark;
  const ConfessionHistoryScreen({super.key, required this.isDark});
  @override
  State<ConfessionHistoryScreen> createState() => _ConfessionHistoryScreenState();
}

class _ConfessionHistoryScreenState extends State<ConfessionHistoryScreen> {
  List<Map<String, dynamic>> _history = [];

  @override
  void initState() { super.initState(); _loadHistory(); }

  Future<void> _loadHistory() async {
    final prefs = await AccountPreferences.load();
    final raw = prefs.getString('confession_history') ?? '[]';
    final list = jsonDecode(raw) as List;
    setState(() => _history = list.map((e) => Map<String, dynamic>.from(e)).toList());
  }

  Future<void> _deleteEntry(int index) async {
    setState(() => _history.removeAt(index));
    final prefs = await AccountPreferences.load();
    await prefs.setString('confession_history', jsonEncode(_history));
  }

  String _formatDate(String isoStr) {
    final d = DateTime.parse(isoStr);
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[d.month-1]} ${d.day}, ${d.year}  ${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}';
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(children: [
          // Header
          Container(
            color: c.hero,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Row(children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Icon(Icons.arrow_back_ios, color: c.gold, size: 20),
              ),
              const SizedBox(width: 12),
              Container(width: 4, height: 20, color: c.terracotta, margin: const EdgeInsets.only(right: 10)),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('SAVED CONFESSIONS', style: TextStyle(fontSize: 16, color: c.text, letterSpacing: 2, fontWeight: FontWeight.w800)),
                Text('የተቀመጡ ኑዛዜዎች', style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic)),
              ]),
            ]),
          ),
          Divider(color: c.border, height: 0.5),
          // List
          Expanded(
            child: _history.isEmpty
                ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('📿', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 16),
                    Text('No saved confessions yet', style: TextStyle(fontSize: 15, color: c.muted, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text('Tap Save on the confession guide to save here', style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic)),
                  ]))
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _history.length,
                    itemBuilder: (context, i) {
                      final entry = _history[i];
                      final date = _formatDate(entry['date'] as String);
                      final sinsList = (entry['sins'] as List).map((s) => Map<String, String>.from(s)).toList();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: c.card, borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: c.border, width: 0.5),
                          boxShadow: [BoxShadow(color: Colors.black.withAlpha(8), blurRadius: 6, offset: const Offset(0, 2))],
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          // Date header
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
                            child: Row(children: [
                              Icon(Icons.calendar_today_outlined, color: c.gold, size: 14),
                              const SizedBox(width: 8),
                              Expanded(child: Text(date, style: TextStyle(fontSize: 13, color: c.gold, fontWeight: FontWeight.w700))),
                              Text('${sinsList.length} sin${sinsList.length == 1 ? '' : 's'}',
                                  style: TextStyle(fontSize: 11, color: c.muted)),
                              const SizedBox(width: 10),
                              GestureDetector(
                                onTap: () => showDialog(context: context, builder: (ctx) => AlertDialog(
                                  backgroundColor: c.card,
                                  title: Text('Delete Entry', style: TextStyle(color: c.text)),
                                  content: Text('Delete this saved confession?', style: TextStyle(color: c.muted)),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: c.muted))),
                                    TextButton(onPressed: () { Navigator.pop(ctx); _deleteEntry(i); }, child: Text('Delete', style: TextStyle(color: c.red))),
                                  ],
                                )),
                                child: Icon(Icons.delete_outline, color: c.muted, size: 18),
                              ),
                            ]),
                          ),
                          Divider(color: c.border, height: 0.5, indent: 16, endIndent: 16),
                          // Sins list
                          ...sinsList.asMap().entries.map((entry) {
                            final sin = entry.value;
                            final isLast = entry.key == sinsList.length - 1;
                            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Padding(
                                padding: EdgeInsets.fromLTRB(16, 10, 16, (sin['note'] as String).isNotEmpty ? 4 : 10),
                                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Container(
                                    width: 6, height: 6, margin: const EdgeInsets.only(top: 6, right: 10),
                                    decoration: BoxDecoration(color: c.gold, shape: BoxShape.circle),
                                  ),
                                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(sin['amharic']!, style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w600)),
                                    Text(sin['english']!, style: TextStyle(fontSize: 11, color: c.muted)),
                                  ])),
                                ]),
                              ),
                              if ((sin['note'] as String).isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(32, 0, 16, 10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(color: c.strip, borderRadius: BorderRadius.circular(8)),
                                    child: Text(sin['note'] as String, style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic)),
                                  ),
                                ),
                              if (!isLast) Divider(color: c.border, height: 0.5, indent: 16, endIndent: 16),
                            ]);
                          }),
                          const SizedBox(height: 4),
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
