import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../abgleich/abgleich.dart';
import 'farben.dart';

/// Strichsymbole aus dem Design-Entwurf, alle auf 24 mal 24.
enum Symbol {
  zurueck('<path d="M15 5l-7 7 7 7"/>'),
  zurueckAndroid('<path d="M20 12H5M11 5l-7 7 7 7"/>'),
  weiter('<path d="M9 5l7 7-7 7"/>'),
  kamera(
    '<path d="M4 8h3l2-3h6l2 3h3a1 1 0 0 1 1 1v9a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1z"/><circle cx="12" cy="13" r="3.5"/>',
  ),
  ort(
    '<path d="M12 21s-7-6.2-7-11.5a7 7 0 0 1 14 0C19 14.8 12 21 12 21z"/><circle cx="12" cy="9.5" r="2.5"/>',
  ),
  person(
    '<circle cx="12" cy="8" r="4"/><path d="M4 20c1.2-3.6 4.3-5.5 8-5.5s6.8 1.9 8 5.5"/>',
  ),
  plus('<path d="M12 5v14M5 12h14"/>'),
  schliessen('<path d="M6 6l12 12M18 6L6 18"/>'),
  bild(
    '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M4 17l5-5 4 4 3-3 4 4"/>',
  ),
  suche('<circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/>'),
  standort('<path d="M20 4L4 11l7 2 2 7 7-16z"/>');

  const Symbol(this.pfad);
  final String pfad;
}

class Zeichen extends StatelessWidget {
  const Zeichen(
    this.symbol, {
    super.key,
    this.groesse = 24,
    this.farbe,
    this.strich = 1.75,
  });

  final Symbol symbol;
  final double groesse;
  final Color? farbe;
  final double strich;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SvgPicture.string(
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" '
      'stroke-width="$strich" stroke-linecap="round" '
      'stroke-linejoin="round">${symbol.pfad}</svg>',
      width: groesse,
      height: groesse,
      colorFilter: ColorFilter.mode(
        farbe ?? DefaultTextStyle.of(context).style.color!,
        BlendMode.srcIn,
      ),
    ),
  );
}

/// Kreis, Raute oder Quadrat: Das Urteil ist auch ohne Farbe erkennbar.
class UrteilZeichen extends StatelessWidget {
  const UrteilZeichen(this.urteil, {super.key, this.groesse = 24});

  final Urteil urteil;
  final double groesse;

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  @override
  Widget build(BuildContext context) {
    final f = context.farben;
    final c = _hex(f.fuer(urteil));
    final k = _hex(f.aufZeichen);
    final form = switch (urteil) {
      Urteil.passt =>
        '<circle cx="12" cy="12" r="10" fill="$c"/><path d="M7.5 12.5l3 3 6-6.5" stroke="$k"/>',
      Urteil.nachfragen =>
        '<path d="M12 1.5L22.5 12 12 22.5 1.5 12z" fill="$c"/><path d="M9.7 10a2.3 2.3 0 1 1 3.3 2.1c-.7.4-1 .8-1 1.5M12 16.3v.1" stroke="$k"/>',
      Urteil.passtNicht =>
        '<rect x="2.5" y="2.5" width="19" height="19" rx="4" fill="$c"/><path d="M8.5 8.5l7 7M15.5 8.5l-7 7" stroke="$k"/>',
    };
    return SvgPicture.string(
      '<svg viewBox="0 0 24 24" fill="none" stroke-width="2" '
      'stroke-linecap="round" stroke-linejoin="round">$form</svg>',
      width: groesse,
      height: groesse,
      semanticsLabel: urteil.anzeige,
    );
  }
}
