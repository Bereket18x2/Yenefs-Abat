


// ═══════════════════════════════════════════════
// VERSE OF THE DAY — የዕለቱ ቃል
// ═══════════════════════════════════════════════

class VerseOfDay {
  final String textEn, textAm, refEn, refAm;
  const VerseOfDay({required this.textEn, required this.textAm, required this.refEn, required this.refAm});
}

const List<VerseOfDay> dailyVerses = [
  VerseOfDay(textEn: 'The Lord is my shepherd; I shall not want.', textAm: 'እግዚአብሔር እረኛዬ ነው፤ የሚያሳጣኝም የለም።', refEn: 'Psalm 23:1', refAm: 'መዝሙር ፳፫፥፩'),
  VerseOfDay(textEn: 'For God so loved the world, that he gave his only begotten Son, that whosoever believeth in him should not perish, but have everlasting life.', textAm: 'እግዚአብሔር ዓለሙን እንዲሁ ወዶአልና አንድያ ልጁን ሰጠ፥ በእርሱ የሚያምን ሁሉ የዘላለም ሕይወት እንዲኖረው እንጂ እንዳይጠፋ።', refEn: 'John 3:16', refAm: 'ዮሐንስ ፫፥፲፮'),
  VerseOfDay(textEn: 'I can do all things through Christ which strengtheneth me.', textAm: 'ኃይልን በሚሰጠኝ በክርስቶስ ሁሉን እችላለሁ።', refEn: 'Philippians 4:13', refAm: 'ፊልጵስዩስ ፬፥፲፫'),
  VerseOfDay(textEn: 'Trust in the Lord with all thine heart; and lean not unto thine own understanding.', textAm: 'በፍጹም ልብህ በእግዚአብሔር ታመን፤ በራስህም ማስተዋል አትደገፍ።', refEn: 'Proverbs 3:5', refAm: 'ምሳሌ ፫፥፭'),
  VerseOfDay(textEn: 'Be still, and know that I am God.', textAm: 'ዝም በሉ፥ እኔም አምላክ እንደ ሆንሁ እወቁ።', refEn: 'Psalm 46:10', refAm: 'መዝሙር ፵፮፥፲'),
  VerseOfDay(textEn: 'Come unto me, all ye that labour and are heavy laden, and I will give you rest.', textAm: 'እናንተ ደካሞች ሸክማችሁ የከበደ ሁሉ፥ ወደ እኔ ኑ፥ እኔም አሳርፋችኋለሁ።', refEn: 'Matthew 11:28', refAm: 'ማቴዎስ ፲፩፥፳፰'),
  VerseOfDay(textEn: 'Rejoice in the Lord always: and again I say, Rejoice.', textAm: 'ሁልጊዜ በጌታ ደስ ይበላችሁ፤ ደግሜም እላለሁ ደስ ይበላችሁ።', refEn: 'Philippians 4:4', refAm: 'ፊልጵስዩስ ፬፥፬'),
  VerseOfDay(textEn: 'The Lord is my light and my salvation; whom shall I fear?', textAm: 'እግዚአብሔር ብርሃኔና መድኃኒቴ ነው፤ የማንን ፈራለሁ?', refEn: 'Psalm 27:1', refAm: 'መዝሙር ፳፯፥፩'),
  VerseOfDay(textEn: 'Ask, and it shall be given you; seek, and ye shall find; knock, and it shall be opened unto you.', textAm: 'ለምኑ ይሰጣችሁማል፤ ፈልጉ ታገኙማላችሁ፤ አንኳኩ ይከፈትላችሁማል።', refEn: 'Matthew 7:7', refAm: 'ማቴዎስ ፯፥፯'),
  VerseOfDay(textEn: 'Love is patient, love is kind. It does not envy, it does not boast, it is not proud.', textAm: 'ፍቅር ይታገሣል፥ ቸርነትንም ያደርጋል፤ ፍቅር አይቀናም፤ ፍቅር አይመካም፥ አይታበይም።', refEn: '1 Corinthians 13:4', refAm: '፩ ቆሮንቶስ ፲፫፥፬'),
  VerseOfDay(textEn: 'Draw nigh to God, and he will draw nigh to you.', textAm: 'ወደ እግዚአብሔር ቅረቡ እርሱም ወደ እናንተ ይቀርባል።', refEn: 'James 4:8', refAm: 'ያዕቆብ ፬፥፰'),
  VerseOfDay(textEn: 'Weeping may endure for a night, but joy cometh in the morning.', textAm: 'እንባ በማታ ያድራል፥ ደስታ ግን በማለዳ ይመጣል።', refEn: 'Psalm 30:5', refAm: 'መዝሙር ፴፥፭'),
  VerseOfDay(textEn: 'The fear of the Lord is the beginning of wisdom.', textAm: 'የጥበብ መጀመሪያ እግዚአብሔርን መፍራት ነው።', refEn: 'Proverbs 9:10', refAm: 'ምሳሌ ፱፥፲'),
  VerseOfDay(textEn: 'Let all that you do be done in love.', textAm: 'ሁሉ በፍቅር ይሁንላችሁ።', refEn: '1 Corinthians 16:14', refAm: '፩ ቆሮንቶስ ፲፮፥፲፬'),
  VerseOfDay(textEn: 'Blessed are the pure in heart: for they shall see God.', textAm: 'ልበ ንጹሖች ብፁዓን ናቸው፥ እግዚአብሔርን ያዩታልና።', refEn: 'Matthew 5:8', refAm: 'ማቴዎስ ፭፥፰'),
  VerseOfDay(textEn: 'My grace is sufficient for thee: for my strength is made perfect in weakness.', textAm: 'ጸጋዬ ይበቃሃል፤ ኃይሌ በድካም ይፈጸማልና።', refEn: '2 Corinthians 12:9', refAm: '፪ ቆሮንቶስ ፲፪፥፱'),
  VerseOfDay(textEn: 'Cast thy burden upon the Lord, and he shall sustain thee.', textAm: 'መከራህን በእግዚአብሔር ላይ ጣል፥ እርሱም ይደግፍሃል።', refEn: 'Psalm 55:22', refAm: 'መዝሙር ፶፭፥፳፪'),
  VerseOfDay(textEn: 'A soft answer turneth away wrath: but grievous words stir up anger.', textAm: 'ልዝብ መልስ ቁጣን ያበርዳል፤ ክፉ ቃል ግን ቁጣን ያስነሣል።', refEn: 'Proverbs 15:1', refAm: 'ምሳሌ ፲፭፥፩'),
  VerseOfDay(textEn: 'The Lord is near unto them that are of a broken heart.', textAm: 'እግዚአብሔር ልባቸው ለተሰበረ ቅርብ ነው።', refEn: 'Psalm 34:18', refAm: 'መዝሙር ፴፬፥፲፰'),
  VerseOfDay(textEn: 'Watch and pray, that ye enter not into temptation.', textAm: 'ወደ ፈተና እንዳትገቡ ትጉና ጸልዩ።', refEn: 'Matthew 26:41', refAm: 'ማቴዎስ ፳፮፥፵፩'),
  VerseOfDay(textEn: 'Give thanks in all circumstances; for this is the will of God in Christ Jesus for you.', textAm: 'በሁሉ ደስ ይበላችሁ፤ ይህ በክርስቶስ ኢየሱስ ስለ እናንተ የእግዚአብሔር ፈቃድ ነውና።', refEn: '1 Thessalonians 5:18', refAm: '፩ ተሰሎንቄ ፭፥፲፰'),
  VerseOfDay(textEn: 'He that dwelleth in the secret place of the most High shall abide under the shadow of the Almighty.', textAm: 'በልዑል ጥላ ሥር የሚኖር በሁሉን በሚችል ጥላ ሥር ያድራል።', refEn: 'Psalm 91:1', refAm: 'መዝሙር ፺፩፥፩'),
  VerseOfDay(textEn: 'Humble yourselves therefore under the mighty hand of God.', textAm: 'እንግዲህ ከኃያሉ ከእግዚአብሔር እጅ በታች ራሳችሁን አዋርዱ።', refEn: '1 Peter 5:6', refAm: '፩ ጴጥሮስ ፭፥፮'),
  VerseOfDay(textEn: 'The prayer of a righteous man availeth much.', textAm: 'የጻድቅ ጸሎት እጅግ ኃይል ታደርጋለች።', refEn: 'James 5:16', refAm: 'ያዕቆብ ፭፥፲፮'),
  VerseOfDay(textEn: 'A saying of the Desert Fathers: "Give blood, and receive the Spirit."', textAm: 'የበረሓ አበው ብሂል፦ "ደምህን ስጥ፥ መንፈስንም ተቀበል።"', refEn: 'Sayings of the Desert Fathers', refAm: 'ብሂለ አበው'),
  VerseOfDay(textEn: 'Abba Anthony said: "Whoever has not experienced temptation cannot enter into the Kingdom of Heaven."', textAm: 'አባ እንጦንስ አለ፦ "ፈተናን ያላየ ወደ መንግሥተ ሰማያት ሊገባ አይችልም።"', refEn: 'Sayings of the Desert Fathers', refAm: 'ብሂለ አበው'),
  VerseOfDay(textEn: 'Let the peace of God rule in your hearts, and be ye thankful.', textAm: 'የእግዚአብሔር ሰላም በልባችሁ ይግዛ፥ አመስጋኞችም ሁኑ።', refEn: 'Colossians 3:15', refAm: 'ቆላስይስ ፫፥፲፭'),
];

VerseOfDay verseForToday() {
  final now = DateTime.now();
  final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
  return dailyVerses[dayOfYear % dailyVerses.length];
}
