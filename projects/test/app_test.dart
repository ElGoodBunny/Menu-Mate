import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:menu_mate/app_zustand.dart';
import 'package:menu_mate/daten/profil.dart';
import 'package:menu_mate/daten/speisekarte.dart';
import 'package:menu_mate/daten/stoff.dart';
import 'package:menu_mate/dienste/fotos.dart';
import 'package:menu_mate/dienste/ortung.dart';
import 'package:menu_mate/dienste/server.dart';
import 'package:menu_mate/dienste/speicher.dart';
import 'package:menu_mate/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _Fotos extends Fotos {
  _Fotos(this.bild);
  final Uint8List bild;
  int aufnahmen = 0;

  @override
  Future<Uint8List?> kamera() async {
    aufnahmen++;
    return bild;
  }

  @override
  Future<List<Uint8List>> verlorene() async => [];
}

class _Ortung extends Ortung {
  int gefragt = 0;

  @override
  Future<Punkt> hier() async {
    gefragt++;
    throw const OrtungFehler('Test ohne Standort.');
  }
}

Map<String, dynamic> _seite({
  List<Map<String, dynamic>> gerichte = const [],
  List<Map<String, dynamic>> legende = const [],
}) => {
  'istSpeisekarte': true,
  'restaurant': 'Casa Prueba',
  'gerichte': gerichte,
  'legende': legende,
};

final _pollo = {
  'name': 'Pollo con salsa de cacahuetes',
  'deutsch': 'Hähnchen mit Erdnusssauce',
  'beschreibung': '',
  'abschnitt': '',
  'preis': '12 €',
  'kuerzel': <String>[],
  'genannt': <String>[],
  'vermutet': <Map<String, dynamic>>[],
  'kennzeichnung': 'keine',
  'unleserlich': false,
};

