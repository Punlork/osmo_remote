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
    this.battery = S.empty,
    this.batteryLow = false,
    this.cardLeft = S.empty,
    this.cardLow = false,
    this.videoFormat = S.empty,
    this.keyLabel = S.rec,
    this.currentMode,
    this.message,
  });

  final Phase phase;
  final String statusLine, battery, cardLeft, videoFormat, keyLabel;
  final bool recording, photoMode, gpsOn, batteryLow, cardLow;

  /// Selected quick mode, or null when a custom mode or nothing is active.
  final int? currentMode;

  /// Longer text below the key: connection steps and errors. Null when there is nothing to say.
  final String? message;

  bool get connected => phase == Phase.ready;
  bool get working => phase == Phase.working;
  bool get asleep => phase == Phase.asleep;
  bool get canSwitchMode => connected && !recording;
}
