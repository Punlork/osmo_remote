import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../core/utils/strings.dart';
import 'notification_repository.dart';

/// [NotificationRepository] using an Android foreground service (persistent notification with
/// buttons, keeps Bluetooth and GPS alive in the background) and local notifications for alerts.
class AndroidNotificationRepository implements NotificationRepository {
  final _alerts = FlutterLocalNotificationsPlugin();
  final _buttons = StreamController<String>.broadcast();
  bool _running = false;

  @override
  Stream<String> get buttonPresses => _buttons.stream;

  static void initPort() => FlutterForegroundTask.initCommunicationPort();

  Future<void> init() async {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'camera',
        channelName: S.serviceChannel,
        channelDescription: S.serviceChannelInfo,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(showNotification: false),
      foregroundTaskOptions: ForegroundTaskOptions(eventAction: ForegroundTaskEventAction.nothing()),
    );
    FlutterForegroundTask.addTaskDataCallback((data) {
      if (data is String) _buttons.add(data);
    });
    await _alerts.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
  }

  @override
  Future<void> requestPermission() async {
    if (await FlutterForegroundTask.checkNotificationPermission() != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }
    // Battery optimisation can kill the app mid-ride (aggressive on Honor/Xiaomi etc.). Ask once per launch, so a
    // "Deny" isn't nagged on every reconnect.
    if (!_askedBattery && !await FlutterForegroundTask.isIgnoringBatteryOptimizations) {
      _askedBattery = true;
      await FlutterForegroundTask.requestIgnoreBatteryOptimization();
    }
  }

  static bool _askedBattery = false;

  @override
  Future<void> show(String title, String text, Map<String, String> buttons, {required bool withLocation}) async {
    final b = [for (final e in buttons.entries) NotificationButton(id: e.key, text: e.value)];
    if (_running) {
      await FlutterForegroundTask.updateService(
        notificationTitle: title,
        notificationText: text,
        notificationButtons: b,
      );
      return;
    }
    _running = true;
    await FlutterForegroundTask.startService(
      serviceTypes: [ForegroundServiceTypes.connectedDevice, if (withLocation) ForegroundServiceTypes.location],
      notificationTitle: title,
      notificationText: text,
      notificationButtons: b,
      callback: _startCallback,
    );
  }

  @override
  Future<void> hide() async {
    if (!_running) return;
    _running = false;
    await FlutterForegroundTask.stopService();
  }

  @override
  Future<void> alert(int id, String title, String body) => _alerts.show(
    id: id,
    title: title,
    body: body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        'camera_alerts',
        S.alertChannel,
        channelDescription: S.alertChannelInfo,
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
        // Two long buzzes: easy to feel through a handlebar mount.
        vibrationPattern: Int64List.fromList([0, 500, 250, 500]),
      ),
    ),
  );
}

@pragma('vm:entry-point')
void _startCallback() => FlutterForegroundTask.setTaskHandler(_ButtonRelay());

/// Runs in the service isolate; forwards notification taps to the app, where Bluetooth lives.
class _ButtonRelay extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onNotificationButtonPressed(String id) => FlutterForegroundTask.sendDataToMain(id);

  @override
  void onNotificationPressed() => FlutterForegroundTask.launchApp();
}
