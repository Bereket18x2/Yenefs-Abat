// ═══════════════════════════════════════════════
// SINS DATA
// ═══════════════════════════════════════════════
//
// GENERATED from the supplied sins_amharic_english.pdf
// ("ኃጢአቶችና የመጽሐፍ ቅዱስ ማስረጃዎቻቸው"), 71 entries, by extracting the
// PDF's text layer. Do not edit by hand: names, Bible references and
// asterisks are reproduced exactly as supplied and are religious content.

class Sin {
  final String english;
  final String amharic;
  /// Entry number in the source list (ተ.ቁ); also the stable storage key.
  final int number;
  final String referenceAm;
  final String referenceEn;
  /// Marked with * in the source: not named directly in the verse; the
  /// reference applies a principle (see [sinsAsteriskNoteEn]).
  final bool indirect;
  Sin(this.english, this.amharic, {this.number = 0, this.referenceAm = '', this.referenceEn = '', this.indirect = false});
}

const String sinsListTitle = 'ኃጢአቶችና የመጽሐፍ ቅዱስ ማስረጃዎቻቸው';
const String sinsAsteriskNoteAm = '* ምልክት ያለባቸው በጥቅሱ ውስጥ በስም ያልተጠቀሱ ሲሆኑ ማስረጃው ከመርሑ የተወሰደ ነው። ጥቅሶቹን ከመጽሐፍ ቅዱስዎ ጋር ያመሳክሩ።';
const String sinsAsteriskNoteEn = '* Not named directly in the verse; the reference applies a principle. Please check the verses in your Bible.';

