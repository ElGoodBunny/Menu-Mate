import 'stoff.dart';

enum Ernaehrung {
  alles('Alles'),
  vegetarisch('Vegetarisch'),
  vegan('Vegan');

  const Ernaehrung(this.anzeige);
  final String anzeige;
}

/// Regeln unter „Das esse ich nicht“. Nach dem Glauben fragt die App nie.
enum Meidung {
  schwein('Schweinefleisch'),
  alkohol('Alkohol im Essen'),
  nichtHalal('Nicht halal'),
  nichtKoscher('Nicht koscher');

  const Meidung(this.anzeige);
  final String anzeige;
}

class Profil {
  const Profil({
    this.allergien = const {},
    this.eigene = const [],
    this.ernaehrung = Ernaehrung.alles,
    this.meidet = const {},
  });

  final Set<Stoff> allergien;

  /// Selbst eingetippte Unverträglichkeiten, etwa „Kiwi“.
  final List<String> eigene;
  final Ernaehrung ernaehrung;
  final Set<Meidung> meidet;

  bool get istLeer =>
      allergien.isEmpty &&
      eigene.isEmpty &&
      ernaehrung == Ernaehrung.alles &&
      meidet.isEmpty;

  Profil mit({
    Set<Stoff>? allergien,
    List<String>? eigene,
    Ernaehrung? ernaehrung,
    Set<Meidung>? meidet,
  }) => Profil(
    allergien: allergien ?? this.allergien,
    eigene: eigene ?? this.eigene,
    ernaehrung: ernaehrung ?? this.ernaehrung,
    meidet: meidet ?? this.meidet,
  );

  Map<String, dynamic> toJson() => {
    'allergien': [for (final s in allergien) s.name],
    'eigene': eigene,
    'ernaehrung': ernaehrung.name,
    'meidet': [for (final m in meidet) m.name],
  };

  factory Profil.fromJson(Map<String, dynamic> json) => Profil(
    allergien: {
      for (final s in json['allergien'] as List)
        Stoff.ausSchluessel(s as String),
    },
    eigene: List<String>.from(json['eigene'] as List),
    ernaehrung: Ernaehrung.values.byName(json['ernaehrung'] as String),
    meidet: {
      for (final m in json['meidet'] as List)
        Meidung.values.byName(m as String),
    },
  );
}
