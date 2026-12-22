import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;


// ═══════════════════════════════════════════════
// AI ASSISTANT — የነፍስ አባት አማካሪ (Spiritual Q&A Helper)
//
// General-guidance only — see the server-side system prompt and the in-UI
// disclaimer below. Never presents itself as a substitute for a real
// spiritual father. The authenticated backend holds the provider credential.
// ═══════════════════════════════════════════════

class ChatMessage {
  final String role; // 'user' | 'assistant'
  final String text;
  final DateTime timestamp;
  ChatMessage({required this.role, required this.text, required this.timestamp});
  Map<String, dynamic> toJson() => {'role': role, 'text': text, 'timestamp': timestamp.toIso8601String()};
  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    role: j['role'] ?? 'assistant',
    text: j['text'] ?? '',
    timestamp: DateTime.tryParse(j['timestamp'] ?? '') ?? DateTime.now(),
  );
}

const List<String> aiStarterQuestions = [
  'What does ንስሐ mean?',
  'Which fast are we in now?',
  'How do I prepare for confession?',
  'Who is today\'s saint?',
  'Why do we fast on Wednesdays and Fridays?',
];

enum AiResultKind { ok, notConfigured, rateLimited, offline, timeout, apiError }

class AiResult {
  final AiResultKind kind;
  final String text;
  final int? questionsRemainingToday;
  const AiResult({required this.kind, required this.text, this.questionsRemainingToday});
}

class BackendApiFailure implements Exception {
  final int status;
  const BackendApiFailure(this.status);
}

Future<Map<String, dynamic>> callBackendFunction(String endpoint, Map<String, dynamic> body) async {
  final token = await FirebaseAuth.instance.currentUser?.getIdToken();
  if (token == null) throw const BackendApiFailure(401);
  final project = Firebase.app().options.projectId;
  final response = await http.post(Uri.https('us-central1-$project.cloudfunctions.net', '/$endpoint'),
    headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
    body: jsonEncode(body),
  ).timeout(const Duration(seconds: 40));
  if (response.statusCode != 200) throw BackendApiFailure(response.statusCode);
  return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
}

class GeminiService {
  static bool get isConfigured => FirebaseAuth.instance.currentUser?.emailVerified == true;
  static const _dailyLimitMessage = "You've used today's questions. The assistant will be ready again tomorrow 🕊️ — for anything urgent, please speak with your spiritual father.\n\nዛሬ የተፈቀደልዎትን ጥያቄዎች ተጠቅመዋል። ረዳቱ ነገ እንደገና ዝግጁ ይሆናል 🕊️ — ለአስቸኳይ ጉዳይ እባክዎ የነፍስ አባትዎን ያነጋግሩ።";
  static const _offlineMessage = "You appear to be offline. Please check your connection.\n\nበመስመር ላይ አይመስሉም። እባክዎ ግንኙነትዎን ያረጋግጡ።";
  static const _timeoutMessage = "That took too long. Please try again.\n\nይህ በጣም ረጅም ጊዜ ወስዷል። እባክዎ ደግመው ይሞክሩ።";
  static const _apiErrorMessage = "Something went wrong. Please try again shortly.\n\nችግር ተፈጥሯል። እባክዎ ትንሽ ቆይተው ደግመው ይሞክሩ።";

  /// Sends [question] to Gemini with the last ~10 messages of [history] as
  /// context. Never throws — every failure mode maps to a graceful,
  /// bilingual AiResult instead.
  static Future<AiResult> ask(List<ChatMessage> history, String question) async {
    final recent = history.length > 10 ? history.sublist(history.length - 10) : history;
    try {
      final result = await callBackendFunction('ask', {'messages': [
        for (final m in recent) {'role': m.role == 'user' ? 'user' : 'model',
          'text': m.text.length > 4000 ? m.text.substring(0, 4000) : m.text},
        {'role': 'user', 'text': question},
      ]});
      return AiResult(kind: AiResultKind.ok, text: result['text'] as String,
        questionsRemainingToday: result['remaining'] as int);
    } on BackendApiFailure catch (e) {
      if (e.status == 429) {
        return const AiResult(kind: AiResultKind.rateLimited, text: _dailyLimitMessage, questionsRemainingToday: 0);
      }
    } on TimeoutException {
      return const AiResult(kind: AiResultKind.timeout, text: _timeoutMessage);
    } on http.ClientException {
      return const AiResult(kind: AiResultKind.offline, text: _offlineMessage);
    } catch (_) {
      return const AiResult(kind: AiResultKind.apiError, text: _apiErrorMessage);
    }
    return const AiResult(kind: AiResultKind.apiError, text: _apiErrorMessage);
  }
}
