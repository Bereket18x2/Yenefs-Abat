
import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// CONFESSION HISTORY SCREEN
// ═══════════════════════════════════════════════

class OnboardingScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback onFinish;
  const OnboardingScreen({super.key, required this.isDark, required this.onFinish});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pc = PageController();
  int _page = 0;

  static const List<Map<String, String>> _slides = [
    {
      'emoji': '☩',
      'title': 'Yenefs Abat',
      'titleAm': 'የነፍስ አባት',
      'body': 'Your spiritual companion in the Ethiopian Orthodox Tewahedo faith — always with you, wherever you are.',
      'bodyAm': 'የነፍስ አባትዎ — በኪስዎ ውስጥ ያለ መንፈሳዊ አጋር።',
    },
    {
      'emoji': '✝️',
      'title': 'Stay Faithful to Confession',
      'titleAm': 'ለንስሐ ታማኝ ይሁኑ',
      'body': 'Prepare for confession, examine your conscience, and keep track of your spiritual journey so you never drift away.',
      'bodyAm': 'ለንስሐ ይዘጋጁ፣ ኅሊናዎን ይመርምሩ፣ መንፈሳዊ ጉዞዎን ይከታተሉ።',
    },
    {
      'emoji': '🔔',
      'title': 'Never Miss Prayer Time',
      'titleAm': 'የጸሎት ጊዜ አያምልጥዎ',
      'body': 'Gentle reminders call you to prayer through the day, like the church bell — morning, noon, evening, and night.',
      'bodyAm': 'እንደ ደወል በቀኑ ውስጥ ወደ ጸሎት ይጠሩዎታል።',
    },
    {
      'emoji': '📅',
      'title': 'Follow the Orthodox Calendar',
      'titleAm': 'የኦርቶዶክስ ቀን መቁጠሪያ',
      'body': 'Know the true date, every fast and feast, and the saint (ስንክሳር) remembered on each day of the year.',
      'bodyAm': 'ትክክለኛውን ቀን፣ ጾምና በዓል፣ የዕለቱን ስንክሳር ይወቁ።',
    },
    {
      'emoji': '⛪',
      'title': 'Find the Nearest Church',
      'titleAm': 'ቅርብ ቤተ ክርስቲያን ያግኙ',
      'body': 'Discover Ethiopian Orthodox churches near you, and find a place to worship and a spiritual father wherever you go.',
      'bodyAm': 'በአቅራቢያዎ ያሉ የኦርቶዶክስ አብያተ ክርስቲያናትን ያግኙ።',
    },
  ];

  @override
  void dispose() { _pc.dispose(); super.dispose(); }

  // Literal Icons.* per slide so release icon tree-shaking can trace them.
  static IconData _slideIcon(int i) {
    switch (i) {
      case 1: return Icons.church_outlined;
      case 2: return Icons.notifications_active_outlined;
      case 3: return Icons.calendar_month_outlined;
      default: return Icons.location_on_outlined;
    }
  }

  Widget _medallion(AppColors c, int i) => Container(
    width: 150, height: 150,
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const SweepGradient(colors: [Color(0xFFE9C77B), Color(0xFFA6772A), Color(0xFFF3DDA0), Color(0xFFA6772A), Color(0xFFE9C77B)]),
      boxShadow: [BoxShadow(color: c.gold.withAlpha(90), blurRadius: 32, spreadRadius: 2)],
    ),
    child: Container(
      decoration: BoxDecoration(shape: BoxShape.circle, color: c.card),
      padding: EdgeInsets.all(i == 0 ? 3 : 0),
      child: i == 0
          ? ClipOval(child: Image.asset('assets/images/logo.png', fit: BoxFit.cover))
          : Icon(_slideIcon(i), size: 60, color: c.burgundy),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    final isLast = _page == _slides.length - 1;
    return Scaffold(
      backgroundColor: c.bg,
      body: ParchmentBackground(isDark: widget.isDark, child: SafeArea(child: Column(children: [
        // Skip
        Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: TextButton(
              onPressed: widget.onFinish,
              child: Text('Skip · ዝለል', style: TextStyle(color: c.muted, fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _pc,
            itemCount: _slides.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) {
              final s = _slides[i];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _medallion(c, i),
                  const SizedBox(height: 32),
                  ManuscriptRule(isDark: widget.isDark, width: 90),
                  const SizedBox(height: 20),
                  Text(s['titleAm']!, style: TextStyle(fontSize: 18, color: c.goldText, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                  const SizedBox(height: 6),
                  Text(s['title']!, style: TextStyle(fontSize: 24, color: c.text, fontWeight: FontWeight.w900, height: 1.2), textAlign: TextAlign.center),
                  const SizedBox(height: 18),
                  Text(s['body']!, style: TextStyle(fontSize: 14.5, color: c.muted, height: 1.7), textAlign: TextAlign.center),
                  const SizedBox(height: 10),
                  Text(s['bodyAm']!, style: TextStyle(fontSize: 13, color: c.text, height: 1.8), textAlign: TextAlign.center),
                ]),
              );
            },
          ),
        ),
        // Dots
        Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(_slides.length, (i) =>
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == _page ? 26 : 8, height: 8,
            decoration: BoxDecoration(
              color: i == _page ? c.gold : c.muted.withAlpha(80),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        )),
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: PrimaryButton(
            isDark: widget.isDark,
            label: isLast ? 'GET STARTED · እንጀምር' : 'NEXT · ቀጣይ',
            onPressed: () {
              if (isLast) {
                widget.onFinish();
              } else {
                _pc.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
              }
            },
          ),
        ),
        const SizedBox(height: 24),
      ]))),
    );
  }
}
