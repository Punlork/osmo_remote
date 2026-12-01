/// Model: small values the app remembers on this phone (preset names and settings seen, GPS on/off).
abstract interface class SettingsRepository {
  /// All stored values, by key.
  Future<Map<String, String>> load();

  /// Stores [value] under [key]; an empty value removes it.
  Future<void> save(String key, String value);
}
