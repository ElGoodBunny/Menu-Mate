import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models.dart';

// All calls go to the server, which holds the AI key.
class ApiService {
  final String baseUrl;

  ApiService({required this.baseUrl});

  static const _headers = {'Content-Type': 'application/json'};

  // ── Chat (streaming) ──────────────────────────────────────────────────────

  /// Streams raw string chunks from the backend as they arrive.
  /// The caller is responsible for joining chunks and parsing the
  /// optional assessment block at the end.
  Stream<String> chatStream({
    required List<ChatMessage> messages,
    required Nutzerprofil profil,
    String? conversationId,
  }) async* {
    // Build message list — encode images to base64 on-the-fly
    final msgList = await Future.wait(messages.map((m) async {
      final entry = <String, dynamic>{
        'role': m.role == ChatRole.user ? 'user' : 'assistant',
        'content': m.text,
      };
      if (m.imageFile != null) {
        final bytes = await m.imageFile!.readAsBytes();
        entry['imageBase64'] = base64Encode(bytes);
        entry['imageMimeType'] = 'image/jpeg';
      }
      return entry;
    }));

    final body = <String, dynamic>{
      'messages': msgList,
      'profil': {
        'allergien': profil.allergien,
        'praeferenzen': profil.praeferenzen,
        'ziele': profil.ziele,
        'religion': profil.religion,
      },
      'conversationId': ?conversationId,
    };

    final client = http.Client();
    try {
      final req = http.Request('POST', Uri.parse('$baseUrl/api/chat'));
      req.headers.addAll(_headers);
      req.body = jsonEncode(body);

      final streamed = await client.send(req);

      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        final errorBody = await streamed.stream.bytesToString();
        throw Exception('Chat API Fehler ${streamed.statusCode}: $errorBody');
      }

      // Backend sends one JSON-encoded string per line; decode each line
      await for (final line in streamed.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
        if (line.isEmpty) continue;
        yield jsonDecode(line) as String;
      }
    } finally {
      client.close();
    }
  }

  // ── Conversation history ───────────────────────────────────────────────────

  Future<List<Conversation>> getConversations() async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/chat/conversations'),
      headers: _headers,
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('API Fehler ${res.statusCode}: ${res.body}');
    }

    final list = jsonDecode(res.body) as List<dynamic>;
    return list
        .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ChatMessage>> getConversation(String id) async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/chat/conversations/$id'),
      headers: _headers,
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('API Fehler ${res.statusCode}: ${res.body}');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final msgs = json['messages'] as List<dynamic>;

    return msgs.map((m) {
      final role = (m['role'] as String) == 'user'
          ? ChatRole.user
          : ChatRole.assistant;

      Gerichtsbewertung? assessment;
      final aj = m['assessment'] as Map<String, dynamic>?;
      if (aj != null) {
        final fitStr = (aj['fit'] as String? ?? 'low').toLowerCase();
        final fit = switch (fitStr) {
          'high' => FitLevel.high,
          'medium' => FitLevel.medium,
          _ => FitLevel.low,
        };
        assessment = Gerichtsbewertung(
          fit: fit,
          confidence: (aj['confidence'] as num? ?? 0).toInt(),
          reasons: List<String>.from(aj['reasons'] ?? []),
          warnings: List<String>.from(aj['warnings'] ?? []),
        );
      }

      return ChatMessage(
        role: role,
        text: m['content'] as String,
        assessment: assessment,
        timestamp: DateTime.now(),
      );
    }).toList();
  }
}
