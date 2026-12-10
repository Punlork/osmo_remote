# Osmo Remote

Flutter phone remote for the DJI Osmo Action 5 Pro over Bluetooth, built for a handlebar mount.

**Engineering highlights**
- DJI's binary BLE protocol (framing, CRC16/CRC32) ported from their C reference demo to Dart: DJI has no app API for this camera
- Built for an unreliable link: reconnect after battery swaps and lost links, sleep/wake via the camera's power button, GPS watchdog
- Testable MVP: a pure Dart presenter with fakes, 52 tests named as behaviour; rides saved by temp file + rename so a crash loses nothing
- CI: analyze, test, and a signed arm64 APK on every version tag

- Connect + pair, big record key with timer
- Live gauges: battery, card time left, video format
- One-tap modes (Video, Slow-mo, Timelapse, Hyperlapse, Night, Photo), Quick switch
- Sleep the camera from the phone; press its power button to wake it and the app picks up by itself
- Presets: switch to a custom preset by name; presets name themselves from their settings
- Camera details on the main screen; modes and presets in one sheet; GPS on/off switch
- Reconnects by itself after a battery swap or lost link (never starts recording by itself)
- Heat warnings (warm / too hot to record) as alerts and in the notification
- Phone GPS pushed to the camera (speed/route in clips)
- Persistent notification with Record/Stop, Sleep/Wake; alerts for low battery, low card, disconnect
- Light / dark / follow-phone theme, portrait only

Protocol ported from [dji-sdk/Osmo-GPS-Controller-Demo](https://github.com/dji-sdk/Osmo-GPS-Controller-Demo).

## Structure (MVP)

```
lib/app/        MaterialApp + theme presenter
lib/core/       theme tokens (palette, text, dimens), strings, formatters
lib/data/       Model: repository interfaces + BLE / geolocator / notification implementations
lib/features/remote/
  remote_contract.dart      RemoteView + RemotePresenter interfaces
  remote_state.dart         immutable view state
  remote_presenter_impl.dart
  view/                     screen (implements RemoteView) + widgets
```

## Run

```sh
flutter test
flutter run --release
python3 tool/make_icon.py && dart run flutter_launcher_icons && dart run flutter_native_splash:create  # regenerate icon/splash
```


## Release

Push a version tag and GitHub Actions builds a signed **arm64** APK (`osmo-remote-<tag>-arm64.apk`, ~19 MB) onto the Releases page. It targets 64-bit Android only; for an old 32-bit phone build locally with `flutter build apk --split-per-abi`.

```sh
git tag v1.1.0 && git push origin v1.1.0
```

Signing key: `my_self/secrets/osmo_remote/android/` (private). CI reads it from the repo secrets
`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.

## Reference:
- https://github.com/konradit/osmosis
- retweakeverything/osmo-action-remote
- datagutt/node-osmo
- yigitkonur/lib-osmo-ble
- xaionaro-go/djictl
- sheeprine/freeclinker

Licences: flutter_blue_plus is free for personal use only (paid for commercial use). DJI's protocol docs are under the DJI developer EULA.
