import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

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

enum AiResultKind { ok, notConfigured, rateLimited, offline, timeout, apiError, disabled, ineligible }

class AiResult {
  final AiResultKind kind;
  final String text;
  final int? questionsRemainingToday;
  const AiResult({required this.kind, required this.text, this.questionsRemainingToday});
}

class BackendApiFailure implements Exception {
  final int status;
  /// The server's `{"error": "…"}` text, if any. Used only to branch on
  /// known values (e.g. "Assistant disabled"); never log it.
  final String? message;
  const BackendApiFailure(this.status, [this.message]);
  @override
  String toString() => 'BackendApiFailure($status)'; // no server text in logs
}

Future<Map<String, dynamic>> callBackendFunction(String endpoint, Map<String, dynamic> body) async {
  final token = await FirebaseAuth.instance.currentUser?.getIdToken();
  if (token == null) throw const BackendApiFailure(401);
  final project = Firebase.app().options.projectId;
  final response = await http.post(Uri.https('us-central1-$project.cloudfunctions.net', '/$endpoint'),
    headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
    body: jsonEncode(body),
  ).timeout(const Duration(seconds: 40));
  if (response.statusCode != 200) {
    String? message;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map && decoded['error'] is String) message = decoded['error'] as String;
    } catch (_) { /* Non-JSON error body. */ }
    throw BackendApiFailure(response.statusCode, message);
  }
  return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
}

class GeminiService {
  static bool get isConfigured => FirebaseAuth.instance.currentUser?.emailVerified == true;
  static const _dailyLimitMessage = "You've used today's questions. The assistant will be ready again tomorrow 🕊️ — for anything urgent, please speak with your spiritual father.\n\nዛሬ የተፈቀደልዎትን ጥያቄዎች ተጠቅመዋል። ረዳቱ ነገ እንደገና ዝግጁ ይሆናል 🕊️ — ለአስቸኳይ ጉዳይ እባክዎ የነፍስ አባትዎን ያነጋግሩ።";
  static const _offlineMessage = "You appear to be offline. Please check your connection.\n\nበመስመር ላይ አይመስሉም። እባክዎ ግንኙነትዎን ያረጋግጡ።";
  static const _timeoutMessage = "That took too long. Please try again.\n\nይህ በጣም ረጅም ጊዜ ወስዷል። እባክዎ ደግመው ይሞክሩ።";
  static const _apiErrorMessage = "Something went wrong. Please try again shortly.\n\nችግር ተፈጥሯል። እባክዎ ትንሽ ቆይተው ደግመው ይሞክሩ።";

  static const disabledMessage = "Senay isn't available right now. For questions about faith, confession or your spiritual life, please speak with your spiritual father or a priest at your local church.\n\nሠናይ በአሁኑ ጊዜ አይገኝም። ስለ እምነት፣ ንስሐ ወይም መንፈሳዊ ሕይወትዎ ጥያቄ ካለዎት የነፍስ አባትዎን ወይም በአቅራቢያዎ ያለ ካህን ያነጋግሩ።";
  static const _ineligibleMessage = "Senay isn't available for this account. Please speak with your spiritual father or a priest at your local church.\n\nሠናይ ለዚህ መለያ አይገኝም። እባክዎ የነፍስ አባትዎን ወይም ካህን ያነጋግሩ።";
  static const _signInAgainMessage = "Please sign in again and retry.\n\nእባክዎ እንደገና ይግቡና ይሞክሩ።";

  /// Sends only [question] — a single turn. The backend answers each
  /// question on its own (Phase 1.1 contract), so earlier messages are not
  /// sent; [history] is accepted for API compatibility and ignored.
  /// Never throws — every failure maps to a bilingual AiResult.
  static Future<AiResult> ask(List<ChatMessage> history, String question) async {
    try {
      final result = await callBackendFunction('ask', {'messages': [
        {'role': 'user', 'text': question},
      ]});
      return AiResult(kind: AiResultKind.ok, text: result['text'] as String,
        questionsRemainingToday: result['remaining'] as int?);
    } on BackendApiFailure catch (e) {
      switch (e.status) {
        case 404:
          return const AiResult(kind: AiResultKind.apiError, text: 'Senay is unavailable on this server. Please try later or speak with your priest.\nሠናይ አሁን አይገኝም። ቆይተው ይሞክሩ ወይም ካህንዎን ያነጋግሩ።');
        case 429:
          return const AiResult(kind: AiResultKind.rateLimited, text: _dailyLimitMessage, questionsRemainingToday: 0);
        case 503 when e.message == 'Assistant disabled':
          return const AiResult(kind: AiResultKind.disabled, text: disabledMessage);
        case 403:
          return const AiResult(kind: AiResultKind.ineligible, text: _ineligibleMessage);
        case 401:
          return const AiResult(kind: AiResultKind.apiError, text: _signInAgainMessage);
        default:
          return const AiResult(kind: AiResultKind.apiError, text: _apiErrorMessage);
      }
    } on TimeoutException {
      return const AiResult(kind: AiResultKind.timeout, text: _timeoutMessage);
    } on http.ClientException {
      return const AiResult(kind: AiResultKind.offline, text: _offlineMessage);
    } on SocketException {
      return const AiResult(kind: AiResultKind.offline, text: _offlineMessage);
    } catch (_) {
      return const AiResult(kind: AiResultKind.apiError, text: _apiErrorMessage);
    }
  }
}
