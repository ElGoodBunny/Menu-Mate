import 'speisekarte.dart';
import 'stoff.dart';

/// Erfundene Karte zum Ausprobieren, auch ohne Kamera und ohne Internet.
final beispielkarte = Speisekarte(
  id: 'beispiel',
  restaurant: 'Trattoria Beispiel',
  gelesenAm: DateTime(2026, 12, 22),
  beispiel: true,
  legende: const [
    Legendenzeile('A', 'Glutenhaltiges Getreide', {Stoff.gluten}),
    Legendenzeile('C', 'Eier', {Stoff.ei}),
    Legendenzeile('E', 'Erdnüsse', {Stoff.erdnuss}),
    Legendenzeile('G', 'Milch', {Stoff.milch}),
    Legendenzeile('H', 'Schalenfrüchte', {Stoff.schalenfruechte}),
    Legendenzeile('L', 'Sellerie', {Stoff.sellerie}),
    Legendenzeile('O', 'Sulfite', {Stoff.sulfite}),
    Legendenzeile('1', 'mit Konservierungsstoff', {}),
  ],
  gerichte: const [
    Gericht(
      name: 'Bruschetta',
      beschreibung: 'Geröstetes Brot, Tomaten, Basilikum',
      abschnitt: 'Vorspeisen',
      preis: '7,50 €',
      kuerzel: ['A'],
      genannt: {Stoff.gluten},
    ),
    Gericht(
      name: 'Caprese',
      beschreibung: 'Mozzarella, Tomaten, Basilikum',
      abschnitt: 'Vorspeisen',
      preis: '9,00 €',
      kuerzel: ['G'],
      genannt: {Stoff.milch},
    ),
    Gericht(
      name: 'Minestrone',
      beschreibung: 'Gemüsesuppe nach Art des Hauses',
      abschnitt: 'Vorspeisen',
      preis: '6,50 €',
      kuerzel: ['L'],
    ),
    Gericht(
      name: 'Pizza Margherita',
      beschreibung: 'Tomaten, Mozzarella',
      abschnitt: 'Hauptgerichte',
      preis: '10,50 €',
      kuerzel: ['A', 'G'],
      genannt: {Stoff.gluten, Stoff.milch},
    ),
    Gericht(
      name: 'Pasta al Pesto',
      beschreibung: 'Penne mit Basilikumpesto',
      abschnitt: 'Hauptgerichte',
      preis: '12,00 €',
      kuerzel: ['A', 'G', 'H'],
      genannt: {Stoff.gluten},
      vermutet: [
        Vermutung(Stoff.erdnuss, 'Pesto kann Erdnuss enthalten'),
        Vermutung(Stoff.milch, 'Pesto enthält meist Käse'),
      ],
    ),
    Gericht(
      name: 'Risotto ai Funghi',
      beschreibung: 'Reis mit Steinpilzen',
      abschnitt: 'Hauptgerichte',
      preis: '14,50 €',
      kuerzel: ['G', 'O'],
      vermutet: [
        Vermutung(Stoff.sellerie, 'Brühe enthält oft Sellerie'),
        Vermutung(Stoff.alkohol, 'Risotto wird oft mit Wein gekocht'),
        Vermutung(Stoff.fleisch, 'Brühe kann aus Fleisch sein'),
      ],
    ),
    Gericht(
      name: 'Saltimbocca',
      beschreibung: 'Kalb mit Schinken und Salbei',
      abschnitt: 'Hauptgerichte',
      preis: '19,00 €',
      kuerzel: ['1', 'O'],
      genannt: {Stoff.rind, Stoff.schwein},
      vermutet: [
        Vermutung(Stoff.alkohol, 'Die Sauce wird oft mit Wein gekocht'),
      ],
    ),
  ],
);
