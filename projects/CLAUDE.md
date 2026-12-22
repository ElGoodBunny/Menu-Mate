# CLAUDE.md

Flutter-App für iOS und Android. Oberfläche und Namen sind auf Deutsch.

## Befehle (in `projects/`)

```bash
flutter pub get
flutter analyze
flutter test
flutter test test/abgleich_test.dart
flutter build apk --release --dart-define-from-file=server.json
flutter build ios --dart-define-from-file=server.json
```

## Aufbau

- `lib/daten/`: Profil, Speisekarte, Stoffe, Beispielkarte
- `lib/abgleich/`: Regeln und Stichwortliste, reines Dart ohne Oberfläche
- `lib/dienste/`: Speicher, Server, Fotos, Ortung
- `lib/design/`: Farben, Schrift, Symbole, Bausteine
- `lib/ansichten/`: die Seiten der App
- `lib/app_zustand.dart`: Profil, gelesene Karten, Einwilligung

## Regeln

- Das Profil verlässt das Gerät nie. Ein Test prüft die Anfrage an den Server.
- Fehlende Angaben sind nie „Passt“. Neue Regeln brauchen einen Test dafür.
- `Stoff` gibt es zweimal: in `lib/daten/stoff.dart` und in
  `supabase/functions/karte-lesen/schema.ts`. Ein Test auf dem Server vergleicht beide.
- Kein Foto ohne Einwilligung, kein Standort ohne Tippen.
- Wer den KI-Anbieter wechselt, ändert `ki.ts`, `Config.kiAnbieter` und
  `assets/datenschutz.txt` zusammen. Danach muss die Einwilligung neu gefragt
  werden, also einen neuen Schlüssel in `speicher.dart` vergeben.
- UI-Pakete sind `material_ui` und `cupertino_ui`, nicht `flutter/material.dart`.
- Ein Urteil hat immer Form, Farbe und Text, nie nur Farbe.
- Keine Schlüssel im Code oder im Repo.
