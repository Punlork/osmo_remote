import '../../core/utils/strings.dart';

enum Phase { idle, working, ready, asleep }

/// Immutable, display-ready state of the remote screen. The view renders it as is.
class RemoteState {
  const RemoteState({
    this.phase = Phase.idle,
    this.statusLine = S.notConnected,
    this.recording = false,
    this.photoMode = false,
    this.gpsOn = false,
    this.gpsEnabled = true,
    this.battery = S.empty,
    this.batteryLow = false,
    this.heat,
    this.cardLeft = S.empty,
    this.cardLow = false,
    this.videoFormat = S.empty,
    this.keyLabel = S.rec,
    this.currentMode,
    this.presets = const [],
    this.currentPreset,
    this.findingPresets = false,
    this.details = const [],
    this.message,
    this.rideLine,
    this.rideSince,
  });

  final Phase phase;
  final String statusLine, battery, cardLeft, videoFormat, keyLabel;
  final bool recording, photoMode, gpsOn, gpsEnabled, batteryLow, cardLow;

  /// Camera heat warning ("Warm", ...), or null at normal temperature.
  final String? heat;

  /// Selected quick mode, or null when a custom mode or nothing is active.
  final int? currentMode;

  /// Custom presets the camera has shown, as (number, display name), in order.
  final List<(int, String)> presets;

  /// True while the camera's quick-switch menu is being stepped (finding or selecting a preset).
  final bool findingPresets;

  /// Active custom preset (1-based), or null when a built-in mode is active.
  final int? currentPreset;

  /// Everything the camera reports about its current mode, as label/value rows.
  final List<(String, String)> details;

  /// Longer text below the key: connection steps and errors. Null when there is nothing to say.
  final String? message;

  /// Ride strip, e.g. "42 min · 12.4 km · 2 marks" and "Ride since 2:05 PM". Null when no ride is running.
  final String? rideLine, rideSince;

  bool get connected => phase == Phase.ready;
  bool get working => phase == Phase.working;
  bool get asleep => phase == Phase.asleep;
  bool get canSwitchMode => connected && !recording;
  bool get riding => rideLine != null;
}