final List<Sin> sins = [
  Sin('Apostasy', 'ክህደት', number: 1, referenceAm: 'ማቴ 10፥33፤ 2ኛ ጴጥ 2፥1', referenceEn: 'Matt 10:33; 2 Pet 2:1'),
  Sin('Doubt', 'ጥርጥር', number: 2, referenceAm: 'ያዕ 1፥6-8፤ ማቴ 14፥31', referenceEn: 'Jas 1:6-8; Matt 14:31'),
  Sin('Heresy', 'መናፍቅነት', number: 3, referenceAm: 'ገላ 5፥20፤ ቲቶ 3፥10', referenceEn: 'Gal 5:20; Titus 3:10'),
  Sin('Idolatry', 'ጣዖት አምልኮ', number: 4, referenceAm: 'ዘጸ 20፥3-5፤ 1ኛ ቆሮ 10፥14', referenceEn: 'Exod 20:3-5; 1 Cor 10:14'),
  Sin('Witchcraft', 'ጥንቆላ', number: 5, referenceAm: 'ዘሌ 19፥31፤ ዘዳ 18፥10-12', referenceEn: 'Lev 19:31; Deut 18:10-12'),
  Sin('Divination', 'ምዋርት', number: 6, referenceAm: 'ዘዳ 18፥10፤ ዘሌ 19፥26', referenceEn: 'Deut 18:10; Lev 19:26'),
  Sin('Blasphemy', 'እግዚአብሔርን መሳደብ', number: 7, referenceAm: 'ዘሌ 24፥16', referenceEn: 'Lev 24:16'),
  Sin('Grumbling against God', 'ማማረር', number: 8, referenceAm: '1ኛ ቆሮ 10፥10፤ ፊልጵ 2፥14', referenceEn: '1 Cor 10:10; Phil 2:14'),
  Sin('Taking God\'s name in vain', 'የእግዚአብሔርን ስም በከንቱ መጥራት', number: 9, referenceAm: 'ዘጸ 20፥7', referenceEn: 'Exod 20:7'),
  Sin('Breaking a vow', 'ስእለትን ማፍረስ', number: 10, referenceAm: 'ዘዳ 23፥21፤ መክ 5፥4-5', referenceEn: 'Deut 23:21; Eccl 5:4-5'),
  Sin('Despair', 'ተስፋ መቁረጥ', number: 11, referenceAm: 'ዕብ 10፥35፤ 2ኛ ቆሮ 4፥8-9', referenceEn: 'Heb 10:35; 2 Cor 4:8-9', indirect: true),
  Sin('Neglecting prayer', 'አለመጸለይ', number: 12, referenceAm: '1ኛ ተሰ 5፥17፤ 1ኛ ሳሙ 12፥23', referenceEn: '1 Thess 5:17; 1 Sam 12:23'),
  Sin('Breaking the fast', 'ጾምን ማፍረስ', number: 13, referenceAm: 'ኢዩ 2፥12፤ ማቴ 6፥16-18፤ 9፥15', referenceEn: 'Joel 2:12; Matt 6:16-18; 9:15', indirect: true),
  Sin('Unworthy Communion', 'ሳይዘጋጁ መቁረብ', number: 14, referenceAm: '1ኛ ቆሮ 11፥27-29', referenceEn: '1 Cor 11:27-29'),
  Sin('Withholding the tithe', 'አሥራት አለማውጣት', number: 15, referenceAm: 'ሚል 3፥8-10', referenceEn: 'Mal 3:8-10'),
  Sin('Murder', 'መግደል', number: 16, referenceAm: 'ዘጸ 20፥13፤ ማቴ 5፥21-22', referenceEn: 'Exod 20:13; Matt 5:21-22'),
  Sin('Abortion', 'ፅንስ ማስወረድ', number: 17, referenceAm: 'ዘጸ 20፥13፤ ኤር 1፥5', referenceEn: 'Exod 20:13; Jer 1:5', indirect: true),
  Sin('Fighting', 'መደባደብ', number: 18, referenceAm: 'ዘጸ 21፥18-19፤ ቲቶ 3፥2', referenceEn: 'Exod 21:18-19; Titus 3:2'),
  Sin('Oppression', 'ሰውን መጨቆን', number: 19, referenceAm: 'ዘሌ 25፥17፤ ምሳ 14፥31', referenceEn: 'Lev 25:17; Prov 14:31'),
  Sin('Holding a grudge', 'ቂም', number: 20, referenceAm: 'ዘሌ 19፥18', referenceEn: 'Lev 19:18'),
  Sin('Revenge', 'በቀል', number: 21, referenceAm: 'ሮሜ 12፥19', referenceEn: 'Rom 12:19'),
  Sin('Hatred', 'ጥላቻ', number: 22, referenceAm: '1ኛ ዮሐ 3፥15', referenceEn: '1 John 3:15'),
  Sin('Anger', 'ቁጣ', number: 23, referenceAm: 'ማቴ 5፥22፤ ኤፌ 4፥31', referenceEn: 'Matt 5:22; Eph 4:31'),
  Sin('Cursing', 'እርግማን', number: 24, referenceAm: 'ሮሜ 12፥14፤ ያዕ 3፥9-10', referenceEn: 'Rom 12:14; Jas 3:9-10'),
  Sin('Fornication', 'ዝሙት', number: 25, referenceAm: '1ኛ ቆሮ 6፥18', referenceEn: '1 Cor 6:18'),
  Sin('Adultery', 'ማመንዘር', number: 26, referenceAm: 'ዘጸ 20፥14፤ ማቴ 5፥27-28', referenceEn: 'Exod 20:14; Matt 5:27-28'),
  Sin('Homosexual acts', 'ግብረ ሰዶማዊነት', number: 27, referenceAm: 'ዘሌ 18፥22፤ ሮሜ 1፥26-27፤ 1ኛ ቆሮ 6፥9-10', referenceEn: 'Lev 18:22; Rom 1:26-27; 1 Cor 6:9-10'),
  Sin('Masturbation', 'ግለ ወሲብ', number: 28, referenceAm: 'ማቴ 5፥28፤ 1ኛ ተሰ 4፥3-5', referenceEn: 'Matt 5:28; 1 Thess 4:3-5', indirect: true),
  Sin('Viewing pornography', 'የዝሙት ምስሎችን መመልከት', number: 29, referenceAm: 'ማቴ 5፥28፤ ኢዮ 31፥1', referenceEn: 'Matt 5:28; Job 31:1', indirect: true),
  Sin('Lust', 'ክፉ ምኞት', number: 30, referenceAm: 'ቈላ 3፥5', referenceEn: 'Col 3:5'),
  Sin('Sensuality', 'መዳራት', number: 31, referenceAm: 'ገላ 5፥19', referenceEn: 'Gal 5:19'),
  Sin('Theft', 'ስርቆት', number: 32, referenceAm: 'ዘጸ 20፥15፤ ኤፌ 4፥28', referenceEn: 'Exod 20:15; Eph 4:28'),
  Sin('Extortion', 'ቅሚያ', number: 33, referenceAm: 'ዘሌ 19፥13፤ 1ኛ ቆሮ 6፥10', referenceEn: 'Lev 19:13; 1 Cor 6:10'),
  Sin('Fraud', 'ማጭበርበር', number: 34, referenceAm: 'ዘሌ 19፥11፤ 1ኛ ተሰ 4፥6', referenceEn: 'Lev 19:11; 1 Thess 4:6'),
  Sin('Bribery', 'ጉቦ', number: 35, referenceAm: 'ዘጸ 23፥8', referenceEn: 'Exod 23:8'),
  Sin('Usury', 'አራጣ', number: 36, referenceAm: 'ዘጸ 22፥25፤ ሕዝ 18፥13', referenceEn: 'Exod 22:25; Ezek 18:13'),
  Sin('Perverting justice', 'ፍርድ ማጓደል', number: 37, referenceAm: 'ዘዳ 16፥19፤ ዘሌ 19፥15', referenceEn: 'Deut 16:19; Lev 19:15'),
  Sin('Greed', 'ስስት', number: 38, referenceAm: 'ሉቃ 12፥15፤ ቈላ 3፥5', referenceEn: 'Luke 12:15; Col 3:5'),
  Sin('Lying', 'ውሸት', number: 39, referenceAm: 'ኤፌ 4፥25፤ ምሳ 12፥22', referenceEn: 'Eph 4:25; Prov 12:22'),
  Sin('Gossip', 'ሐሜት', number: 40, referenceAm: 'ዘሌ 19፥16፤ ያዕ 4፥11', referenceEn: 'Lev 19:16; Jas 4:11'),
  Sin('Insulting', 'ስድብ', number: 41, referenceAm: 'ማቴ 5፥22፤ 1ኛ ቆሮ 6፥10', referenceEn: 'Matt 5:22; 1 Cor 6:10'),
  Sin('Mockery', 'ፌዝ', number: 42, referenceAm: 'ምሳ 3፥34፤ ገላ 6፥7', referenceEn: 'Prov 3:34; Gal 6:7'),
  Sin('Pride', 'ትዕቢት', number: 43, referenceAm: 'ምሳ 16፥18፤ ያዕ 4፥6', referenceEn: 'Prov 16:18; Jas 4:6'),
  Sin('Vainglory', 'ውዳሴ ከንቱ', number: 44, referenceAm: 'ማቴ 6፥1-2፤ ገላ 5፥26', referenceEn: 'Matt 6:1-2; Gal 5:26'),
  Sin('Jealousy', 'ቅንዓት', number: 45, referenceAm: 'ገላ 5፥20፤ ያዕ 3፥16', referenceEn: 'Gal 5:20; Jas 3:16'),
  Sin('Envy', 'ምቀኝነት', number: 46, referenceAm: 'ገላ 5፥21፤ 1ኛ ጴጥ 2፥1', referenceEn: 'Gal 5:21; 1 Pet 2:1'),
  Sin('Hypocrisy', 'ግብዝነት', number: 47, referenceAm: 'ማቴ 23፥27-28፤ 1ኛ ጴጥ 2፥1', referenceEn: 'Matt 23:27-28; 1 Pet 2:1'),
  Sin('Sloth', 'ስንፍና', number: 48, referenceAm: 'ምሳ 6፥6-11፤ 2ኛ ተሰ 3፥10', referenceEn: 'Prov 6:6-11; 2 Thess 3:10'),
  Sin('Gluttony', 'ሆዳምነት', number: 49, referenceAm: 'ምሳ 23፥20-21፤ ፊልጵ 3፥19', referenceEn: 'Prov 23:20-21; Phil 3:19'),
  Sin('Drunkenness', 'ስካር', number: 50, referenceAm: 'ኤፌ 5፥18፤ ገላ 5፥21', referenceEn: 'Eph 5:18; Gal 5:21'),
  Sin('Racism', 'ዘረኝነት', number: 51, referenceAm: 'ገላ 3፥28፤ ያዕ 2፥9፤ ሐዋ 10፥34-35', referenceEn: 'Gal 3:28; Jas 2:9; Acts 10:34-35', indirect: true),
  Sin('Judging others', 'በሰው ላይ መፍረድ', number: 52, referenceAm: 'ማቴ 7፥1-5', referenceEn: 'Matt 7:1-5'),
  Sin('Disrespecting others', 'ሰውን አለማክበር', number: 53, referenceAm: 'ሮሜ 12፥10፤ 1ኛ ጴጥ 2፥17', referenceEn: 'Rom 12:10; 1 Pet 2:17'),
  Sin('Sowing discord', 'ጠብ መዝራት', number: 54, referenceAm: 'ምሳ 6፥16-19', referenceEn: 'Prov 6:16-19'),
  Sin('Disobedience', 'አለመታዘዝ', number: 55, referenceAm: 'ዕብ 13፥17፤ ሮሜ 1፥30', referenceEn: 'Heb 13:17; Rom 1:30'),
  Sin('Not helping the needy when able', 'ችግረኛን እየቻሉ አለመርዳት', number: 56, referenceAm: 'ምሳ 3፥27፤ ያዕ 4፥17፤ 1ኛ ዮሐ 3፥17', referenceEn: 'Prov 3:27; Jas 4:17; 1 John 3:17'),
  Sin('Not visiting the sick', 'የታመመን አለመጠየቅ', number: 57, referenceAm: 'ማቴ 25፥43-45', referenceEn: 'Matt 25:43-45'),
  Sin('Cruelty', 'ጭካኔ', number: 58, referenceAm: 'ምሳ 11፥17፤ ያዕ 2፥13', referenceEn: 'Prov 11:17; Jas 2:13'),
  Sin('Unforgiveness', 'ይቅር አለማለት', number: 59, referenceAm: 'ማቴ 6፥15፤ 18፥35', referenceEn: 'Matt 6:15; 18:35'),
  Sin('Rejoicing at another\'s downfall', 'በሰው ውድቀት መደሰት', number: 60, referenceAm: 'ምሳ 24፥17-18', referenceEn: 'Prov 24:17-18'),
  Sin('Flattery', 'ሽንገላ', number: 61, referenceAm: 'ምሳ 26፥28፤ ሮሜ 16፥18', referenceEn: 'Prov 26:28; Rom 16:18'),
  Sin('Pretence', 'አስመሳይነት', number: 62, referenceAm: 'ማቴ 7፥15፤ 2ኛ ጢሞ 3፥5', referenceEn: 'Matt 7:15; 2 Tim 3:5'),
  Sin('Breaking a covenant', 'ቃል ኪዳን ማፍረስ', number: 63, referenceAm: 'ሮሜ 1፥31፤ ሚል 2፥14', referenceEn: 'Rom 1:31; Mal 2:14'),
  Sin('Destroying a marriage', 'ትዳር ማፍረስ', number: 64, referenceAm: 'ማቴ 19፥6፤ ሚል 2፥16', referenceEn: 'Matt 19:6; Mal 2:16'),
  Sin('Sex before marriage', 'ከጋብቻ በፊት ሩካቤ መፈጸም', number: 65, referenceAm: '1ኛ ቆሮ 7፥2፣ 8-9፤ ዘዳ 22፥20-21', referenceEn: '1 Cor 7:2, 8-9; Deut 22:20-21'),
  Sin('Addiction', 'ሱሰኝነት', number: 66, referenceAm: '1ኛ ቆሮ 6፥12፤ 2ኛ ጴጥ 2፥19', referenceEn: '1 Cor 6:12; 2 Pet 2:19', indirect: true),
  Sin('Gambling', 'ቁማር', number: 67, referenceAm: '1ኛ ጢሞ 6፥9-10፤ ምሳ 13፥11', referenceEn: '1 Tim 6:9-10; Prov 13:11', indirect: true),
  Sin('Sinful singing and revelry', 'ዘፋኝነት', number: 68, referenceAm: 'ገላ 5፥21፤ ሮሜ 13፥13', referenceEn: 'Gal 5:21; Rom 13:13'),
  Sin('Leading others into sin', 'ሰውን ወደ ኃጢአት መምራት', number: 69, referenceAm: 'ማቴ 18፥6-7', referenceEn: 'Matt 18:6-7'),
  Sin('Betraying a trust', 'አደራ መብላት', number: 70, referenceAm: 'ዘሌ 6፥2-5', referenceEn: 'Lev 6:2-5'),
  Sin('Cruelty to animals', 'እንስሳትን ማሠቃየት', number: 71, referenceAm: 'ምሳ 12፥10', referenceEn: 'Prov 12:10'),
];

