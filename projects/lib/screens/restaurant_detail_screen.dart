import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../config.dart';
import '../main.dart';

class RestaurantDetailScreen extends StatefulWidget {
  final Map<String, dynamic> restaurantData;

  const RestaurantDetailScreen({super.key, required this.restaurantData});

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  bool _isAnalyzing = false;
  bool _hasAnalyzed = false;
  String? _error;
  MenuAnalysisResult? _analysisResult;
  final _imagePicker = ImagePicker();

  String get _restaurantName =>
      widget.restaurantData['name'] as String? ?? 'Restaurant';
  String get _restaurantAddress =>
      widget.restaurantData['address'] as String? ?? '';
  String? get _osmId => widget.restaurantData['osm_id'] as String?;
  String? get _website => widget.restaurantData['website'] as String?;
  String? get _websiteMenu => widget.restaurantData['website_menu'] as String?;
  bool get _hasMenu => widget.restaurantData['has_menu'] as bool? ?? false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: Text(_restaurantName)),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RestaurantHeader(
              name: _restaurantName,
              address: _restaurantAddress,
              website: _website,
            ),
            const SizedBox(height: 16),
            if (!_hasAnalyzed && !_isAnalyzing) ...[
              if (_hasMenu)
                _AnalyzeMenuButton(onPressed: _analyzeMenu)
              else ...[
                _ErrorMessage(
                  message:
                      'Kein Menü gefunden. Bitte lade ein Foto der Speisekarte hoch.',
                ),
                const SizedBox(height: 12),
                _UploadMenuButton(onPressed: _showImageSourceSheet),
              ],
            ],
            if (_isAnalyzing) const _AnalyzingIndicator(),
            if (_error != null && !_isAnalyzing) ...[
              _ErrorMessage(message: _error!),
              const SizedBox(height: 12),
              _UploadMenuButton(onPressed: _showImageSourceSheet),
            ],
            if (_analysisResult != null) ...[
              _MenuAnalysisSummary(result: _analysisResult!),
              const SizedBox(height: 16),
              _MenuDishesList(dishes: _analysisResult!.dishes),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _analyzeMenu() async {
    setState(() {
      _isAnalyzing = true;
      _error = null;
    });

    try {
      final appState = context.read<AppState>();
      final profile = appState.profil;

      final response = await http.post(
        Uri.parse('${Config.apiBaseUrl}/api/restaurantmenu/analyze'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${await appState.getIdToken()}',
        },
        body: jsonEncode({
          'restaurantId': _osmId ?? _restaurantName.hashCode.toString(),
          'osmId': _osmId,
          'restaurantName': _restaurantName,
          'website': _websiteMenu ?? _website, // Prioritize menu-specific URL
          'profile': profile != null
              ? {
                  'allergien': profile.allergien,
                  'praeferenzen': profile.praeferenzen,
                  'ziele': profile.ziele,
                  'religion': profile.religion,
                }
              : null,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _analysisResult = MenuAnalysisResult.fromJson(data);
          _hasAnalyzed = true;
        });
      } else {
        throw Exception('Failed to analyze menu: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _error =
            'Kein Menü gefunden. Bitte lade ein Foto der Speisekarte hoch.';
      });
    } finally {
      setState(() => _isAnalyzing = false);
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 3,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              _ImageSourceTile(
                icon: Icons.camera_alt_rounded,
                title: 'Kamera',
                subtitle: 'Menü fotografieren',
                onTap: () {
                  Navigator.pop(ctx);
                  _uploadMenuPhoto(ImageSource.camera);
                },
              ),
              _ImageSourceTile(
                icon: Icons.photo_library_rounded,
                title: 'Galerie',
                subtitle: 'Foto auswählen',
                onTap: () {
                  Navigator.pop(ctx);
                  _uploadMenuPhoto(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadMenuPhoto(ImageSource source) async {
    final pickedFile = await _imagePicker.pickImage(
      source: source,
      maxWidth: 1920,
      maxHeight: 1080,
      imageQuality: 85,
    );

    if (pickedFile == null) return;

    setState(() {
      _isAnalyzing = true;
      _error = null;
    });

    try {
      if (!mounted) return;
      final appState = context.read<AppState>();
      final imageBytes = await File(pickedFile.path).readAsBytes();
      final base64Image = base64Encode(imageBytes);

      final response = await http.post(
        Uri.parse('${Config.apiBaseUrl}/api/restaurantmenu/upload-menu'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${await appState.getIdToken()}',
        },
        body: jsonEncode({
          'restaurantId': _osmId ?? _restaurantName.hashCode.toString(),
          'restaurantName': _restaurantName,
          'osmId': _osmId,
          'imageBase64': base64Image,
          'mimeType': 'image/jpeg',
        }),
      );

      if (response.statusCode == 200) {
        // After successful upload, analyze the menu
        await _analyzeMenu();
      } else {
        throw Exception('Failed to upload menu: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _error = 'Fehler beim Hochladen: $e';
      });
    } finally {
      setState(() => _isAnalyzing = false);
    }
  }
}

// ── Models ────────────────────────────────────────────────────────────────────

class MenuAnalysisResult {
  final String restaurantId;
  final String restaurantName;
  final List<MenuDish> dishes;
  final String summary;
  final int highFitCount;
  final int mediumFitCount;
  final int lowFitCount;

  MenuAnalysisResult({
    required this.restaurantId,
    required this.restaurantName,
    required this.dishes,
    required this.summary,
    required this.highFitCount,
    required this.mediumFitCount,
    required this.lowFitCount,
  });

  factory MenuAnalysisResult.fromJson(Map<String, dynamic> json) {
    return MenuAnalysisResult(
      restaurantId: json['restaurantId'] ?? '',
      restaurantName: json['restaurantName'] ?? '',
      dishes:
          (json['dishes'] as List?)
              ?.map((d) => MenuDish.fromJson(d))
              .toList() ??
          [],
      summary: json['summary'] ?? '',
      highFitCount: json['highFitCount'] ?? 0,
      mediumFitCount: json['mediumFitCount'] ?? 0,
      lowFitCount: json['lowFitCount'] ?? 0,
    );
  }
}

class MenuDish {
  final String id;
  final String name;
  final String? description;
  final double? price;
  final String? category;
  final DishAnalysis analysis;

  MenuDish({
    required this.id,
    required this.name,
    this.description,
    this.price,
    this.category,
    required this.analysis,
  });

  factory MenuDish.fromJson(Map<String, dynamic> json) {
    return MenuDish(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      price: json['price']?.toDouble(),
      category: json['category'],
      analysis: DishAnalysis.fromJson(json['analysis'] ?? {}),
    );
  }
}

class DishAnalysis {
  final String fit;
  final int confidence;
  final List<String> reasons;
  final List<String> warnings;

  DishAnalysis({
    required this.fit,
    required this.confidence,
    required this.reasons,
    required this.warnings,
  });

  factory DishAnalysis.fromJson(Map<String, dynamic> json) {
    return DishAnalysis(
      fit: json['fit'] ?? 'medium',
      confidence: json['confidence'] ?? 50,
      reasons: List<String>.from(json['reasons'] ?? []),
      warnings: List<String>.from(json['warnings'] ?? []),
    );
  }

  Color get color {
    switch (fit.toLowerCase()) {
      case 'high':
        return const Color(0xFF16A34A);
      case 'low':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFFD97706);
    }
  }

  IconData get icon {
    switch (fit.toLowerCase()) {
      case 'high':
        return Icons.check_circle;
      case 'low':
        return Icons.cancel;
      default:
        return Icons.warning;
    }
  }

  String get label {
    switch (fit.toLowerCase()) {
      case 'high':
        return 'Sehr gut geeignet';
      case 'low':
        return 'Nicht empfohlen';
      default:
        return 'Bedingt geeignet';
    }
  }
}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _RestaurantHeader extends StatelessWidget {
  final String name;
  final String address;
  final String? website;

  const _RestaurantHeader({
    required this.name,
    required this.address,
    this.website,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D9488), Color(0xFF0C6B62)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.restaurant_menu_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.white70, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    address,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (website != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.language, color: Colors.white70, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    website!,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AnalyzeMenuButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _AnalyzeMenuButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.analytics_outlined),
          label: const Text('Menü analysieren'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }
}

class _UploadMenuButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _UploadMenuButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.camera_alt),
          label: const Text('Speisekarte fotografieren'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }
}

class _AnalyzingIndicator extends StatelessWidget {
  const _AnalyzingIndicator();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Center(
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Analysiere Menü...'),
          ],
        ),
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  final String message;

  const _ErrorMessage({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.error, size: 20),
          const SizedBox(width: 12),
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

class _MenuAnalysisSummary extends StatelessWidget {
  final MenuAnalysisResult result;

  const _MenuAnalysisSummary({required this.result});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: const Border.fromBorderSide(
          BorderSide(color: AppColors.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analyse-Ergebnis',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _FitBadge(
                icon: Icons.check_circle,
                color: const Color(0xFF16A34A),
                count: result.highFitCount,
                label: 'Sehr gut',
              ),
              const SizedBox(width: 12),
              _FitBadge(
                icon: Icons.warning,
                color: const Color(0xFFD97706),
                count: result.mediumFitCount,
                label: 'Bedingt',
              ),
              const SizedBox(width: 12),
              _FitBadge(
                icon: Icons.cancel,
                color: const Color(0xFFDC2626),
                count: result.lowFitCount,
                label: 'Nicht',
              ),
            ],
          ),
          if (result.summary.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              result.summary,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.textSec,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FitBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final int count;
  final String label;

  const _FitBadge({
    required this.icon,
    required this.color,
    required this.count,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              count.toString(),
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuDishesList extends StatelessWidget {
  final List<MenuDish> dishes;

  const _MenuDishesList({required this.dishes});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Gerichte (${dishes.length})',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12),
          ...dishes.map((dish) => _DishCard(dish: dish)),
        ],
      ),
    );
  }
}

class _DishCard extends StatelessWidget {
  final MenuDish dish;

  const _DishCard({required this.dish});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: dish.analysis.color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(dish.analysis.icon, color: dish.analysis.color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  dish.name,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
              ),
              if (dish.price != null)
                Text(
                  '€${dish.price!.toStringAsFixed(2)}',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
          if (dish.description != null) ...[
            const SizedBox(height: 4),
            Text(
              dish.description!,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: dish.analysis.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              dish.analysis.label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: dish.analysis.color,
              ),
            ),
          ),
          if (dish.analysis.reasons.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...dish.analysis.reasons.map(
              (reason) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 14,
                      color: Color(0xFF16A34A),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        reason,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textSec,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (dish.analysis.warnings.isNotEmpty) ...[
            const SizedBox(height: 4),
            ...dish.analysis.warnings.map(
              (warning) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber,
                      size: 14,
                      color: Color(0xFFD97706),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        warning,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textSec,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ImageSourceTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ImageSourceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
