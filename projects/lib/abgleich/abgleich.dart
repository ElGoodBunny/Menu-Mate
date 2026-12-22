import '../daten/profil.dart';
import '../daten/speisekarte.dart';
import '../daten/stoff.dart';
import 'stichworte.dart';

/// Reihenfolge ist wichtig: Der höchste Wert gewinnt.
enum Urteil {
  passt('Passt'),
  nachfragen('Nachfragen'),
  passtNicht('Passt nicht');

  const Urteil(this.anzeige);
  final String anzeige;
}

/// Ergebnis für eine einzelne Regel des Profils.
class Befund {
  const Befund({
    required this.regel,
    required this.urteil,
    required this.kurz,
    required this.grund,
    this.frage,
  });

  /// Was im Profil steht, etwa „Erdnuss“ oder „Vegetarisch“.
  final String regel;
  final Urteil urteil;

  /// Für die rechte Spalte, etwa „steht auf der Karte“.
  final String kurz;

  /// Ganzer Satz für Liste und Kopf.
  final String grund;

  /// Worum es in der Frage ans Restaurant geht, etwa „Erdnuss“.
  final String? frage;
}

class Bewertung {
  const Bewertung(this.gericht, this.befunde);

  final Gericht gericht;
  final List<Befund> befunde;

  Urteil get urteil => befunde.fold(
    Urteil.passt,
    (u, b) => b.urteil.index > u.index ? b.urteil : u,
  );

  String get grund => urteil == Urteil.passt
      ? 'Kein Treffer in deinem Profil'
      : befunde.firstWhere((b) => b.urteil == urteil).grund;

  /// Satz zum Vorzeigen im Restaurant. `null`, wenn nichts offen ist.
  String? get frage {
    final offen = <String>{
      for (final b in befunde)
        if (b.urteil == Urteil.nachfragen && b.frage != null) b.frage!,
    }.toList();
    if (offen.isEmpty) return null;
    final liste = offen.length == 1
        ? offen.single
        : '${offen.sublist(0, offen.length - 1).join(', ')} oder ${offen.last}';
    return 'Enthält „${gericht.name}“ $liste?';
  }
}

/// Vergleicht eine gelesene Karte mit dem Profil. Läuft nur auf dem Gerät und
/// nur nach festen Regeln, ohne KI.
///
/// Grundsatz: „Passt“ braucht einen Beleg. Alles Unklare wird „Nachfragen“.
class Abgleich {
  const Abgleich(this.profil, this.karte);

  final Profil profil;
  final Speisekarte karte;

  /// Alle Gerichte, passende zuerst, sonst in der Reihenfolge der Karte.
  List<Bewertung> alle() {
    final liste = [for (final g in karte.gerichte) bewerte(g)];
    return [
      for (final u in Urteil.values) ...liste.where((b) => b.urteil == u),
    ];
  }

  Bewertung bewerte(Gericht gericht) {
    final lage = _Lage(karte, gericht);
    final befunde = [
      for (final s in Stoff.allergene)
        if (profil.allergien.contains(s)) _allergie(lage, s),
      for (final e in profil.eigene) _eigene(lage, e),
      if (profil.ernaehrung != Ernaehrung.alles) _ernaehrung(lage),
      for (final m in Meidung.values)
        if (profil.meidet.contains(m)) _meidung(lage, m),
    ];
    return Bewertung(gericht, [
      for (final b in befunde)
        if (karte.getippt && b.urteil == Urteil.passt) _ohneBeleg(b) else b,
    ]);
  }

  Befund _ohneBeleg(Befund b) => Befund(
    regel: b.regel,
    urteil: Urteil.nachfragen,
    kurz: 'nichts bekannt',
    grund: 'Ohne Karte lässt sich das nicht sicher sagen',
    frage: switch (b.regel) {
      'Vegetarisch' => 'Fleisch oder Fisch',
      'Vegan' => 'etwas vom Tier',
      'Nicht halal' => 'etwas, das nicht halal ist',
      'Nicht koscher' => 'etwas, das nicht koscher ist',
      final regel => regel.replaceFirst(' im Essen', ''),
    },
  );

