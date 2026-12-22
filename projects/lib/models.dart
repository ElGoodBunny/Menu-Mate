import 'dart:io';

enum FitLevel { low, medium, high }

enum ChatRole { user, assistant }

class ChatMessage {
  final ChatRole role;
  final String text;
  final File? imageFile;
  final Gerichtsbewertung? assessment;
  final DateTime timestamp;

  const ChatMessage({
    required this.role,
    required this.text,
    this.imageFile,
    this.assessment,
    required this.timestamp,
  });
}

class Nutzerprofil {
  final List<String> allergien;
  final List<String> praeferenzen;
  final List<String> ziele;
  final String? religion;

  const Nutzerprofil({
    this.allergien = const [],
    this.praeferenzen = const [],
    this.ziele = const [],
    this.religion,
  });

  factory Nutzerprofil.fromJson(Map<String, dynamic> json) => Nutzerprofil(
        allergien: List<String>.from(json['allergien'] ?? const []),
        praeferenzen: List<String>.from(json['praeferenzen'] ?? const []),
        ziele: List<String>.from(json['ziele'] ?? const []),
        religion: json['religion'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'allergien': allergien,
        'praeferenzen': praeferenzen,
        'ziele': ziele,
        'religion': religion,
      };

  Nutzerprofil copyWith({
    List<String>? allergien,
    List<String>? praeferenzen,
    List<String>? ziele,
    String? religion,
  }) {
    return Nutzerprofil(
      allergien: allergien ?? this.allergien,
      praeferenzen: praeferenzen ?? this.praeferenzen,
      ziele: ziele ?? this.ziele,
      religion: religion ?? this.religion,
    );
  }
}

class Gerichtsbewertung {
  final FitLevel fit;
  final int confidence;
  final List<String> reasons;
  final List<String> warnings;

  const Gerichtsbewertung({
    required this.fit,
    required this.confidence,
    required this.reasons,
    required this.warnings,
  });
}

class Conversation {
  final String id;
  final String title;
  final DateTime updatedAt;
  final int messageCount;

  const Conversation({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.messageCount,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
        id: json['id'] as String,
        title: json['title'] as String,
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        messageCount: json['messageCount'] as int,
      );
}
