import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../main.dart';
import '../models.dart';
import '../widgets/expandable_section.dart';
import '../widgets/tag_input_field.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late List<String> _allergien;
  late List<String> _praeferenzen;
  late List<String> _ziele;
  late String? _religion;
  bool _hasLoadedInitialData = false;

  final List<String> _religionOptions = [
    'Keine',
    'Islam',
    'Christentum',
    'Judentum',
    'Hinduismus',
    'Buddhismus',
    'Andere',
  ];

  @override
  void initState() {
    super.initState();
    _initializeFromProfile(context.read<AppState>().nutzerprofil);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentProfile = context.watch<AppState>().nutzerprofil;
    final hasData =
        currentProfile.allergien.isNotEmpty ||
        currentProfile.praeferenzen.isNotEmpty ||
        currentProfile.ziele.isNotEmpty ||
        currentProfile.religion != null;

    if (!_hasLoadedInitialData && hasData) {
      setState(() {
        _initializeFromProfile(currentProfile);
        _hasLoadedInitialData = true;
      });
    }
  }

  void _initializeFromProfile(Nutzerprofil p) {
    _allergien    = List.from(p.allergien);
    _praeferenzen = List.from(p.praeferenzen);
    _ziele        = List.from(p.ziele);
    _religion     = p.religion;
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await context.read<AppState>().updateProfile(Nutzerprofil(
          allergien: List.of(_allergien),
          praeferenzen: List.of(_praeferenzen),
          ziele: List.of(_ziele),
          religion: _religion,
        ));
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          saved ? 'Profil gespeichert' : 'Profil konnte nicht gespeichert werden',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _save,
              child: Text(
                'Speichern',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          if (context.watch<AppState>().profileError case final error?) ...[
            Text(
              error,
              style: GoogleFonts.inter(fontSize: 14, color: AppColors.error),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            'Bleibt auf diesem Gerät.',
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSec),
          ),
          const SizedBox(height: 8),

          // ── Religion ─────────────────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel(icon: Icons.self_improvement_rounded, label: 'Religion / Ernährungsgebot'),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _religion,
                    decoration: const InputDecoration(
                      hintText: 'Auswählen',
                      isDense: true,
                    ),
                    items: _religionOptions
                        .map((r) => DropdownMenuItem(
                              value: r,
                              child: Text(r, style: GoogleFonts.inter(fontSize: 14)),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _religion = v),
                    style: GoogleFonts.inter(fontSize: 14, color: AppColors.text),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textMuted),
                    dropdownColor: AppColors.surface,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 4),

          // ── Allergien ─────────────────────────────────────────────────────
          ExpandableSection(
            title: 'Allergien & Unverträglichkeiten',
            icon: Icons.warning_amber_rounded,
            initiallyExpanded: true,
            child: TagInputField(
              tags: _allergien,
              onTagsChanged: (tags) => setState(() => _allergien = tags),
              hintText: 'z.B. Erdnüsse, Gluten...',
              chipColor: const Color(0xFFDC2626),
            ),
          ),

          // ── Präferenzen ───────────────────────────────────────────────────
          ExpandableSection(
            title: 'Ernährungspräferenzen',
            icon: Icons.eco_rounded,
            child: TagInputField(
              tags: _praeferenzen,
              onTagsChanged: (tags) => setState(() => _praeferenzen = tags),
              hintText: 'z.B. Vegetarisch, Bio...',
              chipColor: AppColors.primary,
            ),
          ),

          // ── Ziele ─────────────────────────────────────────────────────────
          ExpandableSection(
            title: 'Ernährungsziele',
            icon: Icons.flag_rounded,
            child: TagInputField(
              tags: _ziele,
              onTagsChanged: (tags) => setState(() => _ziele = tags),
              hintText: 'z.B. Abnehmen, Muskelaufbau...',
              chipColor: const Color(0xFF7C3AED),
            ),
          ),

          const SizedBox(height: 20),

          // ── Save ──────────────────────────────────────────────────────────
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text('Profil speichern'),
          ),

        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  const _SectionLabel({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
      ],
    );
  }
}
