import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models.dart';
import 'auth_service.dart';

// All calls go to the C# backend which holds the OpenAI key.
// The Firebase JWT is attached to every request.
class ApiService {
  final String baseUrl;
  final AuthService _auth;

  ApiService({required this.baseUrl, required AuthService auth}) : _auth = auth;

  Future<Map<String, String>> _headers() async {
    final token = await _auth.getIdToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ── Menu Analysis ──────────────────────────────────────────────────────────

  Future<Gerichtsbewertung> assessMenuText({
    required String menuText,
    required Nutzerprofil profile,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/analyze'),
      headers: await _headers(),
      body: jsonEncode({
        'menuText': menuText,
        'profil': {
          'allergien': profile.allergien,
          'praeferenzen': profile.praeferenzen,
          'ziele': profile.ziele,
          'religion': profile.religion,
        },
      }),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('API Fehler ${res.statusCode}: ${res.body}');
    }

    final json = jsonDecode(res.body);
    final fitStr = (json['fit'] as String).toLowerCase();
    final fit = switch (fitStr) {
      'high' => FitLevel.high,
      'medium' => FitLevel.medium,
      _ => FitLevel.low,
    };

    return Gerichtsbewertung(
      fit: fit,
      confidence: (json['confidence'] as num).toInt(),
      reasons: List<String>.from(json['reasons'] ?? []),
      warnings: List<String>.from(json['warnings'] ?? []),
    );
  }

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
      req.headers.addAll(await _headers());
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
      headers: await _headers(),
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
      headers: await _headers(),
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

  // ── Profile ────────────────────────────────────────────────────────────────

  Future<Nutzerprofil> getProfile() async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/profile'),
      headers: await _headers(),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('API Fehler ${res.statusCode}: ${res.body}');
    }

    final json = jsonDecode(res.body);
    return Nutzerprofil(
      allergien: List<String>.from(json['allergien'] ?? []),
      praeferenzen: List<String>.from(json['praeferenzen'] ?? []),
      ziele: List<String>.from(json['ziele'] ?? []),
      religion: json['religion'] as String?,
    );
  }

  Future<void> saveProfile(Nutzerprofil profile) async {
    final res = await http.put(
      Uri.parse('$baseUrl/api/profile'),
      headers: await _headers(),
      body: jsonEncode({
        'allergien': profile.allergien,
        'praeferenzen': profile.praeferenzen,
        'ziele': profile.ziele,
        'religion': profile.religion,
      }),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('API Fehler ${res.statusCode}: ${res.body}');
    }
  }
}
