import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models.dart';

class LlmService {
  final String apiKey;
  final String model;
  final String baseUrl;

  LlmService({
    required this.apiKey,
    this.model = "gpt-4o-mini",
    this.baseUrl = "https://api.openai.com/v1/chat/completions",
  });

  Future<Gerichtsbewertung> assessMenuText({
    required String menuText,
    required Nutzerprofil profile,
  }) async {
    final system = """
Du bist MenuMate. Bewerte wie gut ein Gericht zum Profil passt.
Antworte NUR als JSON:
{"fit":"low|medium|high","confidence":0-100,"reasons":[...],"warnings":[...]}
""";

    final user =
        """
Profil:
Allergien: ${profile.allergien.join(", ")}
Präferenzen: ${profile.praeferenzen.join(", ")}
Ziele: ${profile.ziele.join(", ")}
Religion: ${profile.religion ?? "Keine"}

Menütext:
$menuText
""";

    final body = {
      "model": model,
      "messages": [
        {"role": "system", "content": system},
        {"role": "user", "content": user},
      ],
      "temperature": 0.2,
    };

    final res = await http.post(
      Uri.parse(baseUrl),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $apiKey",
      },
      body: jsonEncode(body),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception("API Fehler ${res.statusCode}: ${res.body}");
    }

    final decoded = jsonDecode(res.body);
    final content = decoded["choices"][0]["message"]["content"] as String;

    final jsonMap = jsonDecode(content);

    final fitStr = (jsonMap["fit"] as String).toLowerCase();
    final fit = switch (fitStr) {
      "high" => FitLevel.high,
      "medium" => FitLevel.medium,
      _ => FitLevel.low,
    };

    return Gerichtsbewertung(
      fit: fit,
      confidence: (jsonMap["confidence"] as num).toInt(),
      reasons: List<String>.from(jsonMap["reasons"] ?? const []),
      warnings: List<String>.from(jsonMap["warnings"] ?? const []),
    );
  }
}
