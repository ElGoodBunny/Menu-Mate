import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:projects/models.dart';

class FitBadge extends StatelessWidget {
  final FitLevel fit;
  final int confidence;

  const FitBadge({super.key, required this.fit, required this.confidence});

  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = switch (fit) {
      FitLevel.high   => ('Passt gut',        const Color(0xFF16A34A), const Color(0xFFF0FDF4)),
      FitLevel.medium => ('Eingeschränkt',     const Color(0xFFD97706), const Color(0xFFFFFBEB)),
      FitLevel.low    => ('Nicht geeignet',    const Color(0xFFDC2626), const Color(0xFFFEF2F2)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          Container(width: 1, height: 12, color: color.withValues(alpha: 0.3)),
          const SizedBox(width: 8),
          Text(
            '$confidence%',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: color.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
