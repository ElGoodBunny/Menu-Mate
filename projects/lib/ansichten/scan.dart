import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_zustand.dart';
import '../daten/restaurant.dart';
import '../daten/speisekarte.dart';
import '../design/bausteine.dart';
import '../design/farben.dart';
import '../design/symbole.dart';
import '../design/thema.dart';
import '../dienste/fotos.dart';
import '../dienste/server.dart';
import 'einwilligung.dart';
import 'ergebnis.dart';

enum Quelle { kamera, mediathek }

/// Einwilligung, Foto, Seitenübersicht. Bricht an jeder Stelle still ab, wenn
/// jemand zurückgeht.
Future<void> starteScan(
  BuildContext context,
  Quelle quelle, {
  Restaurant? restaurant,
}) async {
  if (!await hatEinwilligung(context) || !context.mounted) return;
  final fotos = await _hole(context, quelle);
  if (fotos.isEmpty || !context.mounted) return;
  await zeigeSeiten(context, fotos, restaurant: restaurant);
}

Future<void> zeigeSeiten(
  BuildContext context,
  List<Uint8List> fotos, {
  Restaurant? restaurant,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => Seiten(fotos: fotos, restaurant: restaurant),
  ),
);

Future<List<Uint8List>> _hole(BuildContext context, Quelle quelle) async {
  final dienst = context.read<Fotos>();
  final melder = ScaffoldMessenger.of(context);
  try {
    if (quelle == Quelle.mediathek) return await dienst.mediathek();
    final foto = await dienst.kamera();
    return [?foto];
  } on PlatformException catch (e) {
    melder.showSnackBar(
      SnackBar(
        content: Text(
          e.code.contains('denied')
              ? 'Menu Mate darf nicht zugreifen. Das kannst du in den '
                    'Einstellungen des Geräts ändern.'
              : 'Das hat nicht geklappt. Versuch es noch einmal.',
        ),
      ),
    );
    return [];
  }
}

class _Foto {
  _Foto(this.roh);

  final Uint8List roh;
  GeleseneSeite? gelesen;
  String? fehler;
}

/// Alle Fotos einer Karte vor dem Lesen und währenddessen.
class Seiten extends StatefulWidget {
  const Seiten({super.key, required this.fotos, this.restaurant});

  final List<Uint8List> fotos;
  final Restaurant? restaurant;

  @override
  State<Seiten> createState() => _SeitenState();
}

class _SeitenState extends State<Seiten> {
  static const _hoechstens = 8;

  late final List<_Foto> _fotos = [
    for (final f in widget.fotos.take(_hoechstens)) _Foto(f),
  ];
  bool _liest = false;

  Future<void> _dazu(Quelle quelle) async {
    final neu = await _hole(context, quelle);
    if (!mounted) return;
    setState(
      () => _fotos.addAll(neu.take(_hoechstens - _fotos.length).map(_Foto.new)),
    );
  }

