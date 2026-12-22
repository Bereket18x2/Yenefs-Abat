import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:share_plus/share_plus.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// SHARE CARD
// ═══════════════════════════════════════════════

class ShareCardScreen extends StatefulWidget {
  final bool isDark;
  final int initialTab; // 0 = fasting streak, 1 = today's saint/feast
  const ShareCardScreen({super.key, required this.isDark, this.initialTab = 0});
  @override
  State<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends State<ShareCardScreen> {
  late int _tab = widget.initialTab;
  final GlobalKey _cardKey = GlobalKey();
  bool _sharing = false;
  int _streak = 0;
  int _longest = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await AccountPreferences.load();
    if (!mounted) return;
    setState(() {
      _streak = prefs.getInt('fast_streak_count') ?? 0;
      _longest = prefs.getInt('fast_streak_longest') ?? 0;
    });
  }

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary = _cardKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();
      final file = File('${Directory.systemTemp.path}/yenefs_abat_share_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes);
      if (!mounted) return;
      await Share.shareXFiles([XFile(file.path)], text: 'Yenefs Abat — የነፍስ አባት');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not share: $e')));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    final today = EthiopianCalendar.today();
    final feast = getEotcDay(today.month, today.day);
    final synaxarium = getSynaxarium(today.month, today.day);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(child: Column(children: [
        Container(
          color: c.hero, padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Row(children: [
            GestureDetector(onTap: () => Navigator.pop(context), child: Icon(Icons.arrow_back_ios, color: c.gold, size: 20)),
            const SizedBox(width: 10),
            Text('SHARE CARD', style: TextStyle(fontSize: 15, color: c.text, letterSpacing: 2, fontWeight: FontWeight.w800)),
          ]),
        ),
        ManuscriptBand(isDark: widget.isDark),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Row(children: [
              Expanded(child: _tabBtn('🔥 Fasting Streak', _tab == 0, c, () => setState(() => _tab = 0))),
              const SizedBox(width: 10),
              Expanded(child: _tabBtn("☩ Today's Saint", _tab == 1, c, () => setState(() => _tab = 1))),
            ]),
            const SizedBox(height: 24),
            RepaintBoundary(
              key: _cardKey,
              child: _tab == 0 ? _streakCardDesign(c) : _saintCardDesign(c, today, feast, synaxarium),
            ),
            const SizedBox(height: 28),
            GestureDetector(
              onTap: _sharing ? null : _share,
              child: Container(
                width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFE3C878), Color(0xFFC9A84C), Color(0xFFA98937)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: c.gold.withAlpha(110), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: Center(child: _sharing
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.ios_share_rounded, color: widget.isDark ? const Color(0xFF1B120B) : Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text('Share', style: TextStyle(color: widget.isDark ? const Color(0xFF1B120B) : Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                    ])),
              ),
            ),
          ]),
        )),
      ])),
    );
  }

  Widget _tabBtn(String label, bool active, AppColors c, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: active ? c.gold : c.card, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: active ? c.gold : c.border, width: 0.5),
      ),
      child: Center(child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
        color: active ? (widget.isDark ? const Color(0xFF1B120B) : Colors.white) : c.muted))),
    ),
  );

  Widget _cardShell(AppColors c, {required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.hero, c.bg]),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: c.gold, width: 1.5),
    ),
    child: Column(children: [
      child,
      const SizedBox(height: 24),
      Container(width: 40, height: 2, color: c.gold),
      const SizedBox(height: 10),
      Text('YENEFS ABAT', style: TextStyle(fontSize: 11, color: c.gold, letterSpacing: 3, fontWeight: FontWeight.w800)),
      Text('የነፍስ አባት', style: TextStyle(fontSize: 10, color: c.muted, fontStyle: FontStyle.italic)),
    ]),
  );

  Widget _streakCardDesign(AppColors c) => _cardShell(c, child: Column(children: [
    const Text('🔥', style: TextStyle(fontSize: 56)),
    const SizedBox(height: 12),
    Text('$_streak', style: TextStyle(fontSize: 56, color: c.gold, fontWeight: FontWeight.w900, height: 1)),
    const SizedBox(height: 4),
    Text('DAY FASTING STREAK', style: TextStyle(fontSize: 13, color: c.text, letterSpacing: 2, fontWeight: FontWeight.w800)),
    const SizedBox(height: 6),
    Text('Longest: $_longest days', style: TextStyle(fontSize: 12, color: c.muted)),
  ]));

  Widget _saintCardDesign(AppColors c, EthiopianDate today, EotcDay? feast, SynaxariumEntry? synaxarium) => _cardShell(c, child: Column(children: [
    Text(feast?.isAnnual == true ? '⭐' : '☩', style: const TextStyle(fontSize: 48)),
    const SizedBox(height: 12),
    Text(feast?.name ?? 'No feast today', textAlign: TextAlign.center,
      style: TextStyle(fontSize: 19, color: c.text, fontWeight: FontWeight.w800, height: 1.3)),
    const SizedBox(height: 6),
    Text('${today.monthNameAmharic} ${today.day}, ${today.year}', style: TextStyle(fontSize: 12, color: c.gold)),
    if (synaxarium != null) ...[
      const SizedBox(height: 14),
      Text(synaxarium.snippet, textAlign: TextAlign.center, maxLines: 4, overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.6)),
    ],
  ]));
}
