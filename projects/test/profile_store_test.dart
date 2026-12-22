import 'package:flutter_test/flutter_test.dart';
import 'package:projects/app_state.dart';
import 'package:projects/models.dart';
import 'package:projects/services/api_service.dart';
import 'package:projects/services/profile_store.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

AppState _state() => AppState(ApiService(baseUrl: ''), ProfileStore());

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('Profil übersteht einen Neustart der App', () async {
    final saved = await _state().updateProfile(const Nutzerprofil(
      allergien: ['Erdnuss', 'Sellerie'],
      praeferenzen: ['Vegetarisch'],
      ziele: ['Mehr Eiweiß'],
      religion: 'Islam',
    ));
    expect(saved, isTrue);

    final restarted = _state();
    await restarted.loadProfile();

    expect(restarted.nutzerprofil.allergien, ['Erdnuss', 'Sellerie']);
    expect(restarted.nutzerprofil.praeferenzen, ['Vegetarisch']);
    expect(restarted.nutzerprofil.ziele, ['Mehr Eiweiß']);
    expect(restarted.nutzerprofil.religion, 'Islam');
    expect(restarted.profileError, isNull);
  });

  test('Kaputtes Profil wird gemeldet und nicht als leer ausgegeben', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'nutzerprofil': '{kaputt'});

    final state = _state();
    await state.loadProfile();

    expect(state.profileError, isNotNull);
  });

  test('Ohne Server meldet der Chat das klar', () async {
    final state = _state();
    await state.sendMessage('Was kann ich essen?');

    expect(state.chatError, contains('noch nicht'));
    expect(state.isChatLoading, isFalse);
  });
}
