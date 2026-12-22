import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'config.dart';
import 'models.dart';
import 'services/api_service.dart';
import 'services/profile_store.dart';

class AppState extends ChangeNotifier {
  final ApiService _api;
  final ProfileStore _store;

  AppState(this._api, this._store);

  // ── Profile ────────────────────────────────────────────────────────────────

  Nutzerprofil _nutzerprofil = const Nutzerprofil();
  Nutzerprofil get nutzerprofil => _nutzerprofil;

  Future<void> loadProfile() async {
    try {
      _nutzerprofil = await _store.load();
    } catch (_) {
      _profileError =
          'Dein Profil konnte nicht geladen werden. Prüfe deine Allergien.';
    }
    notifyListeners();
  }

  /// Gesetzt, wenn das gespeicherte Profil nicht lesbar war.
  String? _profileError;
  String? get profileError => _profileError;

  /// Liefert `false`, wenn das Speichern auf dem Gerät scheitert.
  Future<bool> updateProfile(Nutzerprofil profile) async {
    try {
      await _store.save(profile);
    } catch (_) {
      return false;
    }
    _nutzerprofil = profile;
    _profileError = null;
    notifyListeners();
    return true;
  }

  // ── Active chat ────────────────────────────────────────────────────────────

  String? _conversationId;

  final List<ChatMessage> _messages = [];
  bool _isChatLoading = false;
  String? _chatError;

  /// Accumulates streaming text while the assistant is responding.
  /// Null when not streaming. UI should show a live bubble when non-null.
  String? _streamingText;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isChatLoading => _isChatLoading;
  String? get chatError => _chatError;
  String? get conversationId => _conversationId;
  String? get streamingText => _streamingText;

  Future<void> sendMessage(String text, {File? imageFile}) async {
    if (text.trim().isEmpty && imageFile == null) return;

    if (!Config.hasServer) {
      _chatError = Config.serverMissing;
      notifyListeners();
      return;
    }

    _chatError = null;
    _conversationId ??= _generateUuid();

    _messages.add(
      ChatMessage(
        role: ChatRole.user,
        text: text.trim(),
        imageFile: imageFile,
        timestamp: DateTime.now(),
      ),
    );

    _isChatLoading = true;
    _streamingText = '';
    notifyListeners();

    final buffer = StringBuffer();

    try {
      await for (final chunk in _api.chatStream(
        messages: _messages,
        profil: _nutzerprofil,
        conversationId: _conversationId,
      )) {
        buffer.write(chunk);
        _streamingText = buffer.toString();
        notifyListeners();
      }

      final (cleanReply, assessment) = _parseReply(buffer.toString());
      _messages.add(
        ChatMessage(
          role: ChatRole.assistant,
          text: cleanReply,
          assessment: assessment,
          timestamp: DateTime.now(),
        ),
      );
    } catch (e) {
      _chatError = e.toString();
      _messages.removeLast();
    } finally {
      _streamingText = null;
      _isChatLoading = false;
      notifyListeners();
    }
  }

  void clearChat() {
    _messages.clear();
    _chatError = null;
    _conversationId = null;
    _streamingText = null;
    notifyListeners();
  }

  // ── Conversation history ───────────────────────────────────────────────────

  List<Conversation> _conversations = [];
  bool _isLoadingConversations = false;

  List<Conversation> get conversations => List.unmodifiable(_conversations);
  bool get isLoadingConversations => _isLoadingConversations;

  Future<void> loadConversations() async {
    if (!Config.hasServer) return;
    _isLoadingConversations = true;
    notifyListeners();
    try {
      _conversations = await _api.getConversations();
    } catch (_) {
      // Non-fatal — list stays empty
    } finally {
      _isLoadingConversations = false;
      notifyListeners();
    }
  }

  Future<void> loadConversation(String id) async {
    _isChatLoading = true;
    _chatError = null;
    notifyListeners();
    try {
      final msgs = await _api.getConversation(id);
      _messages.clear();
      _messages.addAll(msgs);
      _conversationId = id;
    } catch (e) {
      _chatError = e.toString();
    } finally {
      _isChatLoading = false;
      notifyListeners();
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  /// Strips the assessment XML block from the reply and parses it.
  static (String, Gerichtsbewertung?) _parseReply(String fullReply) {
    final match = RegExp(
      r'<assessment>(.*?)</assessment>',
      dotAll: true,
    ).firstMatch(fullReply);

    if (match == null) return (fullReply.trim(), null);

    final clean = fullReply.replaceAll(match.group(0)!, '').trim();
    try {
      final aj = jsonDecode(match.group(1)!) as Map<String, dynamic>;
      final fitStr = (aj['fit'] as String? ?? 'low').toLowerCase();
      final fit = switch (fitStr) {
        'high' => FitLevel.high,
        'medium' => FitLevel.medium,
        _ => FitLevel.low,
      };
      return (
        clean,
        Gerichtsbewertung(
          fit: fit,
          confidence: (aj['confidence'] as num? ?? 0).toInt(),
          reasons: List<String>.from(aj['reasons'] ?? []),
          warnings: List<String>.from(aj['warnings'] ?? []),
        ),
      );
    } catch (_) {
      return (clean, null);
    }
  }

  static String _generateUuid() {
    final rng = Random.secure();
    final b = List<int>.generate(16, (_) => rng.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    String hex(List<int> bytes) =>
        bytes.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${hex(b.sublist(0, 4))}-${hex(b.sublist(4, 6))}'
        '-${hex(b.sublist(6, 8))}-${hex(b.sublist(8, 10))}'
        '-${hex(b.sublist(10))}';
  }
}
