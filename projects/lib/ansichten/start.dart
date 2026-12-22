import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../abgleich/abgleich.dart';
import '../app_zustand.dart';
import '../daten/beispielkarte.dart';
import '../daten/speisekarte.dart';
import '../design/bausteine.dart';
import '../design/farben.dart';
import '../design/symbole.dart';
import '../design/thema.dart';
import '../dienste/fotos.dart';
import '../dienste/server.dart';
import 'einwilligung.dart';
import 'ergebnis.dart';
import 'gericht.dart';
import 'scan.dart';

class Start extends StatefulWidget {
  const Start({super.key, required this.zumProfil});

  final VoidCallback zumProfil;

  @override
  State<Start> createState() => _StartState();
}

class _StartState extends State<Start> {
  @override
  void initState() {
    super.initState();
    _holeVerlorene();
  }

  Future<void> _holeVerlorene() async {
    final fotos = await context.read<Fotos>().verlorene();
    if (fotos.isEmpty || !mounted) return;
    await zeigeSeiten(context, fotos);
  }

  @override
  Widget build(BuildContext context) {
    final zustand = context.watch<AppZustand>();
    return Seite(
      abstand: 12,
      kinder: [
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
          child: Text(
            'Menu Mate',
            style: TextStyle(
              fontSize: 18,
              height: 24 / 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const Titel('Was kannst du hier essen?'),
        const SizedBox(height: 4),
        Kachel(
          blau: true,
          innen: const EdgeInsets.all(24),
          kinder: [
            Semantics(
              header: true,
              child: const Text('Speisekarte scannen', style: Schrift.h2),
            ),
            const SizedBox(height: 8),
            const Text(
              'Foto machen und sehen, welche Gerichte zu deinem Profil passen.',
              style: Schrift.text,
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                Knopf(
                  'Kamera öffnen',
                  symbol: Symbol.kamera,
                  art: KnopfArt.hell,
                  beimTippen: () => starteScan(context, Quelle.kamera),
                ),
                Knopf(
                  'Foto wählen',
                  art: KnopfArt.textHell,
                  beimTippen: () => starteScan(context, Quelle.mediathek),
                ),
              ],
            ),
          ],
        ),
        if (zustand.profilKaputt || zustand.profil.istLeer)
          Kachel(
            titel: zustand.profilKaputt
                ? 'Dein Profil ist nicht lesbar'
                : 'Sag, was du nicht isst',
            kinder: [
              Text(
                zustand.profilKaputt
                    ? 'Bitte füll es neu aus. Bis dahin prüft Menu Mate nichts.'
                    : 'Ohne Profil zeigt Menu Mate nur, was auf der Karte steht.',
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Knopf('Profil ausfüllen', beimTippen: widget.zumProfil),
              ),
            ],
          ),
        const _Eintippen(),
        Kachel.liste(
          titel: zustand.karten.isEmpty
              ? 'Zum Ausprobieren'
              : 'Zuletzt gelesen',
          kinder: mitLinien(context, [
            for (final k in zustand.karten) _KartenZeile(k),
            _KartenZeile(beispielkarte),
          ]),
        ),
        if (zustand.kartenKaputt)
          const Hinweis('Früher gelesene Karten ließen sich nicht laden.'),
      ],
    );
  }
}

/// Zweiter Weg ohne Karte: „Kann ich Pad Thai essen?“
class _Eintippen extends StatefulWidget {
  const _Eintippen();

  @override
  State<_Eintippen> createState() => _EintippenState();
}

class _EintippenState extends State<_Eintippen> {
  final _feld = TextEditingController();
  bool _laedt = false;
  String? _fehler;

  @override
  void dispose() {
    _feld.dispose();
    super.dispose();
  }

  Future<void> _pruefe() async {
    final name = _feld.text.trim();
    if (name.isEmpty || _laedt) return;
    final zustand = context.read<AppZustand>();
    final server = context.read<Server>();
    if (!await hatEinwilligung(context) || !mounted) return;
    setState(() {
      _laedt = true;
      _fehler = null;
    });
    try {
      final gericht = await server.beurteile(name, await zustand.geraet());
      if (!mounted) return;
      _feld.clear();
      final karte = Speisekarte(
        id: 'getippt',
        restaurant: 'Ohne Karte',
        gelesenAm: DateTime.now(),
        gerichte: [gericht],
        getippt: true,
      );
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => GerichtSeite(karte, gericht)),
      );
    } on ServerFehler catch (e) {
      _fehler = e.text;
    } catch (e) {
      debugPrint('Gericht nicht geprüft: $e');
      _fehler = 'Das hat nicht geklappt. Versuch es noch einmal.';
    } finally {
      if (mounted) setState(() => _laedt = false);
    }
  }

  @override
  Widget build(BuildContext context) => Kachel(
    titel: 'Keine Karte zur Hand?',
    kinder: [
      const SizedBox(height: 8),
      TextField(
        controller: _feld,
        maxLength: 80,
        enabled: !_laedt,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _pruefe(),
        decoration: InputDecoration(
          hintText: 'Gericht, etwa Pad Thai',
          counterText: '',
          filled: true,
          fillColor: context.farben.feld,
          suffixIcon: IconButton(
            tooltip: 'Gericht prüfen',
            onPressed: _laedt ? null : _pruefe,
            icon: const Zeichen(Symbol.suche),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      if (_laedt || _fehler != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Semantics(
            liveRegion: true,
            child: Text(_fehler ?? 'Wird geprüft …'),
          ),
        ),
    ],
  );
}

class _KartenZeile extends StatelessWidget {
  const _KartenZeile(this.karte);

  final Speisekarte karte;

  @override
  Widget build(BuildContext context) {
    final zustand = context.read<AppZustand>();
    final zeile = Zeile(
      text: karte.beispiel ? 'Beispielkarte ansehen' : karte.restaurant,
      neben: zusammenfassung(Abgleich(zustand.profil, karte)),
      rechts: karte.beispiel ? null : _datum(karte.gelesenAm),
      beimTippen: () => zeigeErgebnis(context, karte),
    );
    if (karte.beispiel) return zeile;
    return Dismissible(
      key: ValueKey(karte.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => zustand.loescheKarte(karte),
      background: const Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Text('Löschen', style: Schrift.betont),
      ),
      child: zeile,
    );
  }

  static String _datum(DateTime d) => '${d.day}.${d.month}.';
}

/// „3 von 7 Gerichten passen“, ohne Profil nur die Anzahl.
String zusammenfassung(Abgleich abgleich) {
  final anzahl = abgleich.karte.gerichte.length;
  final wort = anzahl == 1 ? 'Gericht' : 'Gerichte';
  if (abgleich.profil.istLeer || anzahl == 1) return '$anzahl $wort gelesen';
  final passend = abgleich.alle().where((b) => b.urteil == Urteil.passt).length;
  return '$passend von $anzahl Gerichten ${passend == 1 ? 'passt' : 'passen'}';
}
