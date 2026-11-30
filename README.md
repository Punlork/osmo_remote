# osmo_remote

Flutter phone remote for the DJI Osmo Action 5 Pro over Bluetooth: connect, live status (battery, SD time left, mode), big record button.

Protocol ported from [dji-sdk/Osmo-GPS-Controller-Demo](https://github.com/dji-sdk/Osmo-GPS-Controller-Demo) (`lib/dji_protocol.dart`, tests in `test/`).

```sh
flutter test
flutter run --release
```

Licences: flutter_blue_plus is free for personal use only (paid for commercial use). DJI's protocol docs are under the DJI developer EULA.
