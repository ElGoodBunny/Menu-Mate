# CLAUDE.md

Flutter-App für iOS und Android. Oberfläche und Namen sind auf Deutsch.

## Befehle (in `projects/`)

```bash
flutter pub get
flutter analyze
flutter test
flutter test test/profile_store_test.dart
flutter build apk --debug
flutter build ios
```

## Aufbau

- `lib/main.dart`: Start, Theme, Provider
- `lib/app_state.dart`: gemeinsamer Zustand (`ChangeNotifier`): Profil und Chat
- `lib/services/profile_store.dart`: speichert das Profil nur auf dem Gerät
- `lib/services/api_service.dart`: Chat über den Server
- `lib/services/places.dart`: Restaurants über Overpass
- `lib/config.dart`: Serveradresse aus `--dart-define=API_BASE_URL`

## Regeln

- Allergien und Ernährungsregeln verlassen das Gerät künftig nicht. Der alte
  Chat und die alte Kartenanalyse schicken sie noch an den Server, sobald eine
  Adresse gesetzt ist. Das wird mit dem Abgleich auf dem Gerät ersetzt.
- Keine Schlüssel im Code oder im Repo.
- UI-Pakete sind `material_ui` und `cupertino_ui`, nicht `flutter/material.dart`.
- Bereiche der unteren Leiste entstehen erst beim ersten Öffnen, damit die App
  beim Start nicht nach dem Standort fragt.
