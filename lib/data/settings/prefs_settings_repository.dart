import 'package:shared_preferences/shared_preferences.dart';

import 'settings_repository.dart';

/// [SettingsRepository] in SharedPreferences. Values stay on this phone.
class PrefsSettingsRepository implements SettingsRepository {
  final _prefs = SharedPreferencesAsync();

  @override
  Future<Map<String, String>> load() async => {
    for (final e in (await _prefs.getAll()).entries)
      if (e.value is String) e.key: e.value as String,
  };

  @override
  Future<void> save(String key, String value) => value.isEmpty ? _prefs.remove(key) : _prefs.setString(key, value);
}
