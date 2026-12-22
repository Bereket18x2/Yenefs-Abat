
import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

class ConfessionGuideScreen extends StatelessWidget {
  final bool isDark;
  const ConfessionGuideScreen({super.key, required this.isDark});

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
            Container(width: 4, height: 20, color: c.terracotta, margin: const EdgeInsets.only(right: 10)),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('WHY WE CONFESS', style: TextStyle(fontSize: 15, color: c.text, letterSpacing: 2, fontWeight: FontWeight.w800)),
              Text('ስለ ንስሐ — The Sacrament of Repentance', style: TextStyle(fontSize: 11, color: c.muted, fontStyle: FontStyle.italic)),
            ])),
          ]),
        ),
        Divider(color: c.border, height: 0.5),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _hero(c),
            const SizedBox(height: 24),
            _section(c, '☩', 'What is Confession?', 'ኑዛዜ ምንድን ነው?',
              en: 'Confession (ንስሐ) is one of the seven sacraments of the Ethiopian Orthodox Tewahedo Church. It is the sacred act by which a believer, through a spiritual father, confesses their sins to God, receives forgiveness, and is restored to communion with Him. It is not merely listing wrongs — it is a turning of the whole heart back to God.',
              am: 'ንስሐ ከኢትዮጵያ ኦርቶዶክስ ተዋሕዶ ቤተ ክርስቲያን ሰባቱ ምሥጢራት አንዱ ነው። ምእመኑ በንስሐ አባቱ በኩል ኃጢአቱን ለእግዚአብሔር የሚናዘዝበት፣ ይቅርታን የሚያገኝበት እና ከእግዚአብሔር ጋር ኅብረቱን የሚያድስበት ቅዱስ ተግባር ነው። ኃጢአትን መዘርዘር ብቻ ሳይሆን፣ ልብን ሙሉ በሙሉ ወደ እግዚአብሔር መመለስ ነው።'),
            _verse(c, 'If we confess our sins, He is faithful and just to forgive us our sins, and to cleanse us from all unrighteousness.', '1 John 1:9',
              'ኃጢአታችንን ብንናዘዝ ኃጢአታችንን ይቅር ሊለን ከዓመፃም ሁሉ ሊያነጻን የታመነና ጻድቅ ነው። — ፩ ዮሐንስ ፩፥፱'),
            _section(c, '🕊️', 'Why Do We Need to Confess?', 'ለምን መናዘዝ ያስፈልገናል?',
              en: 'Sin separates us from God and wounds the soul. Just as the body needs healing when sick, the soul needs healing when it falls into sin. Confession is the medicine of the soul — it removes the burden of guilt, reconciles us with God and the Church, and gives us strength to resist sin. Christ gave His apostles — and through them, priests — the authority to loose sins.',
              am: 'ኃጢአት ከእግዚአብሔር ይለየናል ነፍስንም ያቆስላል። ሰውነት ሲታመም ፈውስ እንደሚያስፈልገው፣ ነፍስም ወደ ኃጢአት ስትወድቅ ፈውስ ያስፈልጋታል። ንስሐ የነፍስ መድኃኒት ነው — የበደል ሸክምን ያስወግዳል፣ ከእግዚአብሔርና ከቤተ ክርስቲያን ጋር ያስታርቀናል፣ ኃጢአትን ለመቋቋም ኃይል ይሰጠናል። ክርስቶስ ለሐዋርያቱ — በእነርሱም በኩል ለካህናት — ኃጢአትን የማሰር እና የመፍታት ሥልጣን ሰጠ።'),
            _verse(c, 'Whose soever sins ye remit, they are remitted unto them; and whose soever sins ye retain, they are retained.', 'John 20:23',
              'ኃጢአታቸውን ይቅር ያላችኋቸው ሁሉ ይቀርላቸዋል፤ የያዛችሁባቸው ተይዞባቸዋል። — ዮሐንስ ፳፥፳፫'),
            _section(c, '💧', 'The Fruit of Confession', 'የንስሐ ፍሬ',
              en: 'True confession brings peace of heart, a clear conscience, and joy. It breaks the chains of habitual sin and renews our baptismal purity. The one who confesses honestly and regularly grows steadily closer to God, and finds their spiritual struggles becoming lighter over time.',
              am: 'እውነተኛ ንስሐ የልብ ሰላም፣ ንጹህ ኅሊና እና ደስታን ያመጣል። የልማድ ኃጢአት ሰንሰለቶችን ይሰብራል የጥምቀትንም ንጽሕና ያድሳል። በታማኝነትና በተከታታይ የሚናዘዝ ሰው ወደ እግዚአብሔር እየተጠጋ ይሄዳል፣ መንፈሳዊ ትግሉም እየቀለለ ይሄዳል።'),
            _verse(c, 'Confess your faults one to another, and pray one for another, that ye may be healed.', 'James 5:16',
              'እርስ በርሳችሁ በኃጢአታችሁ ተናዘዙ ትፈወሱም ዘንድ እርስ በርሳችሁ ጸልዩ። — ያዕቆብ ፭፥፲፮'),
            const SizedBox(height: 8),
            _stepsCard(c),
            const SizedBox(height: 20),
            _prayerCard(c),
            const SizedBox(height: 24),
          ]),
        )),
      ])),
    );
  }

  Widget _hero(AppColors c) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [c.goldBg, c.card]),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: c.gold, width: 1),
    ),
    child: Column(children: [
      Container(width: 64, height: 64,
        decoration: BoxDecoration(color: c.card, shape: BoxShape.circle, border: Border.all(color: c.gold, width: 2),
          boxShadow: [BoxShadow(color: c.gold.withAlpha(70), blurRadius: 16, spreadRadius: 1)]),
        child: Center(child: Text('☩', style: TextStyle(fontSize: 32, color: c.goldText)))),
      const SizedBox(height: 14),
      Text('"Return to Me, and I will return to you."',
        style: TextStyle(fontSize: 15, color: c.text, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic, height: 1.5),
        textAlign: TextAlign.center),
      const SizedBox(height: 6),
      Text('ተመለሱ ወደ እኔ እኔም እመለሳለሁ ወደ እናንተ',
        style: TextStyle(fontSize: 13, color: c.goldText, height: 1.6), textAlign: TextAlign.center),
      const SizedBox(height: 4),
      Text('Malachi 3:7 — ሚልክያስ ፫፥፯', style: TextStyle(fontSize: 11, color: c.muted)),
    ]),
  );

  Widget _section(AppColors c, String emoji, String titleEn, String titleAm, {required String en, required String am}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titleEn, style: TextStyle(fontSize: 16, color: c.text, fontWeight: FontWeight.w800)),
            Text(titleAm, style: TextStyle(fontSize: 12, color: c.goldText, fontWeight: FontWeight.w600)),
          ])),
        ]),
        const SizedBox(height: 12),
        Text(am, style: TextStyle(fontSize: 14, color: c.text, height: 1.9)),
        const SizedBox(height: 12),
        Text(en, style: TextStyle(fontSize: 13.5, color: c.muted, height: 1.8, fontStyle: FontStyle.italic)),
      ]),
    );

  Widget _verse(AppColors c, String en, String ref, String am) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 22),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: c.goldBg,
      borderRadius: BorderRadius.circular(14),
      border: Border(left: BorderSide(color: c.gold, width: 3)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('"$en"', style: TextStyle(fontSize: 13.5, color: c.text, height: 1.7, fontStyle: FontStyle.italic)),
      const SizedBox(height: 8),
      Text(am, style: TextStyle(fontSize: 12.5, color: c.text, height: 1.8)),
      const SizedBox(height: 6),
      Text('— $ref', style: TextStyle(fontSize: 12, color: c.goldText, fontWeight: FontWeight.w700)),
    ]),
  );

  Widget _stepsCard(AppColors c) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('📿', style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        Text('How to Prepare for Confession', style: TextStyle(fontSize: 15, color: c.text, fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 4),
      Text('ለንስሐ እንዴት እንዘጋጃለን', style: TextStyle(fontSize: 12, color: c.goldText, fontWeight: FontWeight.w600)),
      const SizedBox(height: 16),
      _step(c, '1', 'Pray for a contrite heart', 'የተሰበረ ልብ ይኖረኝ ዘንድ ጸልይ', 'Ask the Holy Spirit to reveal your sins and grant you true sorrow for them.'),
      _step(c, '2', 'Examine your conscience', 'ኅሊናህን መርምር', 'Use the checklist in this app to reflect honestly on your thoughts, words, and deeds since your last confession.'),
      _step(c, '3', 'Confess honestly & completely', 'በእውነት ተናዘዝ', 'Hide nothing from your spiritual father. He stands in the place of Christ and is bound to secrecy.'),
      _step(c, '4', 'Receive absolution & penance', 'ፍትሐትና ቀኖና ተቀበል', 'Accept the prayer of forgiveness and perform the penance (ቀኖና) given to you with humility.'),
      _step(c, '5', 'Amend your life', 'ሕይወትህን አድስ', 'Resolve, with God\'s help, to turn away from sin and walk in righteousness.', last: true),
    ]),
  );

  Widget _step(AppColors c, String n, String en, String am, String desc, {bool last = false}) => Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 16),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 26, height: 26, decoration: BoxDecoration(gradient: LinearGradient(colors: [const Color(0xFFE3C878), c.gold]), shape: BoxShape.circle),
        child: Center(child: Text(n, style: TextStyle(color: AppColors(isDark).onGold, fontSize: 13, fontWeight: FontWeight.w900)))),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(en, style: TextStyle(fontSize: 13.5, color: c.text, fontWeight: FontWeight.w700)),
        Text(am, style: TextStyle(fontSize: 12, color: c.goldText)),
        const SizedBox(height: 3),
        Text(desc, style: TextStyle(fontSize: 12, color: c.muted, height: 1.6)),
      ])),
    ]),
  );

  Widget _prayerCard(AppColors c) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.card, c.goldBg]),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: c.gold, width: 1),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('🙏', style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        Text('A Prayer of Repentance', style: TextStyle(fontSize: 15, color: c.text, fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 14),
      Text('አቤቱ እግዚአብሔር ሆይ፣ በታላቅ ምሕረትህ ማረኝ፤ እንደ ብዙ ርኅራኄህም መተላለፌን ደምስስ። ከበደሌ ፈጽሞ እጠበኝ ከኃጢአቴም አንጻኝ። አቤቱ ንጹሕ ልብን ፍጠርልኝ የቀናውንም መንፈስ በውስጤ አድስ።',
        style: TextStyle(fontSize: 14, color: c.text, height: 2.0)),
      const SizedBox(height: 12),
      Text('Have mercy upon me, O God, according to Your great mercy; and according to the multitude of Your compassions, blot out my transgression. Wash me thoroughly from my iniquity, and cleanse me from my sin. Create in me a clean heart, O God, and renew a right spirit within me.',
        style: TextStyle(fontSize: 12.5, color: c.muted, height: 1.8, fontStyle: FontStyle.italic)),
      const SizedBox(height: 8),
      Text('— Psalm 51 (መዝሙረ ዳዊት ፶)', style: TextStyle(fontSize: 12, color: c.goldText, fontWeight: FontWeight.w700)),
    ]),
  );
}
