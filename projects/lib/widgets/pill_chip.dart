import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';

class PillChip extends StatelessWidget {
  final String label;
  final VoidCallback? onDelete;
  final Color? color;

  const PillChip({super.key, required this.label, this.onDelete, this.color});

  @override
  Widget build(BuildContext context) {
    final accent = color ?? AppColors.primary;
    final bg = accent.withValues(alpha: 0.08);

    return Container(
      margin: const EdgeInsets.only(right: 6, bottom: 6),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onDelete,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: accent.withValues(alpha: 0.9),
                  ),
                ),
                if (onDelete != null) ...[
                  const SizedBox(width: 5),
                  Icon(Icons.close_rounded, size: 14, color: accent.withValues(alpha: 0.6)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
