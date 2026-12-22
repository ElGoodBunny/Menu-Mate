import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'ansichten/huelle.dart';
import 'app_zustand.dart';
import 'design/thema.dart';
import 'dienste/fotos.dart';
import 'dienste/ortung.dart';
import 'dienste/server.dart';
import 'dienste/speicher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Geist'], text);
  });
  runApp(MenuMate(zustand: AppZustand(Speicher())..lade()));
}

class MenuMate extends StatelessWidget {
  const MenuMate({
    super.key,
    required this.zustand,
    this.server,
    this.fotos,
    this.ortung,
  });

  final AppZustand zustand;
  final Server? server;
  final Fotos? fotos;
  final Ortung? ortung;

  @override
  Widget build(BuildContext context) {
    final plattform = defaultTargetPlatform;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: zustand),
        Provider(create: (_) => server ?? Server()),
        Provider(create: (_) => fotos ?? Fotos()),
        Provider(create: (_) => ortung ?? Ortung()),
      ],
      child: MaterialApp(
        title: 'Menu Mate',
        debugShowCheckedModeBanner: false,
        theme: thema(Brightness.light, plattform),
        darkTheme: thema(Brightness.dark, plattform),
        home: const Huelle(),
      ),
    );
  }
}
