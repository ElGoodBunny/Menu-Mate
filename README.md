# Menu Mate

App für iOS und Android, die Speisekarten liest und zeigt, welche Gerichte zu
deinen Allergien und Ernährungsregeln passen.

Entstanden als Uni-Projekt, der übernommene Stand stammt von
[rollerhawk](https://github.com/rollerhawk). Seit Dezember 2026 wird es
weiterentwickelt.

## Stand

- Profil, Abgleich, Beispielkarte, Verlauf und Einwilligung laufen auf dem Gerät.
- Karten und eingetippte Gerichte wertet eine Supabase-Funktion mit Claude aus. Sie braucht den Schlüssel
  `ANTHROPIC_API_KEY`. Fotos, Eingaben und Karten speichert sie nicht.
- „In der Nähe“ holt Restaurants über eine zweite Funktion aus OpenStreetMap.

Das Urteil fällt nie die KI. Sie liest nur, was auf der Karte steht. Feste Regeln
in `projects/lib/abgleich/` vergleichen das mit dem Profil. „Passt“ braucht einen
Beleg auf der Karte, alles Unklare heißt „Nachfragen“.

## Aufbau

- `projects/`: die Flutter-App
- `supabase/`: Datenbank und Serverfunktionen
- `store/`: Texte und Angaben für App Store und Play Store
- `backend/`: der alte .NET-Server aus dem Uni-Projekt. Die App nutzt ihn nicht
  mehr. Er kann weg, sobald das Kartenlesen mit echten Karten geprüft ist.

## App starten

Gebraucht wird Flutter 3.50 oder neuer.

```bash
cd projects
flutter pub get
flutter test
flutter run --dart-define-from-file=server.json
```

`server.json` liegt nicht im Repo und sieht so aus:

```json
{
  "SERVER": "https://PROJEKT.supabase.co/functions/v1",
  "SERVER_SCHLUESSEL": "öffentlicher anon-Schlüssel des Projekts"
}
```

Ohne diese Datei läuft die App auch, dann geht nur die Beispielkarte.

## Server

```bash
cd supabase/functions
deno check --config deno.json */index.ts
deno test --allow-read --allow-env --config deno.json
supabase functions deploy
```

Einstellungen sind Umgebungsvariablen der Funktionen:

- `ANTHROPIC_API_KEY`: ohne ihn meldet das Kartenlesen „noch nicht eingerichtet“
- `GRENZE_GERAET`, `GRENZE_NETZ`, `GRENZE_GESAMT`: Seiten pro Tag je Gerät, je
  Internetanschluss und insgesamt, sonst 20, 40 und 100
- `OVERPASS_ADRESSE`, `OVERPASS_KENNUNG`: andere Quelle für Restaurants und der
  Name, mit dem sich der Server dort meldet

Zugangsschlüssel gehören nie in dieses Repo.