void main() {
  late _Fotos fotos;
  late _Ortung ortung;
  final jpeg = img.encodeJpg(img.Image(width: 40, height: 60));

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    fotos = _Fotos(jpeg);
    ortung = _Ortung();
  });

  Future<AppZustand> starte(
    WidgetTester tester, {
    Profil profil = const Profil(),
    Future<http.Response> Function(http.Request)? antwort,
  }) async {
    final zustand = AppZustand(Speicher());
    if (!profil.istLeer) await Speicher().speichereProfil(profil);
    await zustand.lade();
    await tester.pumpWidget(
      MenuMate(
        zustand: zustand,
        fotos: fotos,
        ortung: ortung,
        server: Server(
          adresse: 'https://server.test',
          client: MockClient(antwort ?? (_) async => http.Response('', 500)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return zustand;
  }

  Future<void> tippe(WidgetTester tester, Finder ziel) async {
    if (ziel.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        ziel,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(ziel);
    await tester.pumpAndSettle();
    await tester.tap(ziel);
    await tester.pumpAndSettle();
  }

  /// Bildverarbeitung läuft in einem Isolate, also in echter Zeit.
  Future<void> lies(WidgetTester tester, String knopf) async {
    await tester.runAsync(() async {
      await tester.tap(find.text(knopf));
      await Future<void>.delayed(const Duration(milliseconds: 1500));
    });
    await tester.pumpAndSettle();
  }

  const erdnuss = Profil(allergien: {Stoff.erdnuss});

  testWidgets('Beispielkarte führt bis zur großen Frage', (tester) async {
    await starte(
      tester,
      profil: const Profil(allergien: {Stoff.erdnuss, Stoff.sellerie}),
    );
    await tippe(tester, find.text('Beispielkarte ansehen'));
    expect(find.text('Erfundene Karte zum Ausprobieren.'), findsOneWidget);
    await tippe(tester, find.text('Pasta al Pesto'));
    expect(find.text('Pesto kann Erdnuss enthalten'), findsOneWidget);
    await tippe(tester, find.text('Groß anzeigen'));
    expect(find.text('Enthält „Pasta al Pesto“ Erdnuss?'), findsOneWidget);
  });

  testWidgets('Ohne Profil gibt es kein Urteil', (tester) async {
    await starte(tester);
    await tippe(tester, find.text('Beispielkarte ansehen'));
    expect(find.text('7 Gerichte gelesen'), findsOneWidget);
    expect(find.bySemanticsLabel('Passt'), findsNothing);
  });

  testWidgets('Ohne Zustimmung öffnet sich keine Kamera', (tester) async {
    final zustand = await starte(tester);
    await tippe(tester, find.text('Kamera öffnen'));
    expect(find.text('Bevor du deine erste Karte scannst'), findsOneWidget);
    await tippe(tester, find.text('Nicht jetzt'));
    expect(fotos.aufnahmen, 0);
    expect(zustand.einwilligung, isFalse);
  });

  testWidgets('Spanische Karte: Foto, Lesen, Urteil, gespeichert', (
    tester,
  ) async {
    final anfragen = <http.Request>[];
    final zustand = await starte(
      tester,
      profil: erdnuss,
      antwort: (r) async {
        anfragen.add(r);
        return http.Response.bytes(
          utf8.encode(jsonEncode(_seite(gerichte: [_pollo]))),
          200,
        );
      },
    );
    await tippe(tester, find.text('Kamera öffnen'));
    await tippe(tester, find.text('Einverstanden'));
    expect(find.text('1 Seite'), findsOneWidget);
    await lies(tester, 'Karte lesen');

    expect(find.text('Casa Prueba'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Passt nicht')), findsWidgets);
    expect(zustand.karten.single.restaurant, 'Casa Prueba');

    // Das Profil darf das Gerät nie verlassen.
    final anfrage = anfragen.single;
    expect((jsonDecode(anfrage.body) as Map).keys, ['seite']);
    expect(
      '${anfrage.url}${anfrage.headers}'.toLowerCase(),
      isNot(contains('erdnuss')),
    );
  });

  testWidgets('Fehler beim Lesen bleibt sichtbar und lässt sich wiederholen', (
    tester,
  ) async {
    var versuche = 0;
    final zustand = await starte(
      tester,
      antwort: (_) async {
        versuche++;
        return versuche == 1
            ? http.Response(
                jsonEncode({'meldung': 'Gerade ist viel los.'}),
                503,
              )
            : http.Response.bytes(
                utf8.encode(jsonEncode(_seite(gerichte: [_pollo]))),
                200,
              );
      },
    );
    await zustand.setzeEinwilligung(true);
    await tippe(tester, find.text('Kamera öffnen'));
    await lies(tester, 'Karte lesen');
    expect(find.text('Gerade ist viel los.'), findsOneWidget);
    expect(zustand.karten, isEmpty);
    await lies(tester, 'Noch einmal versuchen');
    expect(zustand.karten, hasLength(1));
  });

  testWidgets('Gericht eintippen: Pad Thai bei Erdnussallergie', (
    tester,
  ) async {
    http.Request? anfrage;
    final zustand = await starte(
      tester,
      profil: erdnuss,
      antwort: (r) async {
        anfrage = r;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode(
              _seite(
                gerichte: [
                  {
                    ..._pollo,
                    'name': 'Pad Thai',
                    'deutsch': '',
                    'vermutet': [
                      {
                        'stoff': 'erdnuss',
                        'grund': 'Pad Thai enthält meist Erdnuss',
                      },
                    ],
                  },
                ],
              ),
            ),
          ),
          200,
        );
      },
    );
    await tester.enterText(find.byType(TextField), 'pad thai');
    await tippe(tester, find.byTooltip('Gericht prüfen'));
    await tippe(tester, find.text('Einverstanden'));
    expect(find.text('Pad Thai enthält meist Erdnuss'), findsOneWidget);
    expect(find.text('Nachfragen'), findsOneWidget);
    expect(jsonDecode(anfrage!.body), {'gericht': 'pad thai'});
    expect(zustand.karten, isEmpty);
  });

  testWidgets('Datenschutz ist vor der Zustimmung lesbar', (tester) async {
    await starte(tester);
    await tippe(tester, find.text('Kamera öffnen'));
    await tippe(tester, find.text('Datenschutzerklärung'));
    expect(find.text('Kurz gesagt'), findsOneWidget);
  });

  testWidgets('Standort wird erst nach dem Tippen gefragt', (tester) async {
    await starte(tester);
    await tippe(tester, find.bySemanticsLabel('In der Nähe'));
    expect(ortung.gefragt, 0);
    await tippe(tester, find.text('Meinen Standort verwenden'));
    expect(ortung.gefragt, 1);
    expect(find.text('Test ohne Standort.'), findsOneWidget);
  });

  testWidgets('Profil überlebt einen Neustart', (tester) async {
    await starte(tester);
    await tippe(tester, find.bySemanticsLabel('Profil'));
    await tippe(tester, find.text('Hinzufügen'));
    await tippe(tester, find.text('Erdnuss'));
    await tester.enterText(find.byType(TextField), 'milch');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    final neu = await Speicher().ladeProfil();
    expect(neu!.allergien, {Stoff.erdnuss, Stoff.milch});
    expect(neu.eigene, isEmpty);
  });

  testWidgets('Unlesbares Profil wird gemeldet, nicht verschwiegen', (
    tester,
  ) async {
    await SharedPreferencesAsync().setString(
      'profil_v2',
      '{"allergien":["unbekannt"]}',
    );
    await starte(tester);
    expect(find.text('Dein Profil ist nicht lesbar'), findsOneWidget);
  });

  for (final plattform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets(
      'Doppelte Schriftgröße passt auf ein kleines Handy, $plattform',
      variant: TargetPlatformVariant.only(plattform),
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await starte(tester, profil: erdnuss);
        for (final bereich in ['In der Nähe', 'Profil', 'Prüfen']) {
          await tippe(tester, find.bySemanticsLabel(bereich));
        }
        await tippe(tester, find.text('Beispielkarte ansehen'));
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('Fotos verlieren Aufnahmeort und werden kleiner', () {
    final gross = img.Image(width: 3000, height: 1500);
    gross.exif.gpsIfd['GPSLatitudeRef'] = 'N';
    final klein = img.decodeJpg(Fotos.bereiteVor(img.encodeJpg(gross))!)!;
    expect((klein.width, klein.height), (2000, 1000));
    expect(klein.exif.gpsIfd.isEmpty, isTrue);
    expect(Fotos.bereiteVor(Uint8List.fromList([1, 2, 3])), isNull);
  });

  test('Legende von der letzten Seite gilt für alle Seiten', () {
    final karte = Speisekarte.ausSeiten(const [
      GeleseneSeite(
        restaurant: 'A',
        gerichte: [
          Gericht(name: 'Suppe', kuerzel: ['L']),
        ],
      ),
      GeleseneSeite(
        legende: [
          Legendenzeile('L', 'Sellerie', {Stoff.sellerie}),
        ],
      ),
    ], gelesenAm: DateTime(2026));
    expect(karte.legendeFehlt, isFalse);
    expect(karte.zeile('l')!.stoffe, {Stoff.sellerie});
  });
}
