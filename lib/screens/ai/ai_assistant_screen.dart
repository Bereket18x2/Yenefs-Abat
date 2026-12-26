import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

class AiAssistantScreen extends StatefulWidget {
  final bool isDark;
  const AiAssistantScreen({super.key, required this.isDark});
  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final List<ChatMessage> _messages = [];
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _sending = false;
  bool _loaded = false;
  int? _remainingToday;
  /// The backend said the assistant is off (HTTP 503 "Assistant disabled")
  /// or not available for this account (403). Remembered for a day so the
  /// user isn't invited to type a question that cannot be answered.
  bool _unavailable = false;
  static const _unavailableKey = 'ai_assistant_unavailable_at';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final settings = await AccountPreferences.load();
    final at = settings.getInt(_unavailableKey);
    _unavailable = at != null && DateTime.now().millisecondsSinceEpoch - at < const Duration(hours: 24).inMilliseconds;
    final prefs = await ProtectedStore.load();
    final raw = prefs.getString('ai_chat_history');
    if (raw != null) {
      final list = jsonDecode(raw) as List;
      _messages.addAll(list.map((e) => ChatMessage.fromJson(e)));
    }
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _persist() async {
    final prefs = await ProtectedStore.load();
    await prefs.setString('ai_chat_history', jsonEncode(_messages.map((m) => m.toJson()).toList()));
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _sending) return;
    final capped = trimmed.length > 500 ? trimmed.substring(0, 500) : trimmed;
    final history = List<ChatMessage>.from(_messages);
    setState(() {
      _messages.add(ChatMessage(role: 'user', text: capped, timestamp: DateTime.now()));
      _sending = true;
    });
    _inputCtrl.clear();
    _scrollToEnd();
    final result = await GeminiService.ask(history, capped);
    if (!mounted) return;
    if (result.kind == AiResultKind.disabled || result.kind == AiResultKind.ineligible) {
      // Nothing was answered: drop the question rather than store it.
      final settings = await AccountPreferences.load();
      await settings.setInt(_unavailableKey, DateTime.now().millisecondsSinceEpoch);
      if (!mounted) return;
      setState(() { _messages.removeLast(); _sending = false; _unavailable = true; _inputCtrl.text = capped; });
      return;
    }
    if (result.kind != AiResultKind.ok) {
      setState(() { _messages.removeLast(); _sending = false; _inputCtrl.text = capped; });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.text),
        action: result.kind == AiResultKind.rateLimited ? null : SnackBarAction(label: 'Retry · ይሞክሩ', onPressed: () { if (mounted) _send(capped); })));
      return;
    }
    setState(() {
      _messages.add(ChatMessage(role: 'assistant', text: result.text, timestamp: DateTime.now()));
      _sending = false;
      if (result.questionsRemainingToday != null) _remainingToday = result.questionsRemainingToday;
    });
    await _persist();
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _checkAgain() async {
    final settings = await AccountPreferences.load();
    await settings.remove(_unavailableKey);
    if (mounted) setState(() => _unavailable = false);
  }

  Widget _unavailableView(AppColors c) => EmptyState(
    icon: Icons.volunteer_activism_outlined,
    isDark: widget.isDark,
    title: 'Senay is not available right now',
    subtitle: GeminiService.disabledMessage,
    action: Column(children: [
      PrimaryButton(
        isDark: widget.isDark,
        label: 'Find a church near you · ቤተ ክርስቲያን',
        icon: Icons.location_on_outlined,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PriestScreen(isDark: widget.isDark))),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: _checkAgain, child: const Text('Try again later · እንደገና ይሞክሩ')),
    ]),
  );

  Future<void> _confirmClear() async {
    final ok = await showConfirmDialog(context,
      isDark: widget.isDark,
      title: 'Clear this conversation?',
      message: 'Your questions and Senay\'s answers will be removed from this phone.',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (ok) await _clearHistory();
  }

  Future<void> _clearHistory() async {
    final prefs = await ProtectedStore.load();
    await prefs.remove('ai_chat_history');
    if (mounted) setState(() => _messages.clear());
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // Sensitive: FLAG_SECURE on Android + app-switcher cover (see SensitiveScreen).
  @override
  Widget build(BuildContext context) =>
      SensitiveScreen(isDark: widget.isDark, child: Builder(builder: _buildContent));

  Widget _buildContent(BuildContext context) {
    final c = AppColors(widget.isDark);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(child: Column(children: [
        AppScreenHeader(
          title: 'ሠናይ (Senay)',
          subtitle: 'Your spiritual friend & guide',
          isDark: widget.isDark,
          showBack: true,
          showBand: false,
          actions: [
            if (_messages.isNotEmpty)
              IconButton(tooltip: 'Clear conversation', onPressed: _confirmClear, icon: Icon(Icons.delete_outline, color: c.muted)),
          ],
        ),
        Container(
          width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: c.goldBg,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              'Senay is an AI helper, not a substitute for your spiritual father (የነፍስ አባት). Each question is answered on its own — Senay does not see your earlier messages. Please don\'t share confession details.\nሠናይ የAI ረዳት እንጂ የነፍስ አባትዎን አይተካም። እያንዳንዱ ጥያቄ ለብቻው ይመለሳል።',
              style: TextStyle(color: c.text, fontSize: 11, height: 1.5),
            ),
            if (GeminiService.isConfigured && _remainingToday != null) ...[
              const SizedBox(height: 6),
              Text('$_remainingToday of 5 questions left today 🕊️',
                  style: TextStyle(color: c.goldText, fontSize: 10.5, fontWeight: FontWeight.w600)),
            ],
          ]),
        ),
        Divider(color: c.border, height: 0.5),
        Expanded(
          child: !_loaded
              ? Center(child: CircularProgressIndicator(color: c.gold))
              : !GeminiService.isConfigured
                  ? _notConfigured(c)
                  : _unavailable
                  ? _unavailableView(c)
                  : _messages.isEmpty
                      ? _starterView(c)
                      : ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.all(14),
                          itemCount: _messages.length + (_sending ? 1 : 0),
                          itemBuilder: (context, i) {
                            if (i >= _messages.length) return _typingBubble(c);
                            return _bubble(c, _messages[i]);
                          },
                        ),
        ),
        if (GeminiService.isConfigured && !_unavailable) _inputRow(c),
      ])),
    );
  }

  Widget _notConfigured(AppColors c) => Center(child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      TextButton(onPressed: () => YenefsAbatApp.requestSignIn(context, destination: AiAssistantScreen(isDark: widget.isDark)), child: const Text('Sign in · ይግቡ')),
      const SizedBox(height: 16),
      Text('The assistant isn\'t available yet', style: TextStyle(fontSize: 15, color: c.muted, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
      const SizedBox(height: 8),
      Text('ረዳቱ ገና ዝግጁ አይደለም', style: TextStyle(fontSize: 13, color: c.muted, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
    ]),
  ));

  Widget _starterView(AppColors c) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Column(children: [
      const SizedBox(height: 10),
      const Text('☩', style: TextStyle(fontSize: 44)),
      const SizedBox(height: 14),
      Text('ሰላም! I\'m Senay — ask me anything about our faith 🕊️', style: TextStyle(fontSize: 16, color: c.text, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
      const SizedBox(height: 20),
      ...aiStarterQuestions.map((q) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GestureDetector(
              onTap: () => _send(q),
              child: Container(
                width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.border, width: 0.5)),
                child: Text(q, style: TextStyle(color: c.text, fontSize: 13.5)),
              ),
            ),
          )),
    ]),
  );

  Widget _bubble(AppColors c, ChatMessage m) {
    final isUser = m.role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          color: isUser ? c.gold : c.card,
          borderRadius: BorderRadius.circular(16),
          border: isUser ? null : Border.all(color: c.border, width: 0.5),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!isUser) ...[Text('☩', style: TextStyle(fontSize: 14, color: c.goldText)), const SizedBox(width: 8)],
          Flexible(child: Text(m.text,
              style: TextStyle(color: isUser ? (AppColors(widget.isDark).onGold) : c.text, fontSize: 13.5, height: 1.5))),
        ]),
      ),
    );
  }

  Widget _typingBubble(AppColors c) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border, width: 0.5)),
      child: const _AngelTypingIndicator(),
    ),
  );

  Widget _inputRow(AppColors c) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: c.hero, border: Border(top: BorderSide(color: c.border, width: 0.5))),
    child: Row(children: [
      Expanded(child: TextField(
        controller: _inputCtrl, style: TextStyle(color: c.text, fontSize: 13.5),
        minLines: 1, maxLines: 4,
        maxLength: 500,
        decoration: InputDecoration(
          hintText: 'Ask a question…', hintStyle: TextStyle(color: c.muted),
          filled: true, fillColor: c.card,
          counterStyle: TextStyle(color: c.muted, fontSize: 10),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: c.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: c.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: c.gold, width: 1.5)),
        ),
        onSubmitted: _send,
      )),
      const SizedBox(width: 10),
      GestureDetector(
        onTap: _sending ? null : () => _send(_inputCtrl.text),
        child: Container(
          width: 44, height: 44,
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFFE3C878), Color(0xFFC9A84C), Color(0xFFA98937)]),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.send, color: AppColors(widget.isDark).onGold, size: 18),
        ),
      ),
    ]),
  );
}

/// A small animated angel — a miniature of the floating companion — used
/// as the chat's "thinking" indicator: its wings flutter while a reply is
/// on its way, rather than a generic three-dot spinner.
class _AngelTypingIndicator extends StatefulWidget {
  const _AngelTypingIndicator();
  @override
  State<_AngelTypingIndicator> createState() => _AngelTypingIndicatorState();
}

class _AngelTypingIndicatorState extends State<_AngelTypingIndicator> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override
  void initState() { super.initState(); _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(); }
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) => SizedBox(
      width: 32, height: 32,
      child: CustomPaint(painter: AngelPainter(wingPhase: _c.value, haloPhase: (math.sin(_c.value * 2 * math.pi) + 1) / 2)),
    ),
  );
}
