import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

class ReflectionGateScreen extends StatefulWidget {
  final bool isDark;
  final Duration sessionDuration;
  final Duration remaining;
  const ReflectionGateScreen({super.key, required this.isDark, required this.sessionDuration, required this.remaining});
  @override
  State<ReflectionGateScreen> createState() => _ReflectionGateScreenState();
}

class _ReflectionGateScreenState extends State<ReflectionGateScreen> {
  // Step 0 = intro, 1-3 = trivia, 4-5 = self-screening, 6 = closing.
  int _step = 0;
  late final List<FocusReflectionQuestion> _trivia;
  late final List<SelfScreeningPrompt> _selfPrompts;
  int? _selectedOption;
  bool _showExplanation = false;
  final List<Map<String, String>> _selfAnswers = [];
  final _answerCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final rand = math.Random();
    _trivia = (List<FocusReflectionQuestion>.from(focusReflectionQuestionPool)..shuffle(rand)).take(3).toList();
    _selfPrompts = (List<SelfScreeningPrompt>.from(selfScreeningPromptPool)..shuffle(rand)).take(2).toList();
  }

  @override
  void dispose() {
    _answerCtrl.dispose();
    super.dispose();
  }

  Future<void> _finishAndAllowExit() async {
    final completedMinutes = widget.sessionDuration.inMinutes - widget.remaining.inMinutes;
    await saveReflectionJournalEntry(ReflectionJournalEntry(
      date: DateTime.now(),
      sessionMinutes: widget.sessionDuration.inMinutes,
      minutesCompleted: completedMinutes,
      answers: _selfAnswers,
    ));
    if (mounted) Navigator.of(context).pop(true);
  }

  void _urgentExit() => Navigator.of(context).pop(true);

  void _selectOption(int i) {
    if (_showExplanation) return;
    setState(() { _selectedOption = i; _showExplanation = true; });
  }

  void _next() {
    if (_step < 5) {
      setState(() {
        _step++;
        _selectedOption = null;
        _showExplanation = false;
        _answerCtrl.clear();
      });
    } else {
      setState(() => _step = 6);
    }
  }

  void _saveSelfAnswerAndNext(SelfScreeningPrompt prompt) {
    _selfAnswers.add({'prompt': prompt.textEn, 'answer': _answerCtrl.text.trim()});
    _next();
  }

  // Sensitive: FLAG_SECURE on Android + app-switcher cover (see SensitiveScreen).
  @override
  Widget build(BuildContext context) =>
      SensitiveScreen(isDark: widget.isDark, child: Builder(builder: _buildContent));

  Widget _buildContent(BuildContext context) {
    final c = AppColors(widget.isDark);
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF07060F),
        body: SafeArea(
          child: Column(children: [
            Expanded(child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(anim), child: child)),
              child: KeyedSubtree(key: ValueKey(_step), child: _stepContent(c)),
            )),
            Padding(
              padding: const EdgeInsets.all(20),
              child: GestureDetector(
                onTap: _urgentExit,
                child: Text('I need to leave urgently\nአስቸኳይ ጉዳይ አለብኝ፣ አሁን መውጣት እፈልጋለሁ',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withAlpha(90), fontSize: 11.5, height: 1.5)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _stepContent(AppColors c) {
    if (_step == 0) return _introStep(c);
    if (_step >= 1 && _step <= 3) return _triviaStep(c, _trivia[_step - 1]);
    if (_step == 4 || _step == 5) return _selfScreeningStep(c, _selfPrompts[_step - 4]);
    return _closingStep(c);
  }

  Widget _introStep(AppColors c) => Center(child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('🕊️', style: TextStyle(fontSize: 56)),
      const SizedBox(height: 24),
      const Text('Before you go — take a moment', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
      const SizedBox(height: 8),
      const Text('ከመውጣትዎ በፊት — ትንሽ ያሰላስሉ', style: TextStyle(color: Color(0xFFC9A84C), fontSize: 14, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
      const SizedBox(height: 24),
      Text('A few gentle questions — three about the faith, two just for you. No wrong answers here.\n\nትንሽ ገር ጥያቄዎች — ሦስት ስለ እምነት፣ ሁለት ለራስዎ ብቻ። እዚህ ስህተት መልስ የለም።',
          textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withAlpha(180), fontSize: 13, height: 1.8)),
      const SizedBox(height: 36),
      _primaryButton(c, 'Continue', _next),
    ]),
  ));

  Widget _triviaStep(AppColors c, FocusReflectionQuestion q) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 20),
      Text('QUESTION $_step OF 3', style: TextStyle(color: c.goldText, fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w700)),
      const SizedBox(height: 16),
      Text(q.questionEn, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, height: 1.4)),
      const SizedBox(height: 4),
      Text(q.questionAm, style: TextStyle(color: Colors.white.withAlpha(180), fontSize: 13, fontStyle: FontStyle.italic)),
      const SizedBox(height: 24),
      ...List.generate(q.optionsEn.length, (i) {
        final isCorrect = i == q.correctIndex;
        final isSelected = i == _selectedOption;
        Color borderColor = Colors.white24;
        Color? fillColor;
        if (_showExplanation) {
          if (isCorrect) { borderColor = const Color(0xFF4CAF50); fillColor = const Color(0xFF4CAF50).withAlpha(30); }
          else if (isSelected) { borderColor = const Color(0xFFE57373); fillColor = const Color(0xFFE57373).withAlpha(30); }
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () => _selectOption(i),
            child: Container(
              width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(border: Border.all(color: borderColor, width: 1), borderRadius: BorderRadius.circular(12), color: fillColor),
              child: Row(children: [
                Expanded(child: Text(q.optionsEn[i], style: const TextStyle(color: Colors.white, fontSize: 13.5))),
                if (_showExplanation && isCorrect) const Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 18),
                if (_showExplanation && isSelected && !isCorrect) const Icon(Icons.cancel, color: Color(0xFFE57373), size: 18),
              ]),
            ),
          ),
        );
      }),
      if (_showExplanation) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: c.gold.withAlpha(20), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.gold.withAlpha(90))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(q.explanationEn, style: TextStyle(color: Colors.white.withAlpha(220), fontSize: 12.5, height: 1.6)),
            const SizedBox(height: 6),
            Text(q.explanationAm, style: TextStyle(color: Colors.white.withAlpha(160), fontSize: 11.5, fontStyle: FontStyle.italic, height: 1.6)),
          ]),
        ),
        const SizedBox(height: 24),
        _primaryButton(c, 'Continue', _next),
      ],
    ]),
  );

  Widget _selfScreeningStep(AppColors c, SelfScreeningPrompt prompt) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
      Text('FOR YOU — ${_step - 3} OF 2', style: TextStyle(color: c.goldText, fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w700)),
      const SizedBox(height: 16),
      Text(prompt.textEn, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, height: 1.4)),
      const SizedBox(height: 4),
      Text(prompt.textAm, style: TextStyle(color: Colors.white.withAlpha(180), fontSize: 13, fontStyle: FontStyle.italic)),
      const SizedBox(height: 8),
      Text('Just for your own awareness — saved privately to your journal.\nለራስዎ ግንዛቤ ብቻ — በሚስጥር ወደ ማስታወሻዎ ይቀመጣል።',
          style: TextStyle(color: Colors.white.withAlpha(120), fontSize: 11, height: 1.5)),
      const SizedBox(height: 20),
      TextField(
        controller: _answerCtrl, maxLines: 4, style: const TextStyle(color: Colors.white, fontSize: 13.5),
        decoration: InputDecoration(
          hintText: 'Write as much or as little as you like…', hintStyle: TextStyle(color: Colors.white.withAlpha(90)),
          filled: true, fillColor: Colors.white.withAlpha(15),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white24)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white24)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.gold, width: 1.5)),
        ),
      ),
      const SizedBox(height: 24),
      _primaryButton(c, _step == 5 ? 'Finish' : 'Continue', () => _saveSelfAnswerAndNext(prompt)),
    ]),
  );

  Widget _closingStep(AppColors c) => Center(child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('☩', style: TextStyle(fontSize: 56, color: Color(0xFFE8C878))),
      const SizedBox(height: 24),
      const Text('Thank you. You may go in peace.', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
      const SizedBox(height: 8),
      const Text('እናመሰግናለን። በሰላም ይሂዱ።', style: TextStyle(color: Color(0xFFC9A84C), fontSize: 14, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
      const SizedBox(height: 36),
      _primaryButton(c, 'Exit', _finishAndAllowExit),
    ]),
  ));

  Widget _primaryButton(AppColors c, String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFE3C878), Color(0xFFC9A84C), Color(0xFFA98937)]), borderRadius: BorderRadius.circular(14)),
      child: Center(child: Text(label, style: const TextStyle(color: Color(0xFF1B120B), fontWeight: FontWeight.w800, fontSize: 14))),
    ),
  );
}
