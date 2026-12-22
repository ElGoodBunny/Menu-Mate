import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../abgleich/abgleich.dart';
import '../app_zustand.dart';
import '../daten/profil.dart';
import '../daten/speisekarte.dart';
import '../design/bausteine.dart';
import '../design/symbole.dart';
import 'gericht.dart';
import 'start.dart';

Future<void> zeigeErgebnis(BuildContext context, Speisekarte karte) =>
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => Ergebnis(karte)));

class Ergebnis extends StatefulWidget {
  const Ergebnis(this.karte, {super.key});

  final Speisekarte karte;

  @override
  State<Ergebnis> createState() => _ErgebnisState();
}

class _ErgebnisState extends State<Ergebnis> {
  /// `null` zeigt alle.
  Urteil? _filter;

  @override
  Widget build(BuildContext context) {
    final karte = widget.karte;
    final profil = context.select<AppZustand, Profil>((z) => z.profil);
    final abgleich = Abgleich(profil, karte);
    final alle = abgleich.alle();
    int anzahl(Urteil u) => alle.where((b) => b.urteil == u).length;
    final sichtbar = [
      for (final b in alle)
        if (_filter == null || b.urteil == _filter) b,
    ];
    return Seite(
      titel: karte.restaurant,
      kinder: [
        Titel(
          zusammenfassung(abgleich),
          unter: karte.beispiel ? 'Erfundene Karte zum Ausprobieren.' : null,
        ),
        if (!profil.istLeer)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Plakette(
                'Alle ${alle.length}',
                gewaehlt: _filter == null,
                beimTippen: () => setState(() => _filter = null),
              ),
              for (final (u, name) in const [
                (Urteil.passt, 'Passt'),
                (Urteil.nachfragen, 'Nachfragen'),
                (Urteil.passtNicht, 'Nicht'),
              ])
                Plakette(
                  '$name ${anzahl(u)}',
                  gewaehlt: _filter == u,
                  beimTippen: () => setState(() => _filter = u),
                ),
            ],
          ),
        if (karte.legendeFehlt && !profil.istLeer)
          const Kachel(
            titel: 'Erklärung der Kürzel fehlt',
            kinder: [
              Text(
                'Sie steht oft auf der letzten Seite oder in einem eigenen '
                'Heft. Scann die Karte noch einmal mit dieser Seite, dann wird '
                'das Ergebnis genauer.',
              ),
            ],
          ),
        if (sichtbar.isEmpty)
          const Hinweis('Hier ist kein Gericht dabei.')
        else
          Kachel.liste(
            kinder: mitLinien(context, [
              for (final b in sichtbar)
                Zeile(
                  vorn: profil.istLeer ? null : UrteilZeichen(b.urteil),
                  text: b.gericht.name,
                  neben: profil.istLeer
                      ? _untertitel(b.gericht)
                      : b.gericht.deutsch.isEmpty
                      ? b.grund
                      : '${b.grund}\n${b.gericht.deutsch}',
                  rechts: b.gericht.preis,
                  beimTippen: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GerichtSeite(karte, b.gericht),
                    ),
                  ),
                ),
            ]),
          ),
        const Hinweis(
          'Aus der Karte gelesen, nicht vom Restaurant bestätigt. '
          'Frag bei Allergien immer nach.',
        ),
      ],
    );
  }

  static String _untertitel(Gericht g) =>
      g.deutsch.isEmpty ? g.beschreibung : g.deutsch;
}
