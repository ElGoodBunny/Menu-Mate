import 'package:flutter_test/flutter_test.dart';
import 'package:projects/main.dart';
import 'package:projects/screens/nearby_screen.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('App startet ohne Anmeldung und wechselt ins Profil', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();

    await tester.pumpWidget(const MenuMateApp());
    await tester.pumpAndSettle();
    expect(find.text('In der Nähe'), findsWidgets);
    expect(
      find.byType(NearbyScreen, skipOffstage: false),
      findsNothing,
      reason: 'Der Standort darf beim Start nicht abgefragt werden',
    );

    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    expect(find.text('Bleibt auf diesem Gerät.'), findsOneWidget);
    expect(find.text('Abmelden'), findsNothing);
  });
}
