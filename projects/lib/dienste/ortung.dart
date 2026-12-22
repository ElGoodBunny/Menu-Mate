import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

typedef Punkt = ({double breite, double laenge});

class OrtungFehler implements Exception {
  const OrtungFehler(this.text, {this.einstellungen = false});
  final String text;

  /// Nur die Systemeinstellungen können das noch ändern.
  final bool einstellungen;
}

class Ortung {
  /// Fragt beim ersten Mal nach der Erlaubnis. Nur nach einem Tippen aufrufen.
  Future<Punkt> hier() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const OrtungFehler(
        'Die Ortung ist auf diesem Gerät ausgeschaltet.',
      );
    }
    var recht = await Geolocator.checkPermission();
    if (recht == LocationPermission.denied) {
      recht = await Geolocator.requestPermission();
    }
    if (recht == LocationPermission.deniedForever) {
      throw const OrtungFehler(
        'Menu Mate darf deinen Standort nicht sehen. Das kannst du in den '
        'Einstellungen ändern oder unten einen Ort suchen.',
        einstellungen: true,
      );
    }
    if (recht == LocationPermission.denied) {
      throw const OrtungFehler(
        'Ohne Standort geht es auch: Such einfach nach einem Ort.',
      );
    }
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return (breite: p.latitude, laenge: p.longitude);
    } catch (_) {
      throw const OrtungFehler('Dein Standort ließ sich nicht bestimmen.');
    }
  }

  Future<Punkt> suche(String ort) async {
    try {
      final treffer = await Geocoding().locationFromAddress(ort);
      if (treffer.isNotEmpty) {
        return (
          breite: treffer.first.latitude,
          laenge: treffer.first.longitude,
        );
      }
    } on PlatformException {
      // Das iPhone unterscheidet hier nicht zwischen „nichts gefunden“ und
      // „kein Internet“.
      throw OrtungFehler(
        '„$ort“ habe ich nicht gefunden. Prüf auch dein Internet.',
      );
    }
    throw OrtungFehler('„$ort“ habe ich nicht gefunden.');
  }

  Future<void> oeffneEinstellungen() => Geolocator.openAppSettings();

  static double meter(Punkt a, Punkt b) =>
      Geolocator.distanceBetween(a.breite, a.laenge, b.breite, b.laenge);
}

String entfernung(double meter) => meter < 1000
    ? '${(meter / 10).round() * 10} m'
    : '${(meter / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
