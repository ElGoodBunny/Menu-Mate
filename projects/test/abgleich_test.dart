import 'package:flutter_test/flutter_test.dart';
import 'package:menu_mate/abgleich/abgleich.dart';
import 'package:menu_mate/daten/beispielkarte.dart';
import 'package:menu_mate/daten/profil.dart';
import 'package:menu_mate/daten/speisekarte.dart';
import 'package:menu_mate/daten/stoff.dart';

const _legende = [
  Legendenzeile('A', 'Gluten', {Stoff.gluten}),
  Legendenzeile('E', 'Erdnüsse', {Stoff.erdnuss}),
  Legendenzeile('G', 'Milch', {Stoff.milch}),
  Legendenzeile('1', 'mit Farbstoff', {}),
];

Bewertung _pruefe(
  Gericht gericht,
  Profil profil, {
  List<Legendenzeile> legende = _legende,
}) => Abgleich(
  profil,
  Speisekarte(
    id: 't',
    restaurant: 'Test',
    gelesenAm: DateTime(2026),
    legende: legende,
    gerichte: [gericht],
  ),
).bewerte(gericht);

const _erdnuss = Profil(allergien: {Stoff.erdnuss});
const _vegetarisch = Profil(ernaehrung: Ernaehrung.vegetarisch);
const _vegan = Profil(ernaehrung: Ernaehrung.vegan);

