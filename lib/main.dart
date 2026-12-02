import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/theme_presenter.dart';
import 'data/camera/ble_camera_repository.dart';
import 'data/location/geolocator_location_repository.dart';
import 'data/notification/android_notification_repository.dart';
import 'data/ride/file_ride_repository.dart';
import 'data/ride/place_repository.dart';
import 'data/settings/prefs_settings_repository.dart';
import 'features/remote/remote_presenter_impl.dart';
import 'features/ride/rides_presenter.dart';

/// Composition root: builds the models, injects them into presenters, starts the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AndroidNotificationRepository.initPort();
  final notifications = AndroidNotificationRepository();
  final rides = FileRideRepository();
  await notifications.init();
  runApp(
    OsmoRemoteApp(
      remote: RemotePresenterImpl(
        BleCameraRepository(),
        GeolocatorLocationRepository(),
        notifications,
        PrefsSettingsRepository(),
        rides,
      ),
      theme: ThemePresenter(),
      rides: RidesPresenter(rides, NominatimPlaceRepository()),
    ),
  );
}
