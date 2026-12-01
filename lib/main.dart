import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/theme_presenter.dart';
import 'data/camera/ble_camera_repository.dart';
import 'data/location/geolocator_location_repository.dart';
import 'data/notification/android_notification_repository.dart';
import 'data/presets/prefs_preset_name_repository.dart';
import 'features/remote/remote_presenter_impl.dart';

/// Composition root: builds the models, injects them into presenters, starts the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AndroidNotificationRepository.initPort();
  final notifications = AndroidNotificationRepository();
  await notifications.init();
  runApp(
    OsmoRemoteApp(
      remote: RemotePresenterImpl(
        BleCameraRepository(),
        GeolocatorLocationRepository(),
        notifications,
        PrefsPresetNameRepository(),
      ),
      theme: ThemePresenter(),
    ),
  );
}
