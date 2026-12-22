import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../main.dart';
import '../models.dart';
import '../services/auth_service.dart';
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

  void _save() {
    context.read<AppState>().updateProfile(Nutzerprofil(
      allergien:    _allergien,
      praeferenzen: _praeferenzen,
      ziele:        _ziele,
      religion:     _religion,
    ));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil gespeichert'), duration: Duration(seconds: 2)),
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
          // ── User header ───────────────────────────────────────────────────
          _UserHeader(),

          const SizedBox(height: 4),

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

          const SizedBox(height: 10),

          // ── Logout ────────────────────────────────────────────────────────
          OutlinedButton.icon(
            onPressed: () => context.read<AuthService>().signOut(),
            icon: const Icon(Icons.logout_rounded, size: 16, color: AppColors.error),
            label: Text(
              'Abmelden',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: BorderSide(color: AppColors.error.withValues(alpha: 0.3)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _UserHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, auth, _) {
        final user     = auth.currentUser;
        final photoUrl = user?.photoURL;
        final name     = user?.displayName ?? 'Mein Profil';
        final email    = user?.email ?? '';

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primaryLight,
                backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                    ? NetworkImage(photoUrl)
                    : null,
                child: photoUrl == null || photoUrl.isEmpty
                    ? Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'M',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                  if (email.isNotEmpty)
                    Text(
                      email,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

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