  Befund _allergie(_Lage lage, Stoff s) {
    final name = s.anzeige;
    Befund nein(String kurz, String grund) => Befund(
      regel: name,
      urteil: Urteil.passtNicht,
      kurz: kurz,
      grund: grund,
    );
    Befund offen(String kurz, String grund) => Befund(
      regel: name,
      urteil: Urteil.nachfragen,
      kurz: kurz,
      grund: grund,
      frage: name,
    );

    if (lage.deklariert.contains(s)) {
      return nein('steht auf der Karte', '$name, steht auf der Karte');
    }
    if (lage.sicher.contains(s)) {
      return nein('im Gericht genannt', '$name ist im Gericht genannt');
    }
    if (lage.vermutung(s) case final grund?) return offen('möglich', grund);
    if (lage.gericht.unleserlich) {
      return offen('schlecht lesbar', 'Schlecht lesbar, bitte nachfragen');
    }
    if (lage.unbekannt.isNotEmpty) {
      return offen(
        'Kürzel unklar',
        'Kürzel ${lage.unbekannt.first} fehlt in der Legende',
      );
    }
    if (karte.inLegende.contains(s) && lage.hatAllergenKuerzel) {
      return Befund(
        regel: name,
        urteil: Urteil.passt,
        kurz: 'nicht angegeben',
        grund: '$name ist bei diesem Gericht nicht angegeben',
      );
    }
    return offen('keine Angabe', _keineAngabe(name));
  }

  String _keineAngabe(String wort) => karte.getippt
      ? 'Ob $wort drin ist, weiß nur das Restaurant'
      : 'Die Karte sagt nichts zu $wort';

  Befund _eigene(_Lage lage, String wort) {
    final klein = wort.toLowerCase();
    if (lage.text.contains(klein)) {
      return Befund(
        regel: wort,
        urteil: Urteil.passtNicht,
        kurz: 'im Gericht genannt',
        grund: '$wort ist im Gericht genannt',
      );
    }
    return Befund(
      regel: wort,
      urteil: Urteil.nachfragen,
      kurz: 'keine Angabe',
      grund: _keineAngabe(wort),
      frage: wort,
    );
  }

  static const _tier = [
    Stoff.fleisch,
    Stoff.schwein,
    Stoff.rind,
    Stoff.gefluegel,
    Stoff.fisch,
    Stoff.krebstiere,
    Stoff.weichtiere,
    Stoff.gelatine,
  ];
  static const _vomTier = [Stoff.milch, Stoff.ei, Stoff.honig];
  static const _fleisch = [
    Stoff.fleisch,
    Stoff.schwein,
    Stoff.rind,
    Stoff.gefluegel,
  ];

  Befund _ernaehrung(_Lage lage) {
    final vegan = profil.ernaehrung == Ernaehrung.vegan;
    final kennzeichnung = lage.gericht.kennzeichnung;
    return _verbot(
      lage,
      regel: profil.ernaehrung.anzeige,
      verboten: [..._tier, if (vegan) ..._vomTier],
      zugesagt: vegan
          ? kennzeichnung == Kennzeichnung.vegan
          : kennzeichnung != null,
    );
  }

  Befund _meidung(_Lage lage, Meidung m) {
    final fleischlos = lage.gericht.kennzeichnung != null;
    switch (m) {
      case Meidung.alkohol:
        return _verbot(lage, regel: m.anzeige, verboten: [Stoff.alkohol]);
      case Meidung.schwein:
        final b = _verbot(
          lage,
          regel: m.anzeige,
          verboten: [Stoff.schwein],
          zugesagt: fleischlos,
        );
        return b.urteil == Urteil.passt && lage.fleischUnklar
            ? _welchesFleisch(m)
            : b;
      case Meidung.nichtHalal:
        final b = _verbot(
          lage,
          regel: m.anzeige,
          verboten: [Stoff.schwein],
          zugesagt: fleischlos,
        );
        if (b.urteil == Urteil.passtNicht) return b;
        final alkohol = _verbot(
          lage,
          regel: m.anzeige,
          verboten: [Stoff.alkohol],
        );
        if (alkohol.urteil.index > b.urteil.index) return alkohol;
        return b.urteil == Urteil.passt
            ? _fleischArt(lage, m, 'halal') ?? b
            : b;
      case Meidung.nichtKoscher:
        final b = _verbot(
          lage,
          regel: m.anzeige,
          verboten: [Stoff.schwein, Stoff.krebstiere, Stoff.weichtiere],
          zugesagt: fleischlos,
        );
        if (b.urteil != Urteil.passt) return b;
        if (lage.sicherOderDeklariert(Stoff.milch) &&
            _fleisch.any(lage.sicherOderDeklariert)) {
          return Befund(
            regel: m.anzeige,
            urteil: Urteil.passtNicht,
            kurz: 'Fleisch mit Milch',
            grund: 'Fleisch und Milch in einem Gericht',
          );
        }
        return _fleischArt(lage, m, 'koscher') ?? b;
    }
  }

  Befund _welchesFleisch(Meidung m) => Befund(
    regel: m.anzeige,
    urteil: Urteil.nachfragen,
    kurz: 'welches Fleisch?',
    grund: 'Die Karte sagt nicht, welches Fleisch',
    frage: 'Schweinefleisch',
  );

