import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../main.dart';
import '../models.dart';
import '../widgets/fit_badge.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller     = TextEditingController();
  final _scrollController = ScrollController();
  final _imagePicker    = ImagePicker();
  final _textRecognizer = TextRecognizer();

  File?   _pendingImage;
  bool    _isOcrProcessing = false;
  String  _pendingOcrText  = '';

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    Navigator.pop(context);
    final pickedFile = await _imagePicker.pickImage(
      source: source, maxWidth: 1920, maxHeight: 1080, imageQuality: 85,
    );
    if (pickedFile == null) return;

    setState(() { _pendingImage = File(pickedFile.path); _isOcrProcessing = true; });

    String ocrText = '';
    try {
      final recognized = await _textRecognizer.processImage(InputImage.fromFile(_pendingImage!));
      ocrText = recognized.text;
    } catch (_) {}

    _pendingOcrText = ocrText;
    if (mounted) setState(() => _isOcrProcessing = false);
  }

  Future<void> _send() async {
    final text    = _controller.text.trim();
    final image   = _pendingImage;
    final ocrText = _pendingOcrText;
    if (text.isEmpty && image == null) return;

    _controller.clear();
    setState(() { _pendingImage = null; _pendingOcrText = ''; });

    await context.read<AppState>().sendMessage(
      _buildAiContent(text, image, ocrText),
      imageFile: image,
    );
    _scrollToBottom();
  }

  String _buildAiContent(String userText, File? image, String ocrText) {
    if (image == null) return userText;
    final buf = StringBuffer();
    if (userText.isNotEmpty) { buf.writeln(userText); }
    buf.writeln('[Ich habe eine Menükarte fotografiert.]');
    if (ocrText.isNotEmpty) {
      buf.writeln('[Erkannter Text:\n$ocrText]');
    } else {
      buf.writeln('[Kein Text erkannt.]');
    }
    return buf.toString().trim();
  }

  void _showImageSheet() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 32, height: 3, margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
              _SheetTile(
                icon: Icons.camera_alt_rounded,
                title: 'Kamera',
                subtitle: 'Menü fotografieren',
                onTap: () => _pickImage(ImageSource.camera),
              ),
              _SheetTile(
                icon: Icons.photo_library_rounded,
                title: 'Galerie',
                subtitle: 'Foto auswählen',
                onTap: () => _pickImage(ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state    = context.watch<AppState>();
    final messages = state.messages;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: _buildAppBar(state),
      drawer: _ConversationDrawer(onLoadConversation: (id) async {
        await context.read<AppState>().loadConversation(id);
      }),
      onDrawerChanged: (isOpen) {
        if (isOpen) context.read<AppState>().loadConversations();
      },
      body: Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? _EmptyState(onImageTap: _showImageSheet)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    itemCount: messages.length + (state.isChatLoading ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == messages.length) {
                        final streaming = state.streamingText;
                        if (streaming != null && streaming.isNotEmpty) {
                          return _StreamingBubble(text: streaming);
                        }
                        return const _TypingIndicator();
                      }
                      return _MessageBubble(message: messages[i]);
                    },
                  ),
          ),
          if (state.chatError != null) _ErrorBanner(message: state.chatError!),
          if (_pendingImage != null || _isOcrProcessing) _ImagePreview(
            image: _pendingImage,
            isProcessing: _isOcrProcessing,
            onRemove: () => setState(() { _pendingImage = null; _pendingOcrText = ''; }),
          ),
          _InputBar(
            controller: _controller,
            isLoading: state.isChatLoading || _isOcrProcessing,
            onImageTap: _showImageSheet,
            onSend: _send,
          ),
        ],
      ),
    );
  }

  AppBar _buildAppBar(AppState state) {
    return AppBar(
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu_rounded),
          tooltip: 'Gespräche',
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'MenuMate',
            style: GoogleFonts.inter(
              fontSize: 16, fontWeight: FontWeight.w700,
              color: AppColors.text, letterSpacing: -0.3,
            ),
          ),
          Text(
            'KI-Assistent',
            style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
      actions: [
        if (state.messages.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Neuer Chat',
            onPressed: () => context.read<AppState>().clearChat(),
          ),
      ],
    );
  }
}

