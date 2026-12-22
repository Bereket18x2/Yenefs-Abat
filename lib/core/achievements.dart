import 'dart:async';

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// ACHIEVEMENTS
// ═══════════════════════════════════════════════

class Achievement {
  final String id;
  final String emoji;
  final String titleEn;
  final String titleAm;
  final String hint;
  const Achievement({required this.id, required this.emoji, required this.titleEn, required this.titleAm, required this.hint});
}

const List<Achievement> allAchievements = [
  Achievement(id: 'first_confession', emoji: '✝️', titleEn: 'First Confession Logged', titleAm: 'የመጀመሪያ ንስሐ', hint: 'Log a confession from Home'),
  Achievement(id: 'streak_7', emoji: '🔥', titleEn: '7 Days Faithful', titleAm: '፯ ቀናት ታማኝነት', hint: 'Check in 7 days in a row'),
  Achievement(id: 'streak_30', emoji: '🔥', titleEn: '30 Days Faithful', titleAm: '፴ ቀናት ታማኝነት', hint: 'Check in 30 days in a row'),
  Achievement(id: 'streak_100', emoji: '👑', titleEn: '100 Days Faithful', titleAm: '፻ ቀናት ታማኝነት', hint: 'Check in 100 days in a row'),
  Achievement(id: 'first_prayer', emoji: '🙏', titleEn: 'First Prayer', titleAm: 'የመጀመሪያ ጸሎት', hint: 'Set a daily prayer reminder on Home'),
  Achievement(id: 'calendar_explorer', emoji: '📅', titleEn: 'Calendar Explorer', titleAm: 'የቀን መቁጠሪያ አሳሽ', hint: 'Open the Orthodox calendar'),
  Achievement(id: 'found_church', emoji: '⛪', titleEn: 'Found a Church', titleAm: 'ቤተ ክርስቲያን አገኙ', hint: 'Find a church on the map'),
  Achievement(id: 'focus_1', emoji: '🕯️', titleEn: 'First Focus Session', titleAm: 'የመጀመሪያ የማተኮሪያ ጊዜ', hint: 'Complete a Focus Mode session'),
  Achievement(id: 'focus_10', emoji: '🕯️', titleEn: '10 Focus Sessions', titleAm: '፲ የማተኮሪያ ጊዜያት', hint: 'Complete 10 Focus Mode sessions'),
];

/// Marks [id] unlocked if it wasn't already. Returns true only the first
/// time — callers use that to decide whether to show the toast.
Future<bool> unlockAchievement(String id) async {
  final prefs = await AccountPreferences.load();
  final unlocked = (prefs.getStringList('achievements_unlocked') ?? []).toSet();
  if (unlocked.contains(id)) return false;
  unlocked.add(id);
  await prefs.setStringList('achievements_unlocked', unlocked.toList());
  return true;
}

void _showAchievementToast(BuildContext context, Achievement a, bool isDark) {
  final c = AppColors(isDark);
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    backgroundColor: c.card,
    duration: const Duration(seconds: 4),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: c.gold, width: 1)),
    content: Row(children: [
      Text(a.emoji, style: const TextStyle(fontSize: 22)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Achievement Unlocked!', style: TextStyle(color: c.goldText, fontWeight: FontWeight.w800, fontSize: 12)),
        Text(a.titleEn, style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 13)),
      ])),
    ]),
  ));
}

/// Unlock + toast in one call; safe to call from anywhere an achievement
/// might already be unlocked — it's a no-op in that case.
Future<void> maybeUnlockAchievement(BuildContext context, String id, bool isDark) async {
  final isNew = await unlockAchievement(id);
  if (isNew && context.mounted) {
    _showAchievementToast(context, allAchievements.firstWhere((a) => a.id == id), isDark);
  }
}
