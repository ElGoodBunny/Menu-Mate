import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_zustand.dart';
import '../config.dart';
import '../design/bausteine.dart';
import '../design/farben.dart';
import '../design/symbole.dart';
import '../design/thema.dart';
import 'datenschutz.dart';

/// Holt die Zustimmung ein, falls sie noch fehlt. `false` heißt: kein Foto.
Future<bool> hatEinwilligung(BuildContext context) async {
  if (context.read<AppZustand>().einwilligung) return true;
  return await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => const Einwilligung(),
        ),
      ) ??
      false;
}

class Einwilligung extends StatelessWidget {
  const Einwilligung({super.key});

  @override
  Widget build(BuildContext context) => Seite(
    abstand: 24,
    unten: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Knopf(
          'Einverstanden',
          beimTippen: () async {
            await context.read<AppZustand>().setzeEinwilligung(true);
            if (context.mounted) Navigator.of(context).pop(true);
          },
        ),
        const SizedBox(height: 8),
        Knopf(
          'Datenschutzerklärung',
          art: KnopfArt.text,
          beimTippen: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const Datenschutz())),
        ),
        Knopf(
          'Nicht jetzt',
          art: KnopfArt.text,
          beimTippen: () => Navigator.of(context).pop(false),
        ),
      ],
    ),
    kinder: [
      const SizedBox(height: 8),
      const Titel(
        'Bevor du deine erste Karte scannst',
        unter:
            'Menu Mate liest Speisekarten mit künstlicher Intelligenz und '
            'kann sich dabei irren.',
      ),
      Kachel.liste(
        kinder: mitLinien(context, const [
          _Grund(
            Symbol.bild,
            'Foto oder eingetipptes Gericht',
            'Geht zum Lesen an ${Config.kiAnbieter}. Menu Mate speichert es '
                'nicht. Der Anbieter löscht es nach spätestens 30 Tagen, bei '
                'Verdacht auf Missbrauch später.',
          ),
          _Grund(
            Symbol.person,
            'Dein Profil',
            'Bleibt auf dem Gerät. Der Abgleich passiert hier.',
          ),
          _Grund(
            Symbol.ort,
            'Dein Standort',
            'Nur wenn du ihn unter „In der Nähe“ freigibst.',
          ),
        ]),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          'Frag bei Allergien immer im Restaurant nach.',
          style: Schrift.betont,
        ),
      ),
    ],
  );
}

class _Grund extends StatelessWidget {
  const _Grund(this.symbol, this.titel, this.text);

  final Symbol symbol;
  final String titel;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Zeichen(symbol, farbe: context.farben.link),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titel, style: Schrift.betont),
              const SizedBox(height: 2),
              Text(
                text,
                style: Schrift.klein.copyWith(color: context.farben.gedaempft),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
