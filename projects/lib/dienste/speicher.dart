import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../daten/profil.dart';
import '../daten/speisekarte.dart';

/// Alles, was die App sich merkt. Liegt nur auf dem Gerät.
class Speicher {
  final _prefs = SharedPreferencesAsync();

  static const _profil = 'profil_v2';
  static const _karten = 'karten_v1';
  static const _einwilligung = 'einwilligung_v1';
  static const _geraet = 'geraet_v1';

  /// `null`, wenn noch kein Profil gespeichert ist. Unlesbare Daten werfen:
  /// Eine verlorene Allergie darf nicht wie ein leeres Profil aussehen.
  Future<Profil?> ladeProfil() async {
    final text = await _prefs.getString(_profil);
    if (text == null) return null;
    return Profil.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  Future<void> speichereProfil(Profil profil) =>
      _prefs.setString(_profil, jsonEncode(profil.toJson()));

  Future<List<Speisekarte>> ladeKarten() async {
    final text = await _prefs.getString(_karten);
    if (text == null) return [];
    return [
      for (final k in jsonDecode(text) as List)
        Speisekarte.fromJson(k as Map<String, dynamic>),
    ];
  }

  Future<void> speichereKarten(List<Speisekarte> karten) => _prefs.setString(
    _karten,
    jsonEncode([for (final k in karten) k.toJson()]),
  );

  Future<bool> ladeEinwilligung() async =>
      await _prefs.getBool(_einwilligung) ?? false;

  Future<void> speichereEinwilligung(bool wert) =>
      _prefs.setBool(_einwilligung, wert);

  /// Zufällige Kennung für die Tagesgrenze des Servers. Sie hat nichts mit
  /// Person oder Gerät zu tun und ändert sich bei einer Neuinstallation.
  Future<String> geraet() async {
    final alt = await _prefs.getString(_geraet);
    if (alt != null) return alt;
    final zufall = Random.secure();
    final neu = [
      for (var i = 0; i < 16; i++)
        zufall.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    await _prefs.setString(_geraet, neu);
    return neu;
  }
}
