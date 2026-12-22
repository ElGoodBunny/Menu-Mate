import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';

/// Speichert das Profil nur auf dem Gerät. Allergien und Ernährungsregeln
/// sind Gesundheitsdaten und verlassen das Handy über diese Klasse nicht.
class ProfileStore {
  static const _key = 'nutzerprofil';

  Future<Nutzerprofil> load() async {
    final raw = await SharedPreferencesAsync().getString(_key);
    if (raw == null) return const Nutzerprofil();
    return Nutzerprofil.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> save(Nutzerprofil profile) =>
      SharedPreferencesAsync().setString(_key, jsonEncode(profile.toJson()));
}