/// The list used before Phase 2, kept verbatim so a confession draft saved
/// against it (keys `sin_<index>` / `sin_note_<index>`) can be preserved with
/// its original names. Not shown for new confessions.
final List<Sin> legacySins = [
  Sin('Fornication / Sexual immorality', 'ዝሙት'),
  Sin('Adultery', 'ምንዝርና'),
  Sin('Homosexuality', 'ግብረ ሰዶም'),
  Sin('Masturbation', 'ራስን ማርከስ'),
  Sin('Drunkenness', 'ስካር'),
  Sin('Drug use', 'የዕፅ አጠቃቀም'),
  Sin('Gluttony', 'የምግብ ስስት'),
  Sin('Pride and arrogance', 'ትዕቢትና እብሪት'),
  Sin('Murder', 'ነፍስ መግደል'),
  Sin('Theft', 'መስረቅ'),
  Sin('Lying / False testimony', 'ውሸት መናገር'),
  Sin('Envy and jealousy', 'ቅናትና ምቀኝነት'),
  Sin('Slander and gossip', 'ስም ማጥፋትና ሐሜት'),
  Sin('Hatred', 'ጥላቻ'),
  Sin('Dishonoring parents', 'ወላጆችን አለማክበር'),
  Sin('Oppressing the poor', 'ድሆችን መጨቆን'),
  Sin('Bribery', 'ጉቦ መቀበልና መስጠት'),
  Sin('Anger and wrath', 'ቁጣና ጠበኝነት'),
  Sin('Despair of God\'s mercy', 'የእግዚአብሔርን ምህረት መተው'),
  Sin('Not repenting after sinning', 'ከኃጢአት በኋላ አለመጸጸት'),
  Sin('Neglecting prayer', 'ጸሎትን መተው'),
  Sin('Breaking fasting days', 'ጾምን መስበር'),
  Sin('Not attending church', 'ቤተክርስቲያን አለመሄድ'),
  Sin('Witchcraft and sorcery', 'ጥንቆላና ድግምት'),
  Sin('Usury / Charging interest', 'ወለድ መጠቀም'),
  Sin('Receiving Communion unworthily', 'ሳይዘጋጁ ቁርባን መቀበል'),
  Sin('Greed', 'ስስት'),
  Sin('Sloth in spiritual life', 'በሃይማኖት ሕይወት መስነፍ'),
];
