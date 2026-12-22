import 'stoff.dart';

/// Ein Stoff, der typischerweise in einem Gericht steckt, ohne dass die Karte
/// ihn nennt.
class Vermutung {
  const Vermutung(this.stoff, this.grund);

  final Stoff stoff;

  /// Kurzer Satz, etwa „Pesto kann Erdnuss enthalten“.
  final String grund;

  Map<String, dynamic> toJson() => {'stoff': stoff.name, 'grund': grund};

  factory Vermutung.fromJson(Map<String, dynamic> json) => Vermutung(
    Stoff.ausSchluessel(json['stoff'] as String),
    json['grund'] as String,
  );
}

/// Was die Karte selbst über ein Gericht behauptet.
enum Kennzeichnung { vegetarisch, vegan }

class Gericht {
  const Gericht({
    required this.name,
    this.deutsch = '',
    this.beschreibung = '',
    this.abschnitt = '',
    this.preis = '',
    this.kuerzel = const [],
    this.genannt = const {},
    this.vermutet = const [],
    this.kennzeichnung,
    this.unleserlich = false,
  });

  /// So wie gedruckt, in der Sprache der Karte.
  final String name;

  /// Übersetzung, leer bei deutschen Karten.
  final String deutsch;
  final String beschreibung;
  final String abschnitt;
  final String preis;

  /// Kürzel hinter dem Gericht, so wie sie auf der Karte stehen.
  final List<String> kuerzel;

  /// Stoffe, die im Namen oder in der Beschreibung ausdrücklich vorkommen.
  final Set<Stoff> genannt;
  final List<Vermutung> vermutet;
  final Kennzeichnung? kennzeichnung;

  /// Text oder Kürzel ließen sich nicht sicher lesen.
  final bool unleserlich;

  Map<String, dynamic> toJson() => {
    'name': name,
    'deutsch': deutsch,
    'beschreibung': beschreibung,
    'abschnitt': abschnitt,
    'preis': preis,
    'kuerzel': kuerzel,
    'genannt': [for (final s in genannt) s.name],
    'vermutet': [for (final v in vermutet) v.toJson()],
    'kennzeichnung': kennzeichnung?.name ?? 'keine',
    'unleserlich': unleserlich,
  };

  factory Gericht.fromJson(Map<String, dynamic> json) => Gericht(
    name: json['name'] as String,
    deutsch: json['deutsch'] as String,
    beschreibung: json['beschreibung'] as String,
    abschnitt: json['abschnitt'] as String,
    preis: json['preis'] as String,
    kuerzel: List<String>.from(json['kuerzel'] as List),
    genannt: {
      for (final s in json['genannt'] as List) Stoff.ausSchluessel(s as String),
    },
    vermutet: [
      for (final v in json['vermutet'] as List)
        Vermutung.fromJson(v as Map<String, dynamic>),
    ],
    kennzeichnung: switch (json['kennzeichnung'] as String) {
      'keine' => null,
      final k => Kennzeichnung.values.byName(k),
    },
    unleserlich: json['unleserlich'] as bool,
  );
}

/// Eine Zeile der Legende, etwa „L = Sellerie“ oder „1 = mit Farbstoff“.
class Legendenzeile {
  const Legendenzeile(this.kuerzel, this.text, this.stoffe);

  final String kuerzel;
  final String text;

  /// Leer bei Zusatzstoffen, die kein Allergen sind.
  final Set<Stoff> stoffe;

  Map<String, dynamic> toJson() => {
    'kuerzel': kuerzel,
    'text': text,
    'stoffe': [for (final s in stoffe) s.name],
  };

  factory Legendenzeile.fromJson(Map<String, dynamic> json) => Legendenzeile(
    json['kuerzel'] as String,
    json['text'] as String,
    {for (final s in json['stoffe'] as List) Stoff.ausSchluessel(s as String)},
  );
}

/// Ergebnis für ein einzelnes Foto.
class GeleseneSeite {
  const GeleseneSeite({
    this.restaurant = '',
    this.gerichte = const [],
    this.legende = const [],
  });

