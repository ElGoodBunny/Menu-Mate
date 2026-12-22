import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../daten/restaurant.dart';
import '../daten/speisekarte.dart';

/// Fehler mit einem Text, der so auf dem Bildschirm stehen kann.
class ServerFehler implements Exception {
  const ServerFehler(this.text);
  final String text;

  @override
  String toString() => text;
}

/// Die zwei Funktionen auf dem Server. Das Profil geht nie dorthin.
class Server {
  Server({
    http.Client? client,
    this.adresse = Config.server,
    this.schluessel = Config.schluessel,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String adresse;
  final String schluessel;

  /// Liest ein Foto. Mehrere Seiten schickt die App gleichzeitig einzeln.
  Future<GeleseneSeite> leseSeite(Uint8List jpeg, String geraet) async {
    final json = await _sende(
      'karte-lesen',
      const Duration(seconds: 155),
      (uri, kopf) => _client.post(
        uri,
        headers: {
          ...kopf,
          'content-type': 'application/json',
          'x-geraet': geraet,
        },
        body: jsonEncode({'seite': base64Encode(jpeg)}),
      ),
    );
    if (json['istSpeisekarte'] != true) {
      throw const ServerFehler('Auf diesem Foto ist keine Speisekarte.');
    }
    return GeleseneSeite.fromJson(json);
  }

  /// Schickt nur eine auf etwa einen Kilometer gerundete Position.
  Future<List<Restaurant>> restaurants(double breite, double laenge) async {
    final json = await _sende(
      'restaurants?breite=${breite.toStringAsFixed(2)}'
      '&laenge=${laenge.toStringAsFixed(2)}',
      const Duration(seconds: 40),
      (uri, kopf) => _client.get(uri, headers: kopf),
    );
    return [
      for (final r in json['restaurants'] as List)
        Restaurant.fromJson(r as Map<String, dynamic>),
    ];
  }

  Future<Map<String, dynamic>> _sende(
    String pfad,
    Duration geduld,
    Future<http.Response> Function(Uri uri, Map<String, String> kopf) anfrage,
  ) async {
    if (adresse.isEmpty) {
      throw const ServerFehler(
        'Diese Testversion ist noch mit keinem Server verbunden. '
        'Die Beispielkarte kannst du trotzdem ansehen.',
      );
    }
    final http.Response antwort;
    try {
      antwort = await anfrage(Uri.parse('$adresse/$pfad'), {
        'apikey': schluessel,
        'authorization': 'Bearer $schluessel',
      }).timeout(geduld);
    } on TimeoutException {
      throw const ServerFehler(
        'Das dauert zu lange. Versuch es bitte noch einmal.',
      );
    } on http.ClientException {
      throw const ServerFehler(
        'Keine Verbindung. Prüf dein Internet und versuch es noch einmal.',
      );
    }
    final text = utf8.decode(antwort.bodyBytes, allowMalformed: true);
    if (antwort.statusCode == 200) {
      return jsonDecode(text) as Map<String, dynamic>;
    }
    throw ServerFehler(_meldung(text));
  }

  /// Der Server schickt bei bekannten Fehlern einen fertigen Satz mit.
  static String _meldung(String text) {
    try {
      if (jsonDecode(text) case {'meldung': final String meldung}) {
        return meldung;
      }
    } on FormatException {
      // Kein JSON, etwa eine Fehlerseite des Netzbetreibers.
    }
    return 'Der Server antwortet gerade nicht richtig. '
        'Versuch es später noch einmal.';
  }
}
