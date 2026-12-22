
import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

class SaintStoryScreen extends StatelessWidget {
  final bool isDark;
  final String feastName;
  final String dateLabel;
  final bool isAnnual;
  final String? story;
  const SaintStoryScreen({
    super.key, required this.isDark, required this.feastName,
    required this.dateLabel, required this.isAnnual, this.story,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors(isDark);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(child: Column(children: [
        Container(
          color: c.hero, padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Row(children: [
            GestureDetector(onTap: () => Navigator.pop(context), child: Icon(Icons.arrow_back_ios, color: c.gold, size: 20)),
            const SizedBox(width: 12),
            Container(width: 4, height: 20, color: c.terracotta, margin: const EdgeInsets.only(right: 10)),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('SYNAXARIUM', style: TextStyle(fontSize: 13, color: c.text, letterSpacing: 2, fontWeight: FontWeight.w800)),
              Text('ስንክሳር', style: TextStyle(fontSize: 11, color: c.muted, fontStyle: FontStyle.italic)),
            ])),
          ]),
        ),
        Divider(color: c.border, height: 0.5),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Column(children: [
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    color: c.goldBg, shape: BoxShape.circle,
                    border: Border.all(color: c.gold, width: 2),
                    boxShadow: [BoxShadow(color: c.gold.withAlpha(60), blurRadius: 16, spreadRadius: 2)],
                  ),
                  child: Center(child: Text(isAnnual ? '⭐' : '☩', style: TextStyle(fontSize: 36, color: c.goldText))),
                ),
                const SizedBox(height: 16),
                Text(feastName, style: TextStyle(fontSize: 20, color: c.text, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text(dateLabel, style: TextStyle(fontSize: 13, color: c.muted, fontStyle: FontStyle.italic)),
                if (isAnnual) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(color: c.gold.withAlpha(30), borderRadius: BorderRadius.circular(12)),
                    child: Text('ዓመታዊ በዓል — Annual Feast', style: TextStyle(fontSize: 11, color: c.goldText, fontWeight: FontWeight.w700)),
                  ),
                ],
              ])),
              const SizedBox(height: 28),
              Container(height: 0.5, color: c.border),
              const SizedBox(height: 24),
              if (story != null) ...[
                Row(children: [
                  Container(width: 3, height: 14, color: c.gold, margin: const EdgeInsets.only(right: 8)),
                  Text('THE STORY', style: TextStyle(fontSize: 10, color: c.label, letterSpacing: 2, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 12),
                Text(story!, style: TextStyle(fontSize: 15, color: c.text, height: 1.9)),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border, width: 0.5)),
                  child: Column(children: [
                    Text('📖', style: const TextStyle(fontSize: 32)),
                    const SizedBox(height: 12),
                    Text(
                      'The full story for this day is still being added to the Synaxarium.',
                      style: TextStyle(fontSize: 13, color: c.muted, height: 1.6),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'የዚህ ቀን ሙሉ ታሪክ ወደ ስንክሳር በመጨመር ላይ ነው።',
                      style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic, height: 1.6),
                      textAlign: TextAlign.center,
                    ),
                  ]),
                ),
              ],
              const SizedBox(height: 24),
            ]),
          ),
        ),
      ])),
    );
  }
}
