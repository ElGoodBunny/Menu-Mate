import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_zustand.dart';
import '../config.dart';
import '../daten/profil.dart';
import '../daten/stoff.dart';
import '../design/bausteine.dart';
import '../design/farben.dart';
import '../design/symbole.dart';
import '../design/thema.dart';
import 'datenschutz.dart';

class ProfilSeite extends StatelessWidget {
  const ProfilSeite({super.key});

  @override
  Widget build(BuildContext context) {
    final zustand = context.watch<AppZustand>();
    final p = zustand.profil;
    final f = context.farben;

    Future<void> setze(Profil neu) async {
      final melder = ScaffoldMessenger.of(context);
      try {
        await zustand.setzeProfil(neu);
      } catch (e) {
        debugPrint('Profil nicht gespeichert: $e');
        melder.showSnackBar(
          const SnackBar(
            content: Text('Dein Profil ließ sich nicht speichern.'),
          ),
        );
      }
    }

    return Seite(
      abstand: 12,
      kinder: [
        const Titel('Dein Profil', unter: 'Bleibt auf diesem Gerät.'),
        const SizedBox.shrink(),
        if (zustand.profilKaputt)
          const Kachel(
            titel: 'Bitte neu ausfüllen',
            kinder: [Text('Dein gespeichertes Profil ist nicht mehr lesbar.')],
          ),
        Kachel(
          titel: 'Allergien',
          kinder: [
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in Stoff.allergene)
                  if (p.allergien.contains(s))
                    Plakette(
                      s.anzeige,
                      grund: f.feld,
                      symbolHinten: Symbol.schliessen,
                      ansage: '${s.anzeige} entfernen',
                      beimTippen: () =>
                          setze(p.mit(allergien: {...p.allergien}..remove(s))),
                    ),
                for (final e in p.eigene)
                  Plakette(
                    e,
                    grund: f.feld,
                    symbolHinten: Symbol.schliessen,
                    ansage: '$e entfernen',
                    beimTippen: () => setze(
                      p.mit(
                        eigene: [
                          for (final x in p.eigene)
                            if (x != e) x,
                        ],
                      ),
                    ),
                  ),
                Knopf(
                  'Hinzufügen',
                  symbol: Symbol.plus,
                  beimTippen: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    showDragHandle: true,
                    builder: (_) => _Auswahl(beimSetzen: setze),
                  ),
                ),
              ],
            ),
          ],
        ),
        Kachel(
          titel: 'Ernährung',
          kinder: [
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in Ernaehrung.values)
                  Plakette(
                    e.anzeige,
                    grund: f.feld,
                    gewaehlt: p.ernaehrung == e,
                    beimTippen: () => setze(p.mit(ernaehrung: e)),
                  ),
              ],
            ),
          ],
        ),
        Kachel.liste(
          titel: 'Das esse ich nicht',
          kinder: mitLinien(context, [
            for (final m in Meidung.values)
              _Schalter(
                m.anzeige,
                an: p.meidet.contains(m),
                beimWechsel: (an) => setze(
                  p.mit(
                    meidet: an ? {...p.meidet, m} : ({...p.meidet}..remove(m)),
                  ),
                ),
              ),
          ]),
        ),
        Kachel.liste(
          titel: 'Datenschutz',
          kinder: mitLinien(context, [
            _Schalter(
              'Fotos und eingetippte Gerichte an ${Config.kiAnbieter} senden',
              an: zustand.einwilligung,
              beimWechsel: zustand.setzeEinwilligung,
            ),
            Zeile(
              text: 'Datenschutzerklärung',
              beimTippen: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const Datenschutz()),
              ),
            ),
            Zeile(
              text: 'Lizenzen',
              beimTippen: () => showLicensePage(
                context: context,
                applicationName: 'Menu Mate',
              ),
            ),
          ]),
        ),
        const Hinweis(
          'Menu Mate ist eine Hilfe beim Lesen der Karte und kein '
          'Medizinprodukt.',
        ),
      ],
    );
  }
}

class _Schalter extends StatelessWidget {
  const _Schalter(this.text, {required this.an, required this.beimWechsel});

  final String text;
  final bool an;
  final ValueChanged<bool> beimWechsel;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      onTap: () => beimWechsel(!an),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(text),
              ),
            ),
            const SizedBox(width: 16),
            Switch.adaptive(
              value: an,
              onChanged: beimWechsel,
              activeThumbColor: Farben.aufAkzent,
              activeTrackColor: Farben.akzent,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Alle 14 Allergene und ein Feld für alles andere.
class _Auswahl extends StatefulWidget {
  const _Auswahl({required this.beimSetzen});

  final ValueChanged<Profil> beimSetzen;

  @override
  State<_Auswahl> createState() => _AuswahlState();
}

class _AuswahlState extends State<_Auswahl> {
  final _feld = TextEditingController();

  @override
  void dispose() {
    _feld.dispose();
    super.dispose();
  }

  /// „Milch“ als freier Text soll dieselbe strenge Regel bekommen wie die
  /// Plakette Milch.
  void _eigene(Profil p) {
    final text = _feld.text.trim();
    if (text.isEmpty) return;
    final klein = text.toLowerCase();
    _feld.clear();
    for (final s in Stoff.allergene) {
      if (s.anzeige.toLowerCase() == klein) {
        widget.beimSetzen(p.mit(allergien: {...p.allergien, s}));
        return;
      }
    }
    if (p.eigene.any((e) => e.toLowerCase() == klein)) return;
    widget.beimSetzen(p.mit(eigene: [...p.eigene, text]));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.select<AppZustand, Profil>((z) => z.profil);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: const Text('Allergien', style: Schrift.h2),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in Stoff.allergene)
                Plakette(
                  s.anzeige,
                  gewaehlt: p.allergien.contains(s),
                  beimTippen: () => widget.beimSetzen(
                    p.mit(
                      allergien: p.allergien.contains(s)
                          ? ({...p.allergien}..remove(s))
                          : {...p.allergien, s},
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _feld,
            maxLength: 30,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _eigene(p),
            decoration: InputDecoration(
              labelText: 'Etwas anderes, zum Beispiel Kiwi',
              counterText: '',
              suffixIcon: IconButton(
                tooltip: 'Hinzufügen',
                onPressed: () => _eigene(p),
                icon: const Zeichen(Symbol.plus),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final e in p.eigene) Text(e),
          const Hinweis(
            'Dafür gibt es auf Karten kein Kürzel. Menu Mate rät dann immer '
            'zum Nachfragen.',
          ),
          const SizedBox(height: 16),
          Knopf('Fertig', beimTippen: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }
}
