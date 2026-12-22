import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design/bausteine.dart';
import '../design/thema.dart';

/// Zeigt `assets/datenschutz.txt`. Zeilen mit „# “ sind Überschriften.
class Datenschutz extends StatefulWidget {
  const Datenschutz({super.key});

  @override
  State<Datenschutz> createState() => _DatenschutzState();
}

class _DatenschutzState extends State<Datenschutz> {
  final _text = rootBundle.loadString('assets/datenschutz.txt');

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _text,
    builder: (context, stand) => Seite(
      titel: 'Menu Mate',
      abstand: 8,
      kinder: [
        const Titel('Datenschutz'),
        for (final zeile in (stand.data ?? '').split('\n'))
          if (zeile.startsWith('# '))
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
              child: Semantics(
                header: true,
                child: Text(zeile.substring(2), style: Schrift.h3),
              ),
            )
          else if (zeile.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(zeile),
            ),
      ],
    ),
  );
}
