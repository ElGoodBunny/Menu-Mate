class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.breite,
    required this.laenge,
    this.kueche = '',
  });

  /// OpenStreetMap-Kennung, etwa „node/123“.
  final String id;
  final String name;
  final double breite;
  final double laenge;
  final String kueche;

  factory Restaurant.fromJson(Map<String, dynamic> json) => Restaurant(
    id: json['id'] as String,
    name: json['name'] as String,
    breite: (json['breite'] as num).toDouble(),
    laenge: (json['laenge'] as num).toDouble(),
    kueche: json['kueche'] as String? ?? '',
  );
}
