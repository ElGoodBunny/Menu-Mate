import 'package:material_ui/material_ui.dart';

import '../abgleich/abgleich.dart';

/// Farben aus dem Design-Entwurf, je einmal für hell und dunkel.
class Farben extends ThemeExtension<Farben> {
  const Farben({
    required this.grund,
    required this.kachel,
    required this.feld,
    required this.text,
    required this.gedaempft,
    required this.linie,
    required this.link,
    required this.gut,
    required this.warnung,
    required this.schlecht,
    required this.leiste,
    required this.aufZeichen,
  });

  final Color grund;
  final Color kachel;
  final Color feld;
  final Color text;
  final Color gedaempft;
  final Color linie;
  final Color link;
  final Color gut;
  final Color warnung;
  final Color schlecht;
  final Color leiste;

  /// Haken, Fragezeichen und Kreuz auf den farbigen Formen.
  final Color aufZeichen;

  static const akzent = Color(0xFF1238E8);
  static const aufAkzent = Color(0xFFFFFFFF);
  static const eigenerOrt = Color(0xFFE8174B);

  static const hell = Farben(
    grund: Color(0xFFFFFFFF),
    kachel: Color(0xFFF5F5F7),
    feld: Color(0xFFFFFFFF),
    text: Color(0xFF1D1D1F),
    gedaempft: Color(0xFF6E6E73),
    linie: Color(0xFFD2D2D7),
    link: akzent,
    gut: Color(0xFF1D7F55),
    warnung: Color(0xFFA86A12),
    schlecht: Color(0xFFC22F2F),
    leiste: Color(0xFF515154),
    aufZeichen: Color(0xFFFFFFFF),
  );

  static const dunkel = Farben(
    grund: Color(0xFF000000),
    kachel: Color(0xFF1D1D1F),
    feld: Color(0xFF2C2C2E),
    text: Color(0xFFF5F5F7),
    gedaempft: Color(0xFFA1A1A6),
    linie: Color(0xFF424245),
    link: Color(0xFF7391FF),
    gut: Color(0xFF3DBB84),
    warnung: Color(0xFFE3A84C),
    schlecht: Color(0xFFFF6B6B),
    leiste: Color(0xFFB8B8BD),
    aufZeichen: Color(0xFF000000),
  );

  Color fuer(Urteil urteil) => switch (urteil) {
    Urteil.passt => gut,
    Urteil.nachfragen => warnung,
    Urteil.passtNicht => schlecht,
  };

  @override
  Farben copyWith() => this;

  @override
  Farben lerp(Farben? other, double t) => t < .5 ? this : other ?? this;
}

extension FarbenImKontext on BuildContext {
  Farben get farben => Theme.of(this).extension<Farben>()!;
}
