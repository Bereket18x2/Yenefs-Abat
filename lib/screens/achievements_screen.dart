import 'dart:async';

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// ACHIEVEMENTS SCREEN
// ═══════════════════════════════════════════════

class AchievementsScreen extends StatefulWidget {
  final bool isDark;
  const AchievementsScreen({super.key, required this.isDark});
  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  Set<String> _unlocked = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await AccountPreferences.load();
    setState(() {
      _unlocked = (prefs.getStringList('achievements_unlocked') ?? []).toSet();
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(child: Column(children: [
        Container(
          color: c.hero, padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Row(children: [
            GestureDetector(onTap: () => Navigator.pop(context), child: Icon(Icons.arrow_back_ios, color: c.gold, size: 20)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ACHIEVEMENTS', style: TextStyle(fontSize: 16, color: c.text, letterSpacing: 2, fontWeight: FontWeight.w800)),
              if (_loaded)
                Text('${_unlocked.length} of ${allAchievements.length} unlocked', style: TextStyle(fontSize: 11, color: c.muted)),
            ])),
          ]),
        ),
        Divider(color: c.border, height: 0.5),
        Expanded(
          child: !_loaded
              ? Center(child: CircularProgressIndicator(color: c.gold))
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.92),
                  itemCount: allAchievements.length,
                  itemBuilder: (_, i) {
                    final a = allAchievements[i];
                    final unlocked = _unlocked.contains(a.id);
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: unlocked ? c.goldBg : c.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: unlocked ? c.gold : c.border, width: unlocked ? 1.2 : 0.5),
                        boxShadow: unlocked ? [BoxShadow(color: c.gold.withAlpha(70), blurRadius: 14, spreadRadius: 1)] : [],
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Opacity(opacity: unlocked ? 1 : 0.35, child: Text(a.emoji, style: const TextStyle(fontSize: 36))),
                        const SizedBox(height: 10),
                        Text(unlocked ? a.titleEn : '???', textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: unlocked ? c.text : c.muted)),
                        const SizedBox(height: 4),
                        if (unlocked)
                          Text(a.titleAm, textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 10.5, color: c.goldText, fontStyle: FontStyle.italic))
                        else
                          Text(a.hint, textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 10, color: c.muted, fontStyle: FontStyle.italic)),
                      ]),
                    );
                  },
                ),
        ),
      ])),
    );
  }
}
