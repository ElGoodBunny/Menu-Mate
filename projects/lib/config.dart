/// Adressen kommen beim Bauen über `--dart-define`, siehe README.
class Config {
  /// Adresse der Supabase-Funktionen, etwa
  /// https://projekt.supabase.co/functions/v1
  static const server = String.fromEnvironment('SERVER');

  /// Öffentlicher Schlüssel des Supabase-Projekts. Kein Geheimnis.
  static const schluessel = String.fromEnvironment('SERVER_SCHLUESSEL');

  /// Austauschbar, falls OpenStreetMap den Zugang für die App beendet.
  static const kacheln = String.fromEnvironment(
    'KARTEN_KACHELN',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  static const appId = 'com.menumate.app';

  /// Wer die Fotos liest. Steht in der Einwilligung und muss zum Server passen.
  static const kiAnbieter = 'Anthropic (USA)';
}
