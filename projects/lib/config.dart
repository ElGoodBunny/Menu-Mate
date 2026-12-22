class Config {
  /// Adresse des Servers, der Speisekarten liest. Wird beim Bauen gesetzt:
  /// `flutter run --dart-define=API_BASE_URL=https://...`
  ///
  /// Ohne Wert startet die App trotzdem, alles mit KI meldet dann
  /// [serverMissing].
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static const bool hasServer = apiBaseUrl != '';

  static const String serverMissing =
      'Speisekarten lesen geht in dieser Testversion noch nicht. '
      'Der neue Server wird gerade aufgebaut.';
}
