/// Model: system notifications. A persistent one with buttons while the camera is connected
/// (also keeps the app alive in the background), plus one-off alerts.
abstract interface class NotificationRepository {
  /// Ids of notification buttons the user pressed.
  Stream<String> get buttonPresses;

  Future<void> requestPermission();

  /// Shows or updates the persistent notification. [buttons] maps id to label.
  Future<void> show(String title, String text, Map<String, String> buttons, {required bool withLocation});
  Future<void> hide();
  Future<void> alert(int id, String title, String body);
}
