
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

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    final isLast = _page == _slides.length - 1;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(child: Column(children: [
        // Skip
        Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: GestureDetector(
              onTap: widget.onFinish,
              child: Text('Skip', style: TextStyle(color: c.muted, fontSize: 14, fontWeight: FontWeight.w600)),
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
                  Container(
                    width: 130, height: 130,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [c.goldBg, c.card]),
                      shape: BoxShape.circle,
                      border: Border.all(color: c.gold, width: 2),
                      boxShadow: [BoxShadow(color: c.gold.withAlpha(80), blurRadius: 30, spreadRadius: 4)],
                    ),
                    child: Center(child: Text(s['emoji']!, style: const TextStyle(fontSize: 64))),
                  ),
                  const SizedBox(height: 40),
                  Text(s['titleAm']!, style: TextStyle(fontSize: 18, color: c.gold, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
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
          child: GestureDetector(
            onTap: () {
              if (isLast) {
                widget.onFinish();
              } else {
                _pc.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
              }
            },
            child: Container(
              width: double.infinity, height: 54,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFE3C878), Color(0xFFC9A84C), Color(0xFFA98937)]),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: c.gold.withAlpha(110), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: Center(child: Text(
                isLast ? 'GET STARTED' : 'NEXT',
                style: TextStyle(color: widget.isDark ? const Color(0xFF1B120B) : Colors.white, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1),
              )),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ])),
    );
  }
}
