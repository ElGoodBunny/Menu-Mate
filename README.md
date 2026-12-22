# Menu Mate

App für iOS und Android, die Speisekarten liest und zeigt, welche Gerichte zu
deinen Allergien und Ernährungsregeln passen.

Entstanden als Uni-Projekt, der übernommene Stand stammt von
[rollerhawk](https://github.com/rollerhawk). Seit Dezember 2026 wird es
weiterentwickelt.

## Stand

- Die App startet ohne Anmeldung. Das Profil bleibt auf dem Gerät.
- Speisekarten lesen und Chat gehen noch nicht: Der neue Server auf Supabase
  fehlt noch. Die App sagt das an den betroffenen Stellen.
- Die Oberfläche ist noch die alte.

## Aufbau

- `projects/`: die Flutter-App
- `backend/`: der alte .NET-Server aus dem Uni-Projekt. Er dient als Vorlage und
  wird durch Supabase ersetzt. Die App nutzt ihn nicht mehr.

## Starten

Gebraucht wird Flutter 3.50 oder neuer.

```bash
cd projects
flutter pub get
flutter test
flutter run
```

Die Serveradresse kommt beim Bauen dazu:
`flutter run --dart-define=API_BASE_URL=https://...`

Zugangsschlüssel gehören nie in dieses Repo.
