/// Alles, was Menu Mate in einem Gericht unterscheidet.
///
/// Die ersten 14 sind die Allergene, die Restaurants in der EU angeben müssen.
/// Die Namen der Werte sind zugleich die Schlüssel in der Antwort des Servers.
enum Stoff {
  gluten('Gluten', allergen: true),
  krebstiere('Krebstiere', allergen: true),
  ei('Ei', allergen: true),
  fisch('Fisch', allergen: true),
  erdnuss('Erdnuss', allergen: true),
  soja('Soja', allergen: true),
  milch('Milch', allergen: true),
  schalenfruechte('Nüsse', allergen: true),
  sellerie('Sellerie', allergen: true),
  senf('Senf', allergen: true),
  sesam('Sesam', allergen: true),
  sulfite('Sulfite', allergen: true),
  lupine('Lupine', allergen: true),
  weichtiere('Weichtiere', allergen: true),
  schwein('Schweinefleisch'),
  rind('Rindfleisch'),
  gefluegel('Geflügel'),
  fleisch('Fleisch'),
  alkohol('Alkohol'),
  gelatine('Gelatine'),
  honig('Honig');

  const Stoff(this.anzeige, {this.allergen = false});

  final String anzeige;
  final bool allergen;

  static final List<Stoff> allergene = [
    for (final s in values)
      if (s.allergen) s,
  ];

  /// Unbekannte Schlüssel werfen. Ein still verschlucktes Allergen wäre
  /// gefährlicher als eine Fehlermeldung.
  static Stoff ausSchluessel(String schluessel) => values.byName(schluessel);
}
