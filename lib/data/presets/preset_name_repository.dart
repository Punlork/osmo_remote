/// Model: what the app remembers about the camera's custom presets: the user's own names and the
/// settings seen for each. The camera doesn't send preset names over BLE.
abstract interface class PresetNameRepository {
  /// All stored values, by key (e.g. "name2", "spec2").
  Future<Map<String, String>> load();

  /// Stores [value] under [key]; an empty value removes it.
  Future<void> save(String key, String value);
}
