/// Every user-facing string in one place. Camera mode names stay in dji_protocol.dart (they map DJI codes).
abstract final class S {
  static const appName = 'Osmo Remote';

  // Status line
  static const notConnected = 'Not connected';
  static const recording = 'Recording';
  static const asleep = 'Camera asleep';
  static const connectionLost = 'Connection lost';
  static String ready(String mode) => '$mode · Ready';
  static const camera = 'Camera';

  // Connection steps and errors
  static const searching = 'Searching for camera';
  static const connecting = 'Connecting';
  static const pairing = 'Pairing, confirm on the camera if asked';
  static const waking = 'Waking camera';
  static const noCamera = 'No camera found. Is it on, with Bluetooth enabled?';
  static const nothingToWake = 'No camera to wake. Connect first';
  static const wakeFailed = 'Camera did not wake. Press its power button, then connect';
  static const rejected = 'Camera rejected the connection';
  static String connectFailed(Object e) => 'Connection failed: $e';

  // Gauges
  static const battery = 'Battery';
  static const cardLeft = 'Card left';
  static const format = 'Format';
  static const empty = '–';

  // Record key
  static const rec = 'REC';
  static const photo = 'Photo';
  static const startRecording = 'Start recording';
  static const stopRecording = 'Stop recording';

  // Buttons
  static const connectCamera = 'Connect camera';
  static const wakeCamera = 'Wake camera';
  static const quickSwitch = 'Quick switch';
  static const sleep = 'Sleep';
  static const wake = 'Wake';
  static const record = 'Record';
  static const stop = 'Stop';
  static const reconnect = 'Reconnect';
  static const notNow = 'Not now';
  static const ok = 'OK';

  // Hints when a button can't act yet
  static const connectFirst = 'Connect the camera first';
  static const wakeFirst = 'Wake the camera first';
  static const stillConnecting = 'Still connecting';
  static const stopToChangeMode = 'Stop recording to change mode';
  static const stopToSleep = 'Stop recording before sleep';

  // Header
  static const gpsOn = 'GPS on';
  static const gpsOff = 'GPS off';
  static const themeSystem = 'Theme: follow phone';
  static const themeLight = 'Theme: light';
  static const themeDark = 'Theme: dark';

  // Alerts
  static const batteryLowTitle = 'Camera battery low';
  static String batteryLowBody(int percent) => '$percent% left';
  static const cardLowTitle = 'Camera card almost full';
  static String cardLowBody(String left) => '$left of recording left';
  static const disconnectedTitle = 'Camera disconnected';
  static const disconnectedBody = 'Tap Reconnect when it is back in range';

  // Persistent notification
  static String recordingFor(String clock) => 'Recording $clock';
  static const wakeHint = 'Tap Wake within 30 min of sleeping';
  static String summary(String battery, String card, bool gps) =>
      'Battery $battery · Card $card · GPS ${gps ? 'on' : 'off'}';
  static const serviceChannel = 'Camera connection';
  static const serviceChannelInfo = 'Shows recording state and controls while the camera is connected';
  static const alertChannel = 'Camera alerts';
  static const alertChannelInfo = 'Low battery, low card space, lost connection';
}
