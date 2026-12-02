import 'package:flutter/foundation.dart';

import '../../data/ride/ride.dart';
import 'remote_state.dart';

enum AlertKind { battery, card, heat, disconnected }

class CameraAlert {
  const CameraAlert(this.kind, this.title, this.body);
  final AlertKind kind;
  final String title, body;
}

/// What the presenter may ask of the remote screen.
abstract interface class RemoteView {
  /// True while the screen is on top and the app is in the foreground.
  bool get isActive;

  /// One-off alert (sheet + vibration).
  void showAlert(CameraAlert alert);

  /// Short note when a tapped button can't act yet, e.g. "Connect the camera first".
  void showHint(String text);

  /// A ride just ended: show its summary.
  void showRideSummary(Ride ride);
}

/// What the remote screen may ask of its presenter. State changes are published via [Listenable].
abstract interface class RemotePresenter implements Listenable {
  RemoteState get state;

  void attachView(RemoteView view);
  void detachView();

  Future<void> connect();
  Future<void> sleep();
  Future<void> toggleRecord();

  /// Steps the camera's quick-switch list until custom preset [preset] (1-based) is active.
  Future<void> selectPreset(int preset);

  /// Turns the phone's GPS (and pushing it to the camera) on or off; remembered.
  Future<void> toggleGps();

  /// Steps once through the camera's quick-switch menu to learn which custom presets exist, then restores the mode.
  Future<void> findPresets();

  /// Saves the user's own name for [preset]; empty resets it to "Custom N".
  Future<void> renamePreset(int preset, String name);
  Future<void> switchMode(int mode);

  /// Bookmarks this moment of the ride (starts a ride if none is running).
  Future<void> mark();

  /// Ends the ride, saves it and shows its summary.
  Future<void> endRide();

  /// The screen came back to the foreground: shows a summary that ended while it was away.
  void viewResumed();

  void dispose();
}