  Future<void> _lies() async {
    final zustand = context.read<AppZustand>();
    final server = context.read<Server>();
    // Nach einem Fehler oder nach „Verlorene Fotos“ kann sie noch fehlen.
    if (!await hatEinwilligung(context) || !mounted) return;
    setState(() {
      _liest = true;
      for (final f in _fotos) {
        f.fehler = null;
      }
    });
    final geraet = await zustand.geraet();
    // Schon gelesene Seiten bleiben, wenn nur eine andere scheitert.
    await Future.wait([
      for (final f in _fotos)
        if (f.gelesen == null) _liesEine(f, server, geraet),
    ]);
    if (!mounted) return;
    setState(() => _liest = false);
    if (_fotos.any((f) => f.gelesen == null)) return;

    final karte = Speisekarte.ausSeiten(
      [for (final f in _fotos) f.gelesen!],
      gelesenAm: DateTime.now(),
      restaurant: widget.restaurant?.name,
      ort: widget.restaurant?.id,
    );
    if (karte.gerichte.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hier steht noch kein Gericht. Füg eine Seite dazu.'),
        ),
      );
      return;
    }
    await zustand.merkeKarte(karte);
    if (!mounted) return;
    await Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute<void>(builder: (_) => Ergebnis(karte)));
  }

  Future<void> _liesEine(_Foto f, Server server, String geraet) async {
    try {
      final jpeg = await Fotos.vorbereiten(f.roh);
      if (jpeg == null) {
        f.fehler = 'Dieses Foto lässt sich nicht öffnen.';
      } else {
        f.gelesen = await server.leseSeite(jpeg, geraet);
      }
    } on ServerFehler catch (e) {
      f.fehler = e.text;
    } catch (e) {
      debugPrint('Seite nicht gelesen: $e');
      f.fehler = 'Diese Seite ließ sich nicht lesen.';
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final fertig = _fotos.where((f) => f.gelesen != null).length;
    final fehler = {for (final f in _fotos) ?f.fehler};
    final voll = _fotos.length >= _hoechstens;
    return Seite(
      titel: widget.restaurant?.name ?? 'Neue Karte',
      unten: _liest
          ? Semantics(
              liveRegion: true,
              child: Text(
                '$fertig von ${_fotos.length} gelesen. '
                'Das kann eine Minute dauern.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.farben.gedaempft),
              ),
            )
          : SizedBox(
              width: double.infinity,
              child: Knopf(
                fehler.isEmpty ? 'Karte lesen' : 'Noch einmal versuchen',
                beimTippen: _fotos.isEmpty ? null : _lies,
              ),
            ),
      kinder: [
        Titel(
          _liest
              ? 'Die Karte wird gelesen'
              : _fotos.length == 1
              ? '1 Seite'
              : '${_fotos.length} Seiten',
          unter: _liest
              ? null
              : 'Fotografiere alle Seiten, die dich interessieren, und die mit '
                    'der Erklärung der Allergene.',
        ),
        if (fehler.isNotEmpty)
          Semantics(
            liveRegion: true,
            child: Kachel(kinder: [for (final text in fehler) Text(text)]),
          ),
        LayoutBuilder(
          builder: (context, platz) {
            final breite = (platz.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final (i, f) in _fotos.indexed)
                  _Vorschau(
                    f,
                    nummer: i + 1,
                    breite: breite,
                    liest: _liest,
                    beimEntfernen: () => setState(() => _fotos.remove(f)),
                  ),
              ],
            );
          },
        ),
        if (!_liest && !voll)
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              Knopf(
                'Seite aufnehmen',
                symbol: Symbol.kamera,
                art: KnopfArt.text,
                beimTippen: () => _dazu(Quelle.kamera),
              ),
              Knopf(
                'Foto wählen',
                symbol: Symbol.bild,
                art: KnopfArt.text,
                beimTippen: () => _dazu(Quelle.mediathek),
              ),
            ],
          ),
        if (voll) const Hinweis('Mehr als $_hoechstens Seiten gehen nicht.'),
      ],
    );
  }
}

class _Vorschau extends StatelessWidget {
  const _Vorschau(
    this.foto, {
    required this.nummer,
    required this.breite,
    required this.liest,
    required this.beimEntfernen,
  });

  final _Foto foto;
  final int nummer;
  final double breite;
  final bool liest;
  final VoidCallback beimEntfernen;

  @override
  Widget build(BuildContext context) {
    final f = context.farben;
    final stand = foto.gelesen != null
        ? 'gelesen'
        : foto.fehler != null
        ? 'nicht gelesen'
        : liest
        ? 'wird gelesen'
        : null;
    return SizedBox(
      width: breite,
      height: breite * 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: f.kachel,
              child: Image.memory(
                foto.roh,
                fit: BoxFit.cover,
                cacheWidth: (breite * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                semanticLabel: 'Seite $nummer',
                errorBuilder: (_, _, _) =>
                    const Center(child: Text('Keine Vorschau')),
              ),
            ),
            if (stand != null)
              Positioned(
                left: 8,
                right: 8,
                bottom: 8,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: f.grund,
                    shape: const StadiumBorder(),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Text(
                      stand,
                      textAlign: TextAlign.center,
                      style: Schrift.klein.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            if (!liest)
              Positioned(
                right: 4,
                top: 4,
                child: IconButton(
                  tooltip: 'Seite $nummer entfernen',
                  onPressed: beimEntfernen,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: f.grund,
                      shape: const CircleBorder(),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Zeichen(Symbol.schliessen, groesse: 20),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
