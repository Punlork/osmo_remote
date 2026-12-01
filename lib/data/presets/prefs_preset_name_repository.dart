import 'package:shared_preferences/shared_preferences.dart';

import 'preset_name_repository.dart';

/// [PresetNameRepository] in SharedPreferences. Values stay on this phone.
class PrefsPresetNameRepository implements PresetNameRepository {
  static const _prefix = 'preset_';
  final _prefs = SharedPreferencesAsync();

  @override
  Future<Map<String, String>> load() async => {
    for (final e in (await _prefs.getAll()).entries)
      if (e.key.startsWith(_prefix) && e.value is String) e.key.substring(_prefix.length): e.value as String,
  };

  @override
  Future<void> save(String key, String value) =>
      value.isEmpty ? _prefs.remove('$_prefix$key') : _prefs.setString('$_prefix$key', value);
}
