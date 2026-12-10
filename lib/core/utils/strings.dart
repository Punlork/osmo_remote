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
  static const noCamera = 'No camera found. Is it on, Bluetooth on, and DJI Mimo fully closed?';
  static const reconnecting = 'Camera off or out of range. Reconnecting by itself; just turn it on';
  static const reconnectAsleep = 'Camera asleep, link lost. Press its power button; the app reconnects by itself';
  static const reconnectingTitle = 'Reconnecting to camera';
  static const pressPower = 'Press the camera\'s power button. The app picks up by itself';
  static const rejected = 'Camera rejected the connection';
  static const bluetoothOff = 'Bluetooth is off. Turn it on and try again.';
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
  static const reconnect = 'Reconnect';
  static const presets = 'Presets';
  static const findPresets = 'Find presets';
  static const findingPresets = 'Checking the camera…';
  static const noPresetsYet =
      'No custom presets found yet. Find presets steps through the camera\'s quick-switch list.';
  static String preset(int n) => 'Custom $n';
  static String presetWithSpec(int n, String spec) => 'C$n · $spec';
  static const modes = 'Modes';
  static const modesPresets = 'Modes & presets';
  static const normal = 'Normal';
  static const none = 'None';
  static const dMode = 'Mode';
  static const dPreset = 'Preset';
  static const dStabilisation = 'Stabilisation';
  static const dPhotosLeft = 'Photos left';
  static const dInterval = 'Interval';
  static const dCardFree = 'Card free';
  static const dTemperature = 'Temperature';
  static const renamePreset = 'Rename preset';
  static const presetNameHint = 'Name, or empty for the default';
  static const save = 'Save';
  static const cancel = 'Cancel';
  static const presetsNote =
      'Switching steps through the camera\'s quick-switch list. Presets name themselves from their settings once used; '
      'tap the pencil to set your own. Names stay on this phone.';
  static String presetNotReached(String name) => 'Could not reach $name. Is it in the camera\'s quick-switch list?';
  static const sleep = 'Sleep';
  static const record = 'Record';
  static const stop = 'Stop';
  static const ok = 'OK';

  // Hints when a button can't act yet
  static const connectFirst = 'Connect the camera first';
  static const wakeFirst = 'Wake the camera first';
  static const stillConnecting = 'Still connecting';
  static const stopToChangeMode = 'Stop recording to change mode';
  static const stopToSleep = 'Stop recording before sleep';

  // Header
  static const gpsOn = 'GPS on';
  static const gpsSearching = 'GPS on, waiting for a fix';
  static const gpsDisabled = 'GPS turned off. Tap to turn on';
  static const gpsOff = 'GPS off';
  static const themeSystem = 'Theme: follow phone';
  static const themeLight = 'Theme: light';
  static const themeDark = 'Theme: dark';

  // Alerts
  static String heatTitle(String heat) => 'Camera: ${heat.toLowerCase()}';
  static String heatBody(int level) => switch (level) {
    1 => 'Still recording. Give it shade or airflow, or switch to a lighter preset (e.g. 4K 30).',
    2 => 'It can\'t record until it cools. Stop, and keep it out of the sun.',
    _ => 'It will shut down to cool. Footage so far is saved.',
  };
  static const batteryLowTitle = 'Camera battery low';
  static String batteryLowBody(int percent) => '$percent% left';
  static const cardLowTitle = 'Camera card almost full';
  static String cardLowBody(String left) => 'Only $left left on the card';
  static const disconnectedTitle = 'Camera disconnected';
  static const disconnectedBody = 'Reconnecting by itself. Just turn the camera on or come back in range';

  // Persistent notification
  static String recordingFor(String clock) => 'Recording $clock';
  static const wakeHint = 'Press the camera\'s power button to wake it';
  static String summary(String battery, String card, bool gps, [String? heat]) =>
      'Battery $battery · Card $card · GPS ${gps ? 'on' : 'off'}${heat == null ? '' : ' · $heat'}';
  static const serviceChannel = 'Camera connection';
  static const serviceChannelInfo = 'Shows recording state and controls while the camera is connected';
  static const alertChannel = 'Camera alerts';
  static const alertChannelInfo = 'Low battery, low card space, lost connection';

  // Ride
  static const mark = 'Mark';
  static const markMoment = 'Mark moment';
  static const endRide = 'End ride';
  static const rides = 'Rides';
  static const rideHistory = 'Ride history';
  static String rideSince(String time) => 'Ride since $time';
  static String rideLine(String duration, String km, int marks) =>
      '$duration · $km km · $marks ${marks == 1 ? 'mark' : 'marks'}';
  static String markSaved(int n, String time) => 'Mark $n saved · $time';
  static const rideComplete = 'Ride complete';
  static const ride = 'Ride';
  static const km = 'km';
  static const rideTime = 'Ride time';
  static const topKmh = 'Top km/h';
  static String videosRecorded(int videos, String recorded) =>
      '$videos ${videos == 1 ? 'video' : 'videos'} · $recorded recorded';
  static String batteryUsed(int from, int to) => 'Battery $from% → $to%';
  static const marks = 'Marks';
  static const noMarks = 'No marks on this ride. Tap Mark while riding to bookmark a moment.';
  static const tagHint = 'Optional: tap a tag to label one.';
  static const tags = ['Near miss', 'View', 'Funny', 'Crash'];
  static String inVideo(String from, String at) => 'In the video from $from, at $at';
  static const notRecording = 'Not recording at the time';
  static const openInGoogleMaps = 'Open in Google Maps';
  static const googleMaps = 'Google Maps';
  static const shareGpx = 'Share GPX';
  static const gpxHint = 'Share GPX: open in Strava, Organic Maps or OsmAnd';
  static const done = 'Done';
  static const replay = 'Replay animation';
  static const fullMap = 'Open full-screen map';
  static const fitRoute = 'Fit route';
  static const back = 'Back';
  static const speed = 'Speed';
  static String topSpeed(int kmh) => 'Top $kmh km/h';
  static String openVideoAt(String from, String at) => 'Open the video from $from and jump to $at';
  static const noTrack = 'No GPS track for this ride';
  static const noRides = 'No rides yet. A ride starts when you record or tap Mark.';
  static const ridesNote = 'Saved on this phone. Tap a ride to see its summary.';
  static String rideStats(String km, String duration, int topKmh) => '$km km · $duration · top $topKmh km/h';
  static String rideCounts(int videos, int marks) =>
      '$videos ${videos == 1 ? 'video' : 'videos'} · ${marks == 0 ? 'no marks' : '$marks ${marks == 1 ? 'mark' : 'marks'}'}';
  static const today = 'Today';
  static const rideEndedTitle = 'Ride ended – see summary';
  static String rideEndedBody(String km, int marks) =>
      'No movement or recording for 30 min · $km km · $marks ${marks == 1 ? 'mark' : 'marks'}';
  static const mapAttribution = '© OpenStreetMap contributors';
  static const couldNotOpen = 'Could not open that';
  static const rideNotSaved = 'Could not save the ride on this phone. Trying again';
}
