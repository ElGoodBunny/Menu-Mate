# Veröffentlichen

Was vor dem Einreichen noch fehlt:

1. In `projects/assets/datenschutz.txt` Name, Anschrift und E-Mail eintragen.
   Denselben Text als öffentliche Webseite bereitstellen, beide Stores verlangen
   einen Link.
2. `ANTHROPIC_API_KEY` bei Supabase hinterlegen und mit echten Karten testen.
3. App-Symbol und Bildschirmfotos.
4. iPhone: auf einem Mac mit aktuellem Xcode bauen, Team in Xcode auswählen.
5. Android: Schlüssel anlegen und sicher aufbewahren. Ohne ihn gibt es später
   keine Updates.

```bash
keytool -genkey -v -keystore menu-mate.jks -keyalg RSA -keysize 2048 -validity 10000 -alias store
```

Dazu `projects/android/key.properties`, die nie ins Repo kommt:

```
storeFile=/voller/pfad/menu-mate.jks
storePassword=...
keyAlias=store
keyPassword=...
```

Danach `flutter build appbundle --dart-define-from-file=server.json`.

## Texte

**Name:** Menu Mate

**Untertitel (App Store):** Was kannst du hier essen?

**Kurzbeschreibung (Play Store):** Speisekarte fotografieren und sehen, was zu deinen Allergien passt.

**Beschreibung:**

Du sitzt im Restaurant und willst wissen, was du essen kannst. Fotografiere die
Speisekarte, und Menu Mate sortiert die Gerichte: passt, nachfragen, passt nicht.

Einmal ausgefüllt, kennt dein Profil Allergien, vegetarische oder vegane
Ernährung und Dinge, die du nicht isst, etwa Schweinefleisch oder Alkohol im Essen.
Bei jedem Gericht siehst du den Grund. Ist etwas unklar, bekommst du die passende
Frage und zeigst sie groß auf dem Bildschirm.

Menu Mate liest auch Karten in anderen Sprachen und zeigt dir die Gerichte auf Deutsch.

Dein Profil bleibt auf deinem Gerät. Es gibt kein Konto und keine Werbung.

Menu Mate liest mit künstlicher Intelligenz und kann sich irren. Die App ersetzt
keine Auskunft im Restaurant und ist kein Medizinprodukt. Frag bei Allergien immer nach.

**Stichwörter (App Store):** Allergie,Speisekarte,vegan,vegetarisch,Unverträglichkeit,Restaurant,halal,glutenfrei,Erdnuss

**Kategorie:** Essen und Trinken

## Angaben zum Datenschutz

- Fotos und eingetippte Gerichtnamen: gehen zum Lesen an den Server und an Anthropic, nicht mit einer Person
  verknüpft, nicht für Werbung. Zweck: Funktion der App. Nur nach Einwilligung.
- Ungefährer Standort: auf etwa einen Kilometer gerundet, Zweck: Funktion der App.
- Zufällige Kennung: Schutz vor Missbrauch.
- Gesundheitsdaten: Allergien verlassen das Gerät nicht und gelten in beiden
  Stores damit nicht als erhoben. Bei Google Play die Erklärung zu
  Gesundheits-Apps trotzdem ausfüllen.
- Kein Tracking.

## Hinweis für die Prüfung

Die App braucht kein Konto. „Beispielkarte ansehen“ auf der Startseite zeigt alle
Funktionen ohne Kamera.
