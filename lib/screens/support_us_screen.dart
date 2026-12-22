import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// SUPPORT US
// ═══════════════════════════════════════════════

class SupportUsScreen extends StatelessWidget {
  final bool isDark;
  const SupportUsScreen({super.key, required this.isDark});

  Future<void> _openGoFundMe() async {
    final uri = Uri.parse('https://gofund.me/eea5bcece');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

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
            const SizedBox(width: 10),
            Text('SUPPORT US', style: TextStyle(fontSize: 16, color: c.text, letterSpacing: 2, fontWeight: FontWeight.w800)),
          ]),
        ),
        ManuscriptBand(isDark: isDark),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const SizedBox(height: 10),
            Container(
              width: 90, height: 90,
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.goldBg, c.card]),
                shape: BoxShape.circle, border: Border.all(color: c.gold, width: 2),
                boxShadow: [BoxShadow(color: c.gold.withAlpha(80), blurRadius: 24, spreadRadius: 2)],
              ),
              child: const Center(child: Text('🙏', style: TextStyle(fontSize: 42))),
            ),
            const SizedBox(height: 22),
            Text('Support Yenefs Abat', style: TextStyle(fontSize: 22, color: c.text, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text('የነፍስ አባትን ይደግፉ', style: TextStyle(fontSize: 14, color: c.gold, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.border, width: 0.5)),
              child: Column(children: [
                Text(
                  'Yenefs Abat is built and kept free for the Ethiopian Orthodox Tewahedo community — prayer reminders, the fasting calendar, confession guidance, and a way to find a church wherever you are. Your gift helps us keep it free, add more authentic content, and keep serving the faithful.',
                  style: TextStyle(fontSize: 13.5, color: c.text, height: 1.7), textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                Container(height: 0.5, color: c.border),
                const SizedBox(height: 14),
                Text(
                  'Yenefs Abat ለኢትዮጵያ ኦርቶዶክስ ተዋሕዶ ቤተሰብ ነጻ ሆኖ እንዲቆይ ተደርጎ የተሠራ ነው — የጸሎት ማሳሰቢያ፣ የጾም ቀን መቁጠሪያ፣ የንስሐ መመሪያ፣ እና ወዳሉበት ቦታ ቤተ ክርስቲያን የማግኛ መንገድ። ስጦታዎ ነጻ አድርገን እንድንቀጥል፣ ተጨማሪ እውነተኛ ይዘት እንድንጨምር፣ ምዕመናኑንም ማገልገላችንን እንድንቀጥል ይረዳናል።',
                  style: TextStyle(fontSize: 13, color: c.muted, height: 1.8), textAlign: TextAlign.center,
                ),
              ]),
            ),
            const SizedBox(height: 28),
            GestureDetector(
              onTap: _openGoFundMe,
              child: Container(
                width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFE3C878), Color(0xFFC9A84C), Color(0xFFA98937)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: c.gold.withAlpha(110), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.favorite, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Text('SUPPORT ON GOFUNDME', style: TextStyle(fontSize: 14, letterSpacing: 1.5, fontWeight: FontWeight.w800,
                    color: isDark ? const Color(0xFF1B120B) : Colors.white)),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            Text('Every gift, big or small, is a blessing. Thank you 🙏',
              style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
            const SizedBox(height: 20),
          ]),
        )),
      ])),
    );
  }
}
