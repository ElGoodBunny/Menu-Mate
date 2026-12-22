import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';
import 'pill_chip.dart';

class TagInputField extends StatefulWidget {
  final List<String> tags;
  final Function(List<String>) onTagsChanged;
  final String hintText;
  final Color? chipColor;

  const TagInputField({
    super.key,
    required this.tags,
    required this.onTagsChanged,
    this.hintText = 'Hinzufügen...',
    this.chipColor,
  });

  @override
  State<TagInputField> createState() => _TagInputFieldState();
}

class _TagInputFieldState extends State<TagInputField> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _addTag() {
    final text = _controller.text.trim();
    if (text.isNotEmpty && !widget.tags.contains(text)) {
      widget.onTagsChanged([...widget.tags, text]);
      _controller.clear();
    }
  }

  void _removeTag(String tag) {
    widget.onTagsChanged(widget.tags.where((t) => t != tag).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.tags.isNotEmpty) ...[
          Wrap(
            children: widget.tags
                .map((tag) => PillChip(
                      label: tag,
                      color: widget.chipColor,
                      onDelete: () => _removeTag(tag),
                    ))
                .toList(),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                style: GoogleFonts.inter(fontSize: 14, color: AppColors.text),
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  isDense: true,
                ),
                onSubmitted: (_) => _addTag(),
                textInputAction: TextInputAction.done,
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _addTag,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 18),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