// ── Empty state / Home ───────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final VoidCallback onImageTap;
  const _EmptyState({required this.onImageTap});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeroCard(),
          const SizedBox(height: 22),
          Text(
            'Was möchtest du tun?',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ActionTile(
                  icon: Icons.add_a_photo_rounded,
                  gradient: [const Color(0xFF0D9488), const Color(0xFF0891B2)],
                  title: 'Menü scannen',
                  subtitle: 'Karte fotografieren & direkt analysieren',
                  onTap: onImageTap,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionTile(
                  icon: Icons.psychology_rounded,
                  gradient: [const Color(0xFF7C3AED), const Color(0xFF4F46E5)],
                  title: 'Frage stellen',
                  subtitle: 'Passt dieses Gericht zu mir?',
                  onTap: () {},
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            'Schnellfragen',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 10),
          _SuggestionList(),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D9488), Color(0xFF0C6B62)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.restaurant_menu_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MenuMate',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    'KI-Ernährungsassistent',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Hallo! Ich helfe dir,\ndas Richtige zu essen. 🍽️',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.3,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Frag mich ob ein Gericht zu deinen Allergien oder Zielen passt — oder fotografiere einfach die Menükarte.',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.78),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final List<Color> gradient;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.gradient,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: const Border.fromBorderSide(BorderSide(color: AppColors.border)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionList extends StatelessWidget {
  static const _items = [
    ('Kann ich Pad Thai essen?',       Icons.ramen_dining_rounded),
    ('Welche Pizza ist für mich?',     Icons.local_pizza_rounded),
    ('Ist Sushi sicher für mich?',     Icons.set_meal_rounded),
    ('Low-Carb Optionen im Restaurant?', Icons.eco_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _items.map((item) {
        final (label, icon) = item;
        return _SuggestionRow(label: label, icon: icon);
      }).toList(),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  final String label;
  final IconData icon;
  const _SuggestionRow({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.read<AppState>().sendMessage(label),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: const Border.fromBorderSide(BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.text,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

// ── Shared markdown stylesheet ────────────────────────────────────────────────

MarkdownStyleSheet _assistantMarkdownStyle() => MarkdownStyleSheet(
  p: GoogleFonts.inter(fontSize: 14, color: AppColors.text, height: 1.55),
  strong: GoogleFonts.inter(
      fontSize: 14, color: AppColors.text,
      fontWeight: FontWeight.w700, height: 1.55),
  em: GoogleFonts.inter(
      fontSize: 14, color: AppColors.text,
      fontStyle: FontStyle.italic, height: 1.55),
  h1: GoogleFonts.inter(
      fontSize: 18, color: AppColors.text,
      fontWeight: FontWeight.w700, height: 1.4),
  h2: GoogleFonts.inter(
      fontSize: 16, color: AppColors.text,
      fontWeight: FontWeight.w700, height: 1.4),
  h3: GoogleFonts.inter(
      fontSize: 15, color: AppColors.text,
      fontWeight: FontWeight.w600, height: 1.4),
  code: GoogleFonts.sourceCodePro(
      fontSize: 13, color: AppColors.text,
      backgroundColor: AppColors.surfaceAlt),
  codeblockDecoration: BoxDecoration(
    color: AppColors.surfaceAlt,
    borderRadius: BorderRadius.circular(8),
    border: Border.all(color: AppColors.border),
  ),
  codeblockPadding: const EdgeInsets.all(12),
  blockquote: GoogleFonts.inter(
      fontSize: 14, color: AppColors.textMuted,
      fontStyle: FontStyle.italic, height: 1.55),
  blockquoteDecoration: BoxDecoration(
    border: const Border(
        left: BorderSide(color: AppColors.primary, width: 3)),
    color: AppColors.primaryLight.withValues(alpha: 0.25),
  ),
  blockquotePadding:
      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  listBullet: GoogleFonts.inter(
      fontSize: 14, color: AppColors.textSec, height: 1.55),
  a: GoogleFonts.inter(
      fontSize: 14, color: AppColors.primary,
      decoration: TextDecoration.underline, height: 1.55),
  horizontalRuleDecoration: const BoxDecoration(
    border: Border(bottom: BorderSide(color: AppColors.border)),
  ),
);

// ── Message bubble ────────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatRole.user;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[_BotAvatar(), const SizedBox(width: 8)],
          Flexible(
            child: isUser
                ? _UserBubble(message: message)
                : _AssistantBubble(message: message),
          ),
        ],
      ),
    );
  }
}

class _BotAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.restaurant_menu_rounded, color: AppColors.primary, size: 14),
    );
  }
}

class _UserBubble extends StatelessWidget {
  final ChatMessage message;
  const _UserBubble({required this.message});