void main() {
  group('Allergien', () {
    test('Kürzel aus der Legende schließt das Gericht aus', () {
      final b = _pruefe(const Gericht(name: 'Curry', kuerzel: ['e']), _erdnuss);
      expect(b.urteil, Urteil.passtNicht);
      expect(b.grund, 'Erdnuss, steht auf der Karte');
    });

    test('Passt nur, wenn die Karte Erdnuss kennt und hier nicht nennt', () {
      final b = _pruefe(const Gericht(name: 'Curry', kuerzel: ['G']), _erdnuss);
      expect(b.urteil, Urteil.passt);
    });

    // Der wichtigste Test: Keiner dieser Fälle darf je „Passt“ ergeben.
    final unklar = <String, (Gericht, List<Legendenzeile>)>{
      'Karte ohne jede Angabe': (const Gericht(name: 'Curry'), const []),
      'Gericht ohne Kürzel': (const Gericht(name: 'Curry'), _legende),
      'nur Zusatzstoff-Kürzel': (
        const Gericht(name: 'Curry', kuerzel: ['1']),
        _legende,
      ),
      'Kürzel fehlt in der Legende': (
        const Gericht(name: 'Curry', kuerzel: ['G', 'X']),
        _legende,
      ),
      'Legende kennt Erdnuss nicht': (
        const Gericht(name: 'Curry', kuerzel: ['G']),
        const [
          Legendenzeile('G', 'Milch', {Stoff.milch}),
        ],
      ),
      'schlecht lesbar': (
        const Gericht(name: 'Curry', kuerzel: ['G'], unleserlich: true),
        _legende,
      ),
      'typische Zutat': (
        const Gericht(
          name: 'Curry',
          kuerzel: ['G'],
          vermutet: [Vermutung(Stoff.erdnuss, 'Curry kann Erdnuss enthalten')],
        ),
        _legende,
      ),
      'nur verneint': (
        const Gericht(name: 'Curry ohne Erdnüsse', kuerzel: ['G']),
        _legende,
      ),
    };
    for (final MapEntry(key: fall, value: (gericht, legende))
        in unklar.entries) {
      test('$fall wird zu Nachfragen', () {
        final b = _pruefe(gericht, _erdnuss, legende: legende);
        expect(b.urteil, Urteil.nachfragen);
        expect(b.frage, contains('Erdnuss'));
      });
    }

    test('Stichwort greift, auch wenn die KI es übersieht', () {
      for (final name in ['Hähnchen mit Satésauce', 'Erdnusseis']) {
        final b = _pruefe(Gericht(name: name, kuerzel: const ['G']), _erdnuss);
        expect(b.urteil, Urteil.passtNicht, reason: name);
      }
    });

    test('Kokosnuss und Muskatnuss sind keine Nüsse im Sinn der Regel', () {
      const nuesse = Profil(allergien: {Stoff.schalenfruechte});
      const legende = [
        Legendenzeile('G', 'Milch', {Stoff.milch}),
        Legendenzeile('H', 'Nüsse', {Stoff.schalenfruechte}),
      ];
      for (final name in ['Kokosnusssuppe', 'Püree mit Muskatnuss']) {
        final b = _pruefe(
          Gericht(name: name, kuerzel: const ['G']),
          nuesse,
          legende: legende,
        );
        expect(b.urteil, Urteil.passt, reason: name);
      }
    });

    test('Vegan heißt nicht milchfrei genug für eine Allergie', () {
      final b = _pruefe(
        const Gericht(
          name: 'Veganer Käsetoast',
          kuerzel: ['A'],
          kennzeichnung: Kennzeichnung.vegan,
        ),
        const Profil(allergien: {Stoff.milch}),
      );
      expect(b.urteil, Urteil.nachfragen);
    });

    test('Eigene Eingabe passt nie ohne Beleg', () {
      const kiwi = Profil(eigene: ['Kiwi']);
      expect(
        _pruefe(const Gericht(name: 'Kiwisorbet'), kiwi).urteil,
        Urteil.passtNicht,
      );
      expect(
        _pruefe(const Gericht(name: 'Obstsalat'), kiwi).urteil,
        Urteil.nachfragen,
      );
    });

    test('Mehrere offene Punkte ergeben eine Frage', () {
      final b = _pruefe(
        const Gericht(name: 'Curry'),
        const Profil(allergien: {Stoff.erdnuss, Stoff.milch, Stoff.sellerie}),
      );
      expect(b.frage, 'Enthält „Curry“ Erdnuss, Milch oder Sellerie?');
    });
  });

  group('Ernährung', () {
    test('Fleisch und Fisch passen nicht zu vegetarisch', () {
      for (final name in [
        'Wiener Schnitzel',
        'Spaghetti Bolognese',
        'Lachsfilet',
        'Pizza Salami',
        'Lammkeule',
      ]) {
        expect(
          _pruefe(Gericht(name: name), _vegetarisch).urteil,
          Urteil.passtNicht,
          reason: name,
        );
      }
    });

    test('Käse ist vegetarisch, aber nicht vegan', () {
      const g = Gericht(name: 'Käsespätzle');
      expect(_pruefe(g, _vegetarisch).urteil, Urteil.passt);
      expect(_pruefe(g, _vegan).urteil, Urteil.passtNicht);
    });

    test('Vegane Wurst passt, wenn die Karte sie so kennzeichnet', () {
      const g = Gericht(
        name: 'Vegane Currywurst',
        kennzeichnung: Kennzeichnung.vegan,
      );
      expect(_pruefe(g, _vegan).urteil, Urteil.passt);
      expect(_pruefe(g, _vegetarisch).urteil, Urteil.passt);
    });

    test('Widerspruch zwischen Kennzeichnung und Kürzel wird Nachfragen', () {
      const g = Gericht(
        name: 'Gemüsepfanne',
        kuerzel: ['G'],
        kennzeichnung: Kennzeichnung.vegan,
      );
      expect(_pruefe(g, _vegan).urteil, Urteil.nachfragen);
    });

    test('Vegetarisch gekennzeichnet reicht nicht für vegan', () {
      const g = Gericht(
        name: 'Risotto',
        kennzeichnung: Kennzeichnung.vegetarisch,
        vermutet: [Vermutung(Stoff.milch, 'Risotto enthält meist Käse')],
      );
      expect(_pruefe(g, _vegan).urteil, Urteil.nachfragen);
    });
  });

  group('Das esse ich nicht', () {
    Urteil u(String name, Meidung m) =>
        _pruefe(Gericht(name: name), Profil(meidet: {m})).urteil;

    test('Schweinefleisch', () {
      expect(u('Schweinebraten', Meidung.schwein), Urteil.passtNicht);
      expect(u('Frikadelle', Meidung.schwein), Urteil.nachfragen);
      expect(u('Rindergulasch', Meidung.schwein), Urteil.passt);
      expect(u('Putenschinken', Meidung.schwein), Urteil.passt);
    });

    test('Alkohol, aber nicht das Wort Schwein', () {
      expect(u('Huhn in Weißweinsauce', Meidung.alkohol), Urteil.passtNicht);
      expect(u('Schweinefilet', Meidung.alkohol), Urteil.passt);
      expect(u('Gefüllte Weinblätter', Meidung.alkohol), Urteil.passt);
    });

    test('Halal', () {
      expect(u('Pizza Salami', Meidung.nichtHalal), Urteil.passtNicht);
      expect(u('Tiramisu', Meidung.nichtHalal), Urteil.passtNicht);
      expect(u('Lammkeule', Meidung.nichtHalal), Urteil.nachfragen);
      expect(u('Gemüsesuppe', Meidung.nichtHalal), Urteil.passt);
    });

    test('Koscher', () {
      expect(u('Garnelenspieß', Meidung.nichtKoscher), Urteil.passtNicht);
      expect(u('Cheeseburger Beef', Meidung.nichtKoscher), Urteil.passtNicht);
      expect(u('Rinderbraten', Meidung.nichtKoscher), Urteil.nachfragen);
      expect(u('Gemüsesuppe', Meidung.nichtKoscher), Urteil.passt);
    });
  });

  test('Eingetipptes Gericht passt nie, weil der Beleg fehlt', () {
    const g = Gericht(name: 'Gemüsesuppe');
    final b = Abgleich(
      const Profil(
        allergien: {Stoff.erdnuss},
        ernaehrung: Ernaehrung.vegan,
        meidet: {Meidung.alkohol},
      ),
      Speisekarte(
        id: 't',
        restaurant: '',
        gelesenAm: DateTime(2026),
        gerichte: const [g],
        getippt: true,
      ),
    ).bewerte(g);
    expect({for (final x in b.befunde) x.urteil}, {Urteil.nachfragen});
    expect(
      b.frage,
      'Enthält „Gemüsesuppe“ Erdnuss, etwas vom Tier oder Alkohol?',
    );
  });

  test('Beispielkarte entspricht dem Entwurf', () {
    final liste = Abgleich(
      const Profil(
        allergien: {Stoff.erdnuss, Stoff.sellerie},
        ernaehrung: Ernaehrung.vegetarisch,
      ),
      beispielkarte,
    ).alle();
    expect(
      [for (final b in liste) (b.gericht.name, b.urteil)],
      [
        ('Bruschetta', Urteil.passt),
        ('Caprese', Urteil.passt),
        ('Pizza Margherita', Urteil.passt),
        ('Pasta al Pesto', Urteil.nachfragen),
        ('Risotto ai Funghi', Urteil.nachfragen),
        ('Minestrone', Urteil.passtNicht),
        ('Saltimbocca', Urteil.passtNicht),
      ],
    );
  });

  test('Karte übersteht Speichern und Laden', () {
    final kopie = Speisekarte.fromJson(beispielkarte.toJson());
    expect(kopie.toJson(), beispielkarte.toJson());
  });

  test('Unbekannter Stoff vom Server wirft und verschwindet nicht', () {
    expect(() => Stoff.ausSchluessel('neu'), throwsArgumentError);
  });
}
