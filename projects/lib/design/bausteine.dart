import 'package:material_ui/material_ui.dart';

import 'farben.dart';
import 'symbole.dart';
import 'thema.dart';

/// Scrollbare Seite mit den Rändern aus dem Entwurf.
class Seite extends StatelessWidget {
  const Seite({
    super.key,
    this.titel,
    required this.kinder,
    this.abstand = 16,
    this.unten,
  });

  /// Mit Titel erscheint oben eine Leiste mit Zurück.
  final String? titel;
  final List<Widget> kinder;
  final double abstand;

  /// Bleibt am unteren Rand stehen.
  final Widget? unten;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: unten != null,
      child: Column(
        children: [
          if (titel != null) Kopfleiste(titel!),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, titel == null ? 12 : 8, 16, 32),
              children: [
                for (final (i, k) in kinder.indexed) ...[
                  if (i > 0) SizedBox(height: abstand),
                  k,
                ],
              ],
            ),
          ),
          if (unten != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: unten,
            ),
        ],
      ),
    ),
  );
}

class Kopfleiste extends StatelessWidget {
  const Kopfleiste(this.titel, {super.key});

  final String titel;

  @override
  Widget build(BuildContext context) {
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: 'Zurück',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Zeichen(ios ? Symbol.zurueck : Symbol.zurueckAndroid),
          ),
          Expanded(
            child: Text(
              titel,
              textAlign: ios ? TextAlign.center : TextAlign.start,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ios
                  ? Schrift.betont
                  : Schrift.h3.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class Titel extends StatelessWidget {
  const Titel(this.text, {super.key, this.unter});

  final String text;
  final String? unter;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(text, style: Schrift.h1)),
        if (unter != null) ...[
          const SizedBox(height: 8),
          Text(
            unter!,
            style: Schrift.text.copyWith(color: context.farben.gedaempft),
          ),
        ],
      ],
    ),
  );
}

class Kachel extends StatelessWidget {
  const Kachel({
    super.key,
    this.titel,
    required this.kinder,
    this.blau = false,
    this.innen = const EdgeInsets.fromLTRB(24, 20, 24, 20),
  });

  /// Kachel mit Zeilen, die ihren Abstand selbst mitbringen.
  const Kachel.liste({super.key, this.titel, required this.kinder})
    : blau = false,
      innen = titel == null
          ? const EdgeInsets.symmetric(horizontal: 20, vertical: 6)
          : const EdgeInsets.fromLTRB(24, 20, 24, 8);

  final String? titel;
  final List<Widget> kinder;
  final bool blau;
  final EdgeInsets innen;

  @override
  Widget build(BuildContext context) {
    final farbe = blau ? Farben.aufAkzent : context.farben.text;
    return Material(
      color: blau ? Farben.akzent : context.farben.kachel,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: farbe),
        child: Padding(
          padding: innen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (titel != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Semantics(
                    header: true,
                    child: Text(titel!, style: Schrift.h3),
                  ),
                ),
              ...kinder,
            ],
          ),
        ),
      ),
    );
  }
}

/// Zeilen mit Trennlinie dazwischen, aber nicht nach der letzten.
List<Widget> mitLinien(BuildContext context, List<Widget> zeilen) => [
  for (final (i, z) in zeilen.indexed)
    if (i == zeilen.length - 1)
      z
    else
      DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.farben.linie)),
        ),
        child: z,
      ),
];

/// Tippbare Zeile mit Haupttext, Nebentext und Angabe rechts.
class Zeile extends StatelessWidget {
  const Zeile({
    super.key,
    required this.text,
    this.neben,
    this.rechts,
    this.vorn,
    this.beimTippen,
  });

  final String text;
  final String? neben;
  final String? rechts;
  final Widget? vorn;
  final VoidCallback? beimTippen;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: beimTippen != null,
      child: InkWell(
        onTap: beimTippen,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                if (vorn != null) ...[vorn!, const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(text, style: Schrift.betont),
                      if (neben != null && neben!.isNotEmpty)
                        Text(
                          neben!,
                          style: Schrift.klein.copyWith(
                            color: context.farben.gedaempft,
                          ),
                        ),
                    ],
                  ),
                ),
                if (rechts != null && rechts!.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  Text(
                    rechts!,
                    style: Schrift.text.copyWith(fontWeight: FontWeight.w500),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

enum KnopfArt { voll, hell, text, textHell }

class Knopf extends StatelessWidget {
  const Knopf(
    this.text, {
    super.key,
    required this.beimTippen,
    this.symbol,
    this.art = KnopfArt.voll,
  });

  final String text;
  final VoidCallback? beimTippen;
  final Symbol? symbol;
  final KnopfArt art;

  @override
  Widget build(BuildContext context) {
    final (grund, schrift) = switch (art) {
      KnopfArt.voll => (Farben.akzent, Farben.aufAkzent),
      KnopfArt.hell => (Farben.aufAkzent, Farben.akzent),
      KnopfArt.text => (Colors.transparent, context.farben.link),
      KnopfArt.textHell => (Colors.transparent, Farben.aufAkzent),
    };
    final aus = beimTippen == null;
    return TextButton(
      onPressed: beimTippen,
      style: TextButton.styleFrom(
        backgroundColor: grund,
        foregroundColor: schrift,
        disabledBackgroundColor: context.farben.kachel,
        disabledForegroundColor: context.farben.gedaempft,
        minimumSize: const Size(48, 48),
        padding: EdgeInsets.symmetric(
          horizontal: art.index < 2 ? 24 : 12,
          vertical: 10,
        ),
        shape: const StadiumBorder(),
        textStyle: Schrift.betont.copyWith(
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (symbol != null) ...[
            Zeichen(
              symbol!,
              groesse: 20,
              farbe: aus ? context.farben.gedaempft : schrift,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(child: Text(text, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}

/// Runder Schalter für Filter und Auswahl.
class Plakette extends StatelessWidget {
  const Plakette(
    this.text, {
    super.key,
    required this.beimTippen,
    this.gewaehlt = false,
    this.grund,
    this.symbolHinten,
    this.ansage,
  });

  final String text;
  final VoidCallback beimTippen;
  final bool gewaehlt;
  final Color? grund;
  final Symbol? symbolHinten;

  /// Ersetzt den Text für Vorlesefunktionen, etwa „Erdnuss entfernen“.
  final String? ansage;

  @override
  Widget build(BuildContext context) {
    final f = context.farben;
    final farbe = gewaehlt ? f.grund : f.text;
    return Semantics(
      button: true,
      selected: symbolHinten == null ? gewaehlt : null,
      label: ansage ?? text,
      excludeSemantics: true,
      onTap: beimTippen,
      child: Material(
        color: gewaehlt ? f.text : grund ?? f.kachel,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: beimTippen,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      style: Schrift.klein.copyWith(
                        color: farbe,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (symbolHinten != null) ...[
                    const SizedBox(width: 8),
                    Zeichen(
                      symbolHinten!,
                      groesse: 16,
                      farbe: f.gedaempft,
                      strich: 2,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Hinweis extends StatelessWidget {
  const Hinweis(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Text(
      text,
      style: Schrift.klein.copyWith(color: context.farben.gedaempft),
    ),
  );
}