  static String _displayText(String text) => text
      .replaceAll(RegExp(r'\[Ich habe eine Menükarte fotografiert\.\]\n?'), '')
      .replaceAll(RegExp(r'\[Erkannter Text:.*?\]\n?', dotAll: true), '')
      .replaceAll(RegExp(r'\[Kein Text erkannt\.\]\n?'), '')
      .trim();

  @override
  Widget build(BuildContext context) {
    final display = _displayText(message.text);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.only(
            topLeft:     Radius.circular(18),
            topRight:    Radius.circular(18),
            bottomLeft:  Radius.circular(18),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.imageFile != null)
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18), topRight: Radius.circular(18),
                ),
                child: Image.file(message.imageFile!,
                    width: double.infinity, height: 150, fit: BoxFit.cover),
              ),
            if (display.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
                child: Text(
                  display,
                  style: GoogleFonts.inter(fontSize: 14, color: Colors.white, height: 1.45),
                ),
              )
            else if (message.imageFile != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 8, 13, 10),
                child: Text(
                  'Menükarte analysieren',
                  style: GoogleFonts.inter(
                      fontSize: 13, color: Colors.white70, fontStyle: FontStyle.italic),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AssistantBubble extends StatelessWidget {
  final ChatMessage message;
  const _AssistantBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final assessment = message.assessment;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.only(
            topLeft:     Radius.circular(4),
            topRight:    Radius.circular(18),
            bottomLeft:  Radius.circular(18),
            bottomRight: Radius.circular(18),
          ),
          border: const Border.fromBorderSide(BorderSide(color: AppColors.border)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.text.isNotEmpty)
              MarkdownBody(
                data: message.text,
                styleSheet: _assistantMarkdownStyle(),
                softLineBreak: true,
                shrinkWrap: true,
              ),
            if (assessment != null) ...[
              if (message.text.isNotEmpty) const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              FitBadge(fit: assessment.fit, confidence: assessment.confidence),
              if (assessment.warnings.isNotEmpty) ...[
                const SizedBox(height: 10),
                _AssessmentList(
                  icon: Icons.warning_amber_rounded,
                  color: const Color(0xFFD97706),
                  items: assessment.warnings,
                ),
              ],
              if (assessment.reasons.isNotEmpty) ...[
                const SizedBox(height: 8),
                _AssessmentList(
                  icon: Icons.check_circle_outline_rounded,
                  color: const Color(0xFF16A34A),
                  items: assessment.reasons,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _AssessmentList extends StatelessWidget {
  final IconData icon;
  final Color color;
  final List<String> items;
  const _AssessmentList({required this.icon, required this.color, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items.map((item) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                item,
                style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSec, height: 1.45),
              ),
            ),
          ],
        ),
      )).toList(),
    );
  }
}

// ── Streaming bubble ──────────────────────────────────────────────────────────

class _StreamingBubble extends StatelessWidget {
  final String text;
  const _StreamingBubble({required this.text});

  /// Strip any in-progress or complete assessment block so raw JSON
  /// doesn't flash on screen while the model is still generating it.
  static String _visible(String raw) {
    // Complete block — remove entirely
    var t = raw.replaceAll(
        RegExp(r'<assessment>.*?</assessment>', dotAll: true), '');
    // Partial block (opening tag seen, closing not yet arrived)
    final idx = t.indexOf('<assessment>');
    if (idx != -1) t = t.substring(0, idx);
    return t.trim();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible(text);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _BotAvatar(),
          const SizedBox(width: 8),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.82),
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(18),
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                  ),
                  border: const Border.fromBorderSide(
                      BorderSide(color: AppColors.border)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: visible.isEmpty
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.primary),
                      )
                    : MarkdownBody(
                        data: visible,
                        styleSheet: _assistantMarkdownStyle(),
                        softLineBreak: true,
                        shrinkWrap: true,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Typing indicator ──────────────────────────────────────────────────────────

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _BotAvatar(),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4), topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18), bottomRight: Radius.circular(18),
              ),
              border: const Border.fromBorderSide(BorderSide(color: AppColors.border)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) => _Dot(ctrl: _ctrl, delay: i * 0.22)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final AnimationController ctrl;
  final double delay;
  const _Dot({required this.ctrl, required this.delay});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final t = ((ctrl.value - delay) % 1.0).clamp(0.0, 1.0);
        final opacity = (t < 0.5 ? t * 2 : (1 - t) * 2).clamp(0.25, 1.0);
        return Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: opacity),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }
}

