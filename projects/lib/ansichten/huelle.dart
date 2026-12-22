import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_zustand.dart';
import '../design/farben.dart';
import '../design/symbole.dart';
import 'naehe.dart';
import 'profil.dart';
import 'start.dart';

/// Die drei Bereiche mit der Leiste unten.
class Huelle extends StatefulWidget {
  const Huelle({super.key});

  @override
  State<Huelle> createState() => _HuelleState();
}

class _HuelleState extends State<Huelle> {
  int _an = 0;

  /// Bereiche entstehen erst beim ersten Öffnen und behalten dann ihren Stand.
  final _offen = {0};

  void _wechsle(int i) => setState(() {
    _an = i;
    _offen.add(i);
  });

  @override
  Widget build(BuildContext context) {
    if (!context.select<AppZustand, bool>((z) => z.geladen)) {
      return const Scaffold();
    }
    final bereiche = [
      Start(zumProfil: () => _wechsle(2)),
      const Naehe(),
      const ProfilSeite(),
    ];
    return PopScope(
      canPop: _an == 0,
      onPopInvokedWithResult: (weg, _) {
        if (!weg) _wechsle(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _an,
          children: [
            for (final (i, b) in bereiche.indexed)
              if (_offen.contains(i)) b else const SizedBox(),
          ],
        ),
        bottomNavigationBar: _Leiste(an: _an, beimWechsel: _wechsle),
      ),
    );
  }
}

class _Leiste extends StatelessWidget {
  const _Leiste({required this.an, required this.beimWechsel});

  final int an;
  final ValueChanged<int> beimWechsel;

  static const _eintraege = [
    ('Prüfen', Symbol.kamera),
    ('In der Nähe', Symbol.ort),
    ('Profil', Symbol.person),
  ];

  @override
  Widget build(BuildContext context) {
    final f = context.farben;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final hell = Theme.of(context).brightness == Brightness.light;
    return Material(
      color: ios ? f.grund : f.kachel,
      shape: ios ? Border(top: BorderSide(color: f.linie)) : null,
      child: SafeArea(
        top: false,
        // Drei feste Plätze: Sehr große Schrift würde hier umbrechen.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.4,
          child: Padding(
            padding: EdgeInsets.fromLTRB(8, ios ? 8 : 12, 8, ios ? 2 : 12),
            child: Row(
              children: [
                for (final (i, (name, symbol)) in _eintraege.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == an,
                      label: name,
                      excludeSemantics: true,
                      onTap: () => beimWechsel(i),
                      child: InkResponse(
                        onTap: () => beimWechsel(i),
                        containedInkWell: true,
                        highlightShape: BoxShape.rectangle,
                        borderRadius: BorderRadius.circular(16),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 64,
                                height: ios ? 24 : 32,
                                alignment: Alignment.center,
                                decoration: ShapeDecoration(
                                  shape: const StadiumBorder(),
                                  color: i == an && !ios
                                      ? (hell
                                            ? const Color(0xFFDDE3FC)
                                            : Farben.akzent)
                                      : Colors.transparent,
                                ),
                                child: Zeichen(
                                  symbol,
                                  strich: i == an ? 2.25 : 1.75,
                                  farbe: i != an
                                      ? f.leiste
                                      : ios || hell
                                      ? f.link
                                      : Farben.aufAkzent,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                name,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 16 / 12,
                                  color: i != an
                                      ? f.leiste
                                      : ios
                                      ? f.link
                                      : f.text,
                                  fontWeight: i == an
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
