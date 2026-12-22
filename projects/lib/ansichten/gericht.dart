import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../abgleich/abgleich.dart';
import '../app_zustand.dart';
import '../daten/profil.dart';
import '../daten/speisekarte.dart';
import '../design/bausteine.dart';
import '../design/farben.dart';
import '../design/symbole.dart';
import '../design/thema.dart';

class GerichtSeite extends StatelessWidget {
  const GerichtSeite(this.karte, this.gericht, {super.key});

  final Speisekarte karte;
  final Gericht gericht;

  @override
  Widget build(BuildContext context) {
    final profil = context.select<AppZustand, Profil>((z) => z.profil);
    final b = Abgleich(profil, karte).bewerte(gericht);
    final f = context.farben;
    final aufKarte = [
      if (gericht.beschreibung.isNotEmpty) gericht.beschreibung,
      if (gericht.deutsch.isNotEmpty) 'Auf Deutsch: ${gericht.deutsch}',
      for (final k in gericht.kuerzel)
        '$k: ${karte.zeile(k)?.text ?? 'auf der Karte nicht erklärt'}',
    ];
    return Seite(
      titel: karte.restaurant,
      kinder: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(gericht.name, style: Schrift.h1),
              ),
              if (!profil.istLeer) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    ExcludeSemantics(
                      child: UrteilZeichen(b.urteil, groesse: 28),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(b.urteil.anzeige, style: Schrift.h3)),
                  ],
                ),
                const SizedBox(height: 12),
                Text(b.grund, style: TextStyle(color: f.gedaempft)),
              ],
            ],
          ),
        ),
        if (b.befunde.isNotEmpty)
          Kachel.liste(
            titel: 'Dein Profil',
            kinder: mitLinien(context, [
              for (final x in b.befunde) _BefundZeile(x),
            ]),
          ),
        if (b.frage case final frage?)
          Kachel(
            blau: true,
            innen: const EdgeInsets.all(24),
            kinder: [
              const Text('Frag im Restaurant', style: Schrift.text),
              const SizedBox(height: 8),
              Text(frage, style: Schrift.h2),
              const SizedBox(height: 20),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Knopf(
                  'Groß anzeigen',
                  art: KnopfArt.hell,
                  beimTippen: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      fullscreenDialog: true,
                      builder: (_) => _FrageGross(frage),
                    ),
                  ),
                ),
              ),
            ],
          ),
        if (aufKarte.isNotEmpty && !karte.getippt)
          Kachel(
            titel: 'Steht auf der Karte',
            kinder: [
              for (final zeile in aufKarte)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(zeile),
                ),
            ],
          ),
        Hinweis(
          karte.getippt
              ? 'Geschätzt nach üblichen Rezepten. Jedes Restaurant kocht '
                    'anders. Frag bei Allergien immer nach.'
              : 'Aus der Karte gelesen, nicht vom Restaurant bestätigt. '
                    'Frag bei Allergien immer nach.',
        ),
      ],
    );
  }
}

class _BefundZeile extends StatelessWidget {
  const _BefundZeile(this.befund);

  final Befund befund;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            UrteilZeichen(befund.urteil, groesse: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 16,
                children: [
                  Text(
                    befund.regel,
                    style: TextStyle(color: context.farben.gedaempft),
                  ),
                  Text(befund.kurz, style: Schrift.betont),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Zum Hinhalten: nur die Frage, so groß wie möglich.
class _FrageGross extends StatelessWidget {
  const _FrageGross(this.frage);

  final String frage;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Farben.akzent,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, platz) => FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: platz.maxWidth,
                    child: Text(
                      frage,
                      style: const TextStyle(
                        color: Farben.aufAkzent,
                        fontSize: 44,
                        height: 1.15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Knopf(
              'Schließen',
              art: KnopfArt.hell,
              beimTippen: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    ),
  );
}
