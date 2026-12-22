import 'package:material_ui/material_ui.dart';

import 'farben.dart';

/// Schriftgrößen aus dem Design-Entwurf. Farbe kommt aus dem Thema.
class Schrift {
  static const h1 = TextStyle(
    fontSize: 36,
    height: 40 / 36,
    fontWeight: FontWeight.w600,
    letterSpacing: -.72,
  );
  static const h2 = TextStyle(
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w600,
  );
  static const h3 = TextStyle(
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
  );
  static const text = TextStyle(fontSize: 16, height: 24 / 16);
  static const betont = TextStyle(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
  );
  static const klein = TextStyle(fontSize: 14, height: 20 / 14);
}

ThemeData thema(Brightness helligkeit, TargetPlatform plattform) {
  final f = helligkeit == Brightness.light ? Farben.hell : Farben.dunkel;
  // iPhone nutzt seine Systemschrift, alle anderen Geist.
  final schrift = plattform == TargetPlatform.iOS ? null : 'Geist';
  final basis = ThemeData(
    brightness: helligkeit,
    platform: plattform,
    visualDensity: VisualDensity.standard,
    fontFamily: schrift,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Farben.akzent,
      brightness: helligkeit,
      primary: f.link,
      surface: f.grund,
      onSurface: f.text,
      error: f.schlecht,
    ),
    scaffoldBackgroundColor: f.grund,
    dividerColor: f.linie,
    splashFactory: plattform == TargetPlatform.iOS
        ? NoSplash.splashFactory
        : null,
    extensions: [f],
  );
  return basis.copyWith(
    textTheme: basis.textTheme
        .copyWith(bodyMedium: Schrift.text, bodyLarge: Schrift.text)
        .apply(fontFamily: schrift, bodyColor: f.text, displayColor: f.text),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: f.text,
      contentTextStyle: Schrift.text.copyWith(
        color: f.grund,
        fontFamily: schrift,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: f.grund,
      surfaceTintColor: Colors.transparent,
    ),
  );
}
