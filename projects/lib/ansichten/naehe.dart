import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../abgleich/abgleich.dart';
import '../app_zustand.dart';
import '../config.dart';
import '../daten/restaurant.dart';
import '../design/bausteine.dart';
import '../design/farben.dart';
import '../design/symbole.dart';
import '../design/thema.dart';
import '../dienste/ortung.dart';
import '../dienste/server.dart';
import 'ergebnis.dart';
import 'scan.dart';
import 'start.dart';

class Naehe extends StatefulWidget {
  const Naehe({super.key});

  @override
  State<Naehe> createState() => _NaeheState();
}

class _NaeheState extends State<Naehe> {
  final _suche = TextEditingController();
  final _karte = MapController();

  Punkt? _mitte;
  bool _eigenerOrt = false;
  List<Restaurant> _restaurants = const [];
  bool _laedt = false;
  String? _fehler;
  bool _einstellungen = false;

  @override
  void dispose() {
    _suche.dispose();
    _karte.dispose();
    super.dispose();
  }

  Future<void> _lade(
    Future<Punkt> Function() ort, {
    required bool eigener,
  }) async {
    final server = context.read<Server>();
    setState(() {
      _laedt = true;
      _fehler = null;
      _einstellungen = false;
    });
    try {
      final mitte = await ort();
      final gefunden = await server.restaurants(mitte.breite, mitte.laenge);
      if (!mounted) return;
      gefunden.sort((a, b) => _meter(a, mitte).compareTo(_meter(b, mitte)));
      final vorher = _mitte;
      setState(() {
        _mitte = mitte;
        _eigenerOrt = eigener;
        _restaurants = gefunden;
      });
      if (vorher != null) {
        _karte.move(LatLng(mitte.breite, mitte.laenge), 15);
      }
    } on OrtungFehler catch (e) {
      _fehler = e.text;
      _einstellungen = e.einstellungen;
    } on ServerFehler catch (e) {
      _fehler = e.text;
    } finally {
      if (mounted) setState(() => _laedt = false);
    }
  }

  static double _meter(Restaurant r, Punkt mitte) =>
      Ortung.meter((breite: r.breite, laenge: r.laenge), mitte);

  void _oeffne(Restaurant r) {
    final karte = context.read<AppZustand>().karteFuer(r.id);
    if (karte != null) {
      zeigeErgebnis(context, karte);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (blatt) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(r.name, style: Schrift.h2),
              const SizedBox(height: 8),
              const Text('Von hier hast du noch keine Karte gelesen.'),
              const SizedBox(height: 24),
              Knopf(
                'Speisekarte scannen',
                symbol: Symbol.kamera,
                beimTippen: () {
                  Navigator.of(blatt).pop();
                  starteScan(context, Quelle.kamera, restaurant: r);
                },
              ),
              const SizedBox(height: 8),
              Knopf(
                'Foto wählen',
                art: KnopfArt.text,
                beimTippen: () {
                  Navigator.of(blatt).pop();
                  starteScan(context, Quelle.mediathek, restaurant: r);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final zustand = context.watch<AppZustand>();
    final ortung = context.read<Ortung>();
    final mitte = _mitte;
    return Seite(
      abstand: 12,
      kinder: [
        const Titel('In der Nähe'),
        TextField(
          controller: _suche,
          textInputAction: TextInputAction.search,
          onSubmitted: (text) {
            final ort = text.trim();
            if (ort.isNotEmpty) _lade(() => ortung.suche(ort), eigener: false);
          },
          decoration: InputDecoration(
            hintText: 'Ort oder Straße',
            prefixIcon: const Padding(
              padding: EdgeInsets.all(12),
              child: Zeichen(Symbol.suche),
            ),
            filled: true,
            fillColor: context.farben.kachel,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Knopf(
            'Meinen Standort verwenden',
            symbol: Symbol.standort,
            art: mitte == null ? KnopfArt.voll : KnopfArt.text,
            beimTippen: _laedt ? null : () => _lade(ortung.hier, eigener: true),
          ),
        ),
        if (mitte == null && _fehler == null && !_laedt)
          const Hinweis(
            'Dein Standort wird auf etwa einen Kilometer gerundet, bevor er '
            'das Gerät verlässt.',
          ),
        if (_laedt)
          Semantics(liveRegion: true, child: const Hinweis('Wird geladen …')),
        if (_fehler case final text?)
          Kachel(
            kinder: [
              Semantics(liveRegion: true, child: Text(text)),
              if (_einstellungen)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Knopf(
                    'Einstellungen öffnen',
                    art: KnopfArt.text,
                    beimTippen: ortung.oeffneEinstellungen,
                  ),
                ),
            ],
          ),
        if (mitte != null) ...[
          _Umgebung(
            regler: _karte,
            mitte: mitte,
            eigenerOrt: _eigenerOrt,
            restaurants: _restaurants.take(40).toList(),
            gelesen: (r) => zustand.karteFuer(r.id) != null,
            beimTippen: _oeffne,
          ),
          if (_restaurants.isEmpty)
            const Hinweis('Hier ist kein Restaurant eingetragen.')
          else
            Kachel.liste(
              titel: 'Um dich herum',
              kinder: mitLinien(context, [
                for (final r in _restaurants.take(40))
                  Zeile(
                    text: r.name,
                    neben: switch (zustand.karteFuer(r.id)) {
                      null => 'Karte noch nicht gelesen',
                      final k => zusammenfassung(Abgleich(zustand.profil, k)),
                    },
                    rechts: entfernung(_meter(r, mitte)),
                    beimTippen: () => _oeffne(r),
                  ),
              ]),
            ),
        ],
      ],
    );
  }
}

class _Umgebung extends StatelessWidget {
  const _Umgebung({
    required this.regler,
    required this.mitte,
    required this.eigenerOrt,
    required this.restaurants,
    required this.gelesen,
    required this.beimTippen,
  });

  final MapController regler;
  final Punkt mitte;
  final bool eigenerOrt;
  final List<Restaurant> restaurants;
  final bool Function(Restaurant) gelesen;
  final ValueChanged<Restaurant> beimTippen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Die Liste darunter sagt dasselbe, nur besser vorlesbar.
      ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 280,
            child: FlutterMap(
              mapController: regler,
              options: MapOptions(
                initialCenter: LatLng(mitte.breite, mitte.laenge),
                initialZoom: 15,
                maxZoom: 18,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: Config.kacheln,
                  userAgentPackageName: Config.appId,
                  maxNativeZoom: 19,
                ),
                MarkerLayer(
                  markers: [
                    for (final r in restaurants.reversed)
                      Marker(
                        point: LatLng(r.breite, r.laenge),
                        width: 44,
                        height: 44,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => beimTippen(r),
                          child: Center(child: _Nadel(voll: gelesen(r))),
                        ),
                      ),
                    if (eigenerOrt)
                      Marker(
                        point: LatLng(mitte.breite, mitte.laenge),
                        width: 24,
                        height: 24,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            color: Farben.eigenerOrt,
                            shape: BoxShape.circle,
                            border: Border.fromBorderSide(
                              BorderSide(color: Farben.aufAkzent, width: 4),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      const Hinweis('© OpenStreetMap-Mitwirkende, openstreetmap.org/copyright'),
    ],
  );
}

class _Nadel extends StatelessWidget {
  const _Nadel({required this.voll});

  final bool voll;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      color: voll ? Farben.akzent : Farben.aufAkzent,
      shape: BoxShape.circle,
      border: Border.all(
        color: voll ? Farben.aufAkzent : Farben.hell.text,
        width: 3,
      ),
    ),
  );
}