  final String restaurant;
  final List<Gericht> gerichte;
  final List<Legendenzeile> legende;

  factory GeleseneSeite.fromJson(Map<String, dynamic> json) => GeleseneSeite(
    restaurant: json['restaurant'] as String,
    gerichte: [
      for (final g in json['gerichte'] as List)
        Gericht.fromJson(g as Map<String, dynamic>),
    ],
    legende: [
      for (final z in json['legende'] as List)
        Legendenzeile.fromJson(z as Map<String, dynamic>),
    ],
  );
}

class Speisekarte {
  Speisekarte({
    required this.id,
    required this.restaurant,
    required this.gelesenAm,
    required this.gerichte,
    this.legende = const [],
    this.ort,
    this.beispiel = false,
    this.getippt = false,
  });

  final String id;
  final String restaurant;
  final DateTime gelesenAm;
  final List<Gericht> gerichte;
  final List<Legendenzeile> legende;

  /// OpenStreetMap-Kennung des Restaurants, etwa „node/123“.
  final String? ort;
  final bool beispiel;

  /// Kein Foto, nur ein eingetippter Name. Dann ist nichts belegt und kein
  /// Urteil lautet „Passt“. Wird nie gespeichert.
  final bool getippt;

  /// Fügt Seiten zusammen. Die Legende einer Seite gilt für alle, oft steht sie
  /// nur ganz hinten.
  factory Speisekarte.ausSeiten(
    List<GeleseneSeite> seiten, {
    required DateTime gelesenAm,
    String? restaurant,
    String? ort,
  }) {
    final namen = [
      ?restaurant,
      for (final s in seiten)
        if (s.restaurant.isNotEmpty) s.restaurant,
    ];
    return Speisekarte(
      id: gelesenAm.microsecondsSinceEpoch.toString(),
      restaurant: namen.firstOrNull ?? 'Restaurant ohne Namen',
      gelesenAm: gelesenAm,
      gerichte: [for (final s in seiten) ...s.gerichte],
      legende: [for (final s in seiten) ...s.legende],
      ort: ort,
    );
  }

  static String _norm(String k) => k.trim().toLowerCase();

  late final Map<String, Legendenzeile> _nachKuerzel = () {
    final karte = <String, Legendenzeile>{};
    for (final z in legende) {
      // Erklären zwei Seiten dasselbe Kürzel verschieden, gilt beides.
      karte.update(
        _norm(z.kuerzel),
        (alt) =>
            Legendenzeile(alt.kuerzel, alt.text, {...alt.stoffe, ...z.stoffe}),
        ifAbsent: () => z,
      );
    }
    return karte;
  }();

  Legendenzeile? zeile(String kuerzel) => _nachKuerzel[_norm(kuerzel)];

  /// Alle Stoffe, für die es auf dieser Karte ein Kürzel gibt.
  late final Set<Stoff> inLegende = {for (final z in legende) ...z.stoffe};

  /// Gerichte tragen Kürzel, zu denen die Erklärung fehlt. Meist steht sie auf
  /// einer Seite, die noch nicht fotografiert ist.
  late final bool legendeFehlt = gerichte.any(
    (g) => g.kuerzel.any((k) => zeile(k) == null),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'restaurant': restaurant,
    'gelesenAm': gelesenAm.toIso8601String(),
    'gerichte': [for (final g in gerichte) g.toJson()],
    'legende': [for (final z in legende) z.toJson()],
    'ort': ort,
    'beispiel': beispiel,
  };

  factory Speisekarte.fromJson(Map<String, dynamic> json) => Speisekarte(
    id: json['id'] as String,
    restaurant: json['restaurant'] as String,
    gelesenAm: DateTime.parse(json['gelesenAm'] as String),
    gerichte: [
      for (final g in json['gerichte'] as List)
        Gericht.fromJson(g as Map<String, dynamic>),
    ],
    legende: [
      for (final z in json['legende'] as List)
        Legendenzeile.fromJson(z as Map<String, dynamic>),
    ],
    ort: json['ort'] as String?,
    beispiel: json['beispiel'] as bool? ?? false,
  );
}
