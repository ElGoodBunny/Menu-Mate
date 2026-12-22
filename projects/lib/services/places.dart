import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;

class OsmService {
  final List<Uri> _endpoints = [
    Uri.parse("https://overpass-api.de/api/interpreter"),
    Uri.parse("https://overpass.kumi.systems/api/interpreter"),
    Uri.parse("https://overpass.nchc.org.tw/api/interpreter"),
  ];

  Future<List<Map<String, dynamic>>> nearbyRestaurants({
    required double lat,
    required double lng,
    int radiusMeters = 900,
    int maxResults = 25,
  }) async {
    final query =
        """
[out:json][timeout:15];
(
  node(around:$radiusMeters,$lat,$lng)[amenity=restaurant];
  way(around:$radiusMeters,$lat,$lng)[amenity=restaurant];
  relation(around:$radiusMeters,$lat,$lng)[amenity=restaurant];
);
out center $maxResults;
""";

    for (final endpoint in _endpoints) {
      for (int attempt = 0; attempt < 2; attempt++) {
        try {
          final res = await http
              .post(endpoint, body: {"data": query})
              .timeout(const Duration(seconds: 20));

          if (res.statusCode != 200) {
            throw Exception("Overpass HTTP ${res.statusCode}");
          }
          if (!res.body.trimLeft().startsWith("{")) {
            throw Exception(
              "Overpass hat kein JSON geliefert (wahrscheinlich überlastet).",
            );
          }

          final data = jsonDecode(res.body);
          final elements = (data["elements"] as List)
              .cast<Map<String, dynamic>>();

          final results = <Map<String, dynamic>>[];

          for (final e in elements) {
            final tags = (e["tags"] ?? {}) as Map<String, dynamic>;
            final name = tags["name"] ?? "Unbenanntes Restaurant";

            // Extract OSM ID
            final osmType = e["type"] ?? "node";
            final osmId = e["id"];
            final osmIdString = "$osmType/$osmId";

            double rLat;
            double rLng;

            if (e["type"] == "node") {
              rLat = (e["lat"] as num).toDouble();
              rLng = (e["lon"] as num).toDouble();
            } else {
              final c = e["center"] as Map<String, dynamic>;
              rLat = (c["lat"] as num).toDouble();
              rLng = (c["lon"] as num).toDouble();
            }

            final street = tags["addr:street"];
            final housenumber = tags["addr:housenumber"];
            final city = tags["addr:city"];
            final addressParts = [?street, ?housenumber, ?city];
            final address = addressParts.join(" ");
            final website = tags["website"];
            final websiteMenu = tags["website:menu"];

            results.add({
              "name": name,
              "osm_id": osmIdString,
              "lat": rLat,
              "lng": rLng,
              "address": address,
              "website": website,
              "website_menu": websiteMenu,
              "has_menu": websiteMenu != null,
            });
          }

          return results;
        } catch (_) {
          await Future.delayed(
            Duration(milliseconds: 400 + Random().nextInt(600)),
          );
        }
      }
    }

    throw Exception(
      "Overpass ist aktuell überlastet. Bitte später erneut versuchen.",
    );
  }
}
