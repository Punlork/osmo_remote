# Osmo Remote

Flutter phone remote for the DJI Osmo Action 5 Pro over Bluetooth, built for a handlebar mount.

- Connect + pair, big record key with timer
- Live gauges: battery, card time left, video format
- One-tap modes (Video, Slow-mo, Timelapse, Hyperlapse, Night, Photo), Quick switch
- Sleep / wake the camera from the phone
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


## Reference:
- https://github.com/konradit/osmosis
- retweakeverything/osmo-action-remote
- datagutt/node-osmo
- yigitkonur/lib-osmo-ble
- xaionaro-go/djictl
- sheeprine/freeclinker

Licences: flutter_blue_plus is free for personal use only (paid for commercial use). DJI's protocol docs are under the DJI developer EULA.
