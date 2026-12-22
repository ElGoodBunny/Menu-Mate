import 'package:flutter/foundation.dart';

import 'daten/profil.dart';
import 'daten/speisekarte.dart';
import 'dienste/speicher.dart';

/// Profil, gelesene Karten und Einwilligung. Quelle ist immer der Speicher.
class AppZustand extends ChangeNotifier {
  AppZustand(this._speicher);

  final Speicher _speicher;

  static const hoechstensKarten = 30;

  Profil profil = const Profil();
  List<Speisekarte> karten = const [];
  bool einwilligung = false;
  bool geladen = false;

  /// Das Profil liegt vor, ist aber unlesbar.
  bool profilKaputt = false;
  bool kartenKaputt = false;

  Future<void> lade() async {
    try {
      profil = await _speicher.ladeProfil() ?? const Profil();
    } catch (e) {
      debugPrint('Profil unlesbar: $e');
      profilKaputt = true;
    }
    try {
      karten = await _speicher.ladeKarten();
    } catch (e) {
      debugPrint('Karten unlesbar: $e');
      kartenKaputt = true;
    }
    einwilligung = await _speicher.ladeEinwilligung();
    geladen = true;
    notifyListeners();
  }

  Future<void> setzeProfil(Profil neu) async {
    profil = neu;
    profilKaputt = false;
    notifyListeners();
    await _speicher.speichereProfil(neu);
  }

  Future<void> setzeEinwilligung(bool wert) async {
    einwilligung = wert;
    notifyListeners();
    await _speicher.speichereEinwilligung(wert);
  }

  Future<void> merkeKarte(Speisekarte karte) async {
    karten = [
      karte,
      ...karten.where((k) => karte.ort == null || k.ort != karte.ort),
    ].take(hoechstensKarten).toList();
    kartenKaputt = false;
    notifyListeners();
    await _speicher.speichereKarten(karten);
  }

  Future<void> loescheKarte(Speisekarte karte) async {
    karten = karten.where((k) => k.id != karte.id).toList();
    notifyListeners();
    await _speicher.speichereKarten(karten);
  }

  Speisekarte? karteFuer(String ort) {
    for (final k in karten) {
      if (k.ort == ort) return k;
    }
    return null;
  }

  Future<String> geraet() => _speicher.geraet();
}