  Befund? _fleischArt(_Lage lage, Meidung m, String art) {
    if (lage.gericht.kennzeichnung != null) return null;
    final betroffen = [
      ..._fleisch,
      Stoff.gelatine,
    ].any((s) => lage.sicherOderDeklariert(s) || lage.vermutung(s) != null);
    if (!betroffen) return null;
    return Befund(
      regel: m.anzeige,
      urteil: Urteil.nachfragen,
      kurz: '$art?',
      grund: 'Die Karte sagt nicht, ob das Fleisch $art ist',
      frage: 'Fleisch, das nicht $art ist',
    );
  }

  Befund _verbot(
    _Lage lage, {
    required String regel,
    required List<Stoff> verboten,
    bool zugesagt = false,
  }) {
    final drin = verboten.where(lage.sicherOderDeklariert).toList();
    if (drin.isNotEmpty) {
      final name = drin.first.anzeige;
      // Mit Zusage widerspricht sich die Karte, dann hilft nur Nachfragen.
      return Befund(
        regel: regel,
        urteil: zugesagt ? Urteil.nachfragen : Urteil.passtNicht,
        kurz: name,
        grund: zugesagt ? 'Als $regel markiert, aber mit $name' : 'Mit $name',
        frage: zugesagt ? name : null,
      );
    }
    if (zugesagt) {
      return Befund(
        regel: regel,
        urteil: Urteil.passt,
        kurz: 'so gekennzeichnet',
        grund: 'Auf der Karte so gekennzeichnet',
      );
    }
    for (final s in verboten) {
      if (lage.vermutung(s) case final grund?) {
        return Befund(
          regel: regel,
          urteil: Urteil.nachfragen,
          kurz: '${s.anzeige} möglich',
          grund: grund,
          frage: s.anzeige,
        );
      }
    }
    if (lage.gericht.unleserlich) {
      return Befund(
        regel: regel,
        urteil: Urteil.nachfragen,
        kurz: 'schlecht lesbar',
        grund: 'Schlecht lesbar, bitte nachfragen',
        frage: verboten.first.anzeige,
      );
    }
    return Befund(
      regel: regel,
      urteil: Urteil.passt,
      kurz: 'kein Hinweis',
      grund: 'Kein Hinweis auf der Karte',
    );
  }
}

/// Was sich über ein Gericht aus Kürzeln, Text und KI zusammentragen lässt.
class _Lage {
  _Lage(Speisekarte karte, this.gericht)
    : text = '${gericht.name} ${gericht.beschreibung} ${gericht.deutsch}'
          .toLowerCase() {
    for (final k in gericht.kuerzel) {
      final zeile = karte.zeile(k);
      if (zeile == null) {
        unbekannt.add(k);
      } else {
        deklariert.addAll(zeile.stoffe);
      }
    }
    // Kürzel für Zusatzstoffe wie „1 = mit Farbstoff“ sagen nichts über
    // Allergene, deshalb zählen sie hier nicht.
    hatAllergenKuerzel = deklariert.any((s) => s.allergen);

    final funde = Stichworte.suche(text);
    final vegan = gericht.kennzeichnung == Kennzeichnung.vegan;
    final fleischlos = gericht.kennzeichnung != null;
    for (final MapEntry(key: s, value: wort) in funde.entries) {
      // „Vegane Wurst“ enthält das Wort Wurst, aber kein Fleisch. Für
      // Allergien bleibt es trotzdem eine Nachfrage wert.
      final ersatz =
          (fleischlos && Abgleich._tier.contains(s)) ||
          (vegan && Abgleich._vomTier.contains(s));
      if (ersatz && !gericht.genannt.contains(s)) {
        _ersatz[s] = '„$wort“ steht im Text, bitte nachfragen';
      } else {
        sicher.add(s);
      }
    }
    sicher.addAll(gericht.genannt);
    for (final s in Stichworte.nurVerneint(text)) {
      if (!sicher.contains(s)) {
        _ersatz[s] = 'Laut Karte ohne ${s.anzeige}, bitte bestätigen lassen';
      }
    }
  }

  final Gericht gericht;
  final String text;

  /// Per Kürzel und Legende angegeben.
  final Set<Stoff> deklariert = {};

  /// Im Text genannt.
  final Set<Stoff> sicher = {};
  final List<String> unbekannt = [];
  late final bool hatAllergenKuerzel;
  final Map<Stoff, String> _ersatz = {};

  bool sicherOderDeklariert(Stoff s) =>
      sicher.contains(s) || deklariert.contains(s);

  String? vermutung(Stoff s) {
    for (final v in gericht.vermutet) {
      if (v.stoff == s) return v.grund;
    }
    return _ersatz[s];
  }

  /// Fleisch ist genannt, aber nicht welches.
  bool get fleischUnklar =>
      sicherOderDeklariert(Stoff.fleisch) &&
      !sicherOderDeklariert(Stoff.rind) &&
      !sicherOderDeklariert(Stoff.gefluegel) &&
      !RegExp('lamm|hirsch|reh').hasMatch(text);
}