// ── Supporting widgets ────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(fontSize: 13, color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  final File? image;
  final bool isProcessing;
  final VoidCallback onRemove;
  const _ImagePreview({required this.image, required this.isProcessing, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: const Border.fromBorderSide(BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: image != null
                ? Image.file(image!, width: 48, height: 48, fit: BoxFit.cover)
                : const SizedBox(
                    width: 48, height: 48,
                    child: Center(child: SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isProcessing ? 'Text wird erkannt...' : 'Menükarte angehängt',
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textSec),
            ),
          ),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close_rounded, size: 16, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _SheetTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _SheetTile({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: AppColors.primary, size: 18),
      ),
      title: Text(title, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
      subtitle: Text(subtitle, style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMuted)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      onTap: onTap,
    );
  }
}

// ── Input bar ─────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isLoading;
  final VoidCallback onImageTap;
  final VoidCallback onSend;

  const _InputBar({
    required this.controller,
    required this.isLoading,
    required this.onImageTap,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.fromLTRB(12, 10, 12, bottom + 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Image button
          _IconBtn(
            icon: Icons.add_photo_alternate_outlined,
            onTap: isLoading ? null : onImageTap,
          ),
          const SizedBox(width: 8),

          // Text field
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(22),
                border: const Border.fromBorderSide(BorderSide(color: AppColors.border)),
              ),
              child: TextField(
                controller: controller,
                maxLines: 4,
                minLines: 1,
                style: GoogleFonts.inter(fontSize: 14, color: AppColors.text),
                decoration: InputDecoration(
                  hintText: 'Frage oder Menütext...',
                  hintStyle: GoogleFonts.inter(fontSize: 14, color: AppColors.textMuted),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  filled: false,
                ),
                textInputAction: TextInputAction.newline,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Send / loading
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.center,
              children: [...previous, ?current],
            ),
            child: isLoading
                ? const SizedBox(
                    key: ValueKey('loading'),
                    width: 40, height: 40,
                    child: Center(child: SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5,
                            color: AppColors.primary))),
                  )
                : _SendBtn(key: const ValueKey('send'), onTap: onSend),
          ),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _IconBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: onTap == null ? AppColors.surfaceAlt : AppColors.primaryLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon,
          color: onTap == null ? AppColors.textMuted : AppColors.primary, size: 20),
      ),
    );
  }
}

class _SendBtn extends StatelessWidget {
  final VoidCallback onTap;
  const _SendBtn({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 20),
      ),
    );
  }
}

// ── Conversation history drawer ───────────────────────────────────────────────

class _ConversationDrawer extends StatelessWidget {
  final Future<void> Function(String id) onLoadConversation;
  const _ConversationDrawer({required this.onLoadConversation});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
              child: Row(
                children: [
                  Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(Icons.chat_bubble_outline_rounded,
                        color: AppColors.primary, size: 16),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Gespräche',
                    style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w700,
                      color: AppColors.text, letterSpacing: -0.2,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20,
                        color: AppColors.textMuted),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // ── New chat button ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    context.read<AppState>().clearChat();
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Neuer Chat'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),

            const Divider(height: 1),

            // ── Conversation list ────────────────────────────────────────────
            if (state.isLoadingConversations)
              const Expanded(
                child: Center(
                  child: SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else if (state.conversations.isEmpty)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.history_rounded,
                            size: 36, color: AppColors.textMuted.withValues(alpha: 0.5)),
                        const SizedBox(height: 12),
                        Text(
                          'Noch keine Gespräche',
                          style: GoogleFonts.inter(
                            fontSize: 14, color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: state.conversations.length,
                  itemBuilder: (_, i) {
                    final conv = state.conversations[i];
                    final isActive = conv.id == state.conversationId;
                    return _ConversationTile(
                      conversation: conv,
                      isActive: isActive,
                      onTap: () async {
                        Navigator.pop(context);
                        await onLoadConversation(conv.id);
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final Conversation conversation;
  final bool isActive;
  final VoidCallback onTap;
  const _ConversationTile({
    required this.conversation,
    required this.isActive,
    required this.onTap,
  });

  static String _relativeDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays == 0) return 'Heute';
    if (diff.inDays == 1) return 'Gestern';
    if (diff.inDays < 7) return 'Vor ${diff.inDays} Tagen';
    return '${date.day}.${date.month}.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryLight : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primary.withValues(alpha: 0.15)
                    : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                Icons.chat_rounded,
                size: 16,
                color: isActive ? AppColors.primary : AppColors.textMuted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.title,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                      color: AppColors.text,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_relativeDate(conversation.updatedAt)} · '
                    '${conversation.messageCount} Nachrichten',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
