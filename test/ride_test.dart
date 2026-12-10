import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osmo_remote/core/utils/format.dart';
import 'package:osmo_remote/data/location/gps_fix.dart';
import 'package:osmo_remote/data/ride/gpx.dart';
import 'package:osmo_remote/data/ride/place_repository.dart';
import 'package:osmo_remote/data/ride/ride.dart';
import 'package:osmo_remote/features/remote/remote_presenter_impl.dart';
import 'package:osmo_remote/features/ride/rides_presenter.dart';

import 'fakes/fakes.dart';

GpsFix fix(DateTime t, double lat, {double speed = 5, double accuracy = 5, double speedAccuracy = 1}) => GpsFix(
  time: t,
  lat: lat,
  lon: 104.9,
  altitudeM: 0,
  speedMps: speed,
  headingDeg: 0,
  hAccuracyM: accuracy,
  vAccuracyM: 1,
  speedAccuracyMps: speedAccuracy,
  satellites: 9,
);

void main() {
  // Every ride test runs on fake time from 2:00 PM, so idle timeouts take no real time.
  void ride(
    void Function(
      FakeAsync a,
      RemotePresenterImpl p,
      FakeCamera cam,
      FakeLocation loc,
      FakeRides rides,
      FakeNotifications notes,
      FakeView view,
    )
    body,
  ) {
    fakeAsync((a) {
      final cam = FakeCamera(), loc = FakeLocation(), rides = FakeRides(), notes = FakeNotifications();
      final view = FakeView();
      final p = RemotePresenterImpl(cam, loc, notes, FakeSettings(), rides)..attachView(view);
      p.connect();
      a.flushMicrotasks();
      body(a, p, cam, loc, rides, notes, view);
      p.dispose();
      a.flushMicrotasks();
    }, initialTime: DateTime(2026, 12, 2, 14));
  }

  test('a ride starts on the first recording, not on connect, and shows in the strip and notification', () {
    ride((a, p, cam, loc, rides, notes, view) {
      cam.statusCtl.add(status());
      expect(p.state.riding, isFalse);
      cam.statusCtl.add(status(recording: true));
      expect(p.state.rideLine, '0 min · 0.0 km · 0 marks');
      expect(p.state.rideSince, 'Ride since 2:00 PM');
      expect(notes.shown, endsWith('Mark,Stop,Sleep'));
    });
  });

  test('a mark during a video stores time, place and offset; the notification Mark button works too', () {
    ride((a, p, cam, loc, rides, notes, view) {
      loc.fix = fix(clock.now(), 11.56);
      a.elapse(const Duration(minutes: 2));
      cam.statusCtl.add(status(recording: true, seconds: 120)); // started 2 min ago, at 2:00:00
      a.elapse(const Duration(seconds: 14));
      p.mark();
      expect(view.hints.last, 'Mark 1 saved · 2:02:14 PM');
      notes.buttons.add('mark');
      p.endRide();
      a.flushMicrotasks();
      final r = view.summaries.single;
      expect(r.marks.map((m) => m.n), [1, 2]);
      expect(r.marks.first.offset, const Duration(minutes: 2, seconds: 14));
      expect(r.marks.first.videoStart, DateTime(2026, 12, 2, 14));
      expect(r.marks.first.lat, 11.56);
    });
  });

  test('Mark with no ride starts one; with no camera it explains instead', () async {
    ride((a, p, cam, loc, rides, notes, view) {
      p.mark();
      expect(p.state.rideLine, contains('1 mark'));
      expect(p.state.rideLine, isNot(contains('marks')));
    });
    final q = RemotePresenterImpl(FakeCamera(), FakeLocation(), FakeNotifications(), FakeSettings(), FakeRides());
    final view = FakeView();
    q.attachView(view);
    await q.mark();
    expect(view.hints, ['Connect the camera first']);
    expect(q.state.riding, isFalse);
    await Future<void>.delayed(Duration.zero); // let stored settings load before dispose
    q.dispose();
  });

  test('videos are counted by start time: a dropout mid-video is the same video, a new start is a new one', () {
    ride((a, p, cam, loc, rides, notes, view) {
      cam.statusCtl.add(status(recording: true, seconds: 0));
      a.elapse(const Duration(seconds: 60));
      cam.statusCtl.add(status(recording: true, seconds: 60)); // same video, e.g. after a reconnect
      cam.statusCtl.add(status());
      a.elapse(const Duration(seconds: 30));
      cam.statusCtl.add(status(recording: true, seconds: 0));
      a.elapse(const Duration(seconds: 30));
      cam.statusCtl.add(status());
      a.elapse(const Duration(seconds: 30));
      cam.statusCtl.add(status(recording: true, seconds: 312)); // first push after a start: stale timer
      a.elapse(const Duration(milliseconds: 500));
      cam.statusCtl.add(status(recording: true, seconds: 0)); // corrected: still that one video
      a.elapse(const Duration(seconds: 30));
      cam.statusCtl.add(status());
      p.endRide();
      a.flushMicrotasks();
      final r = view.summaries.single;
      expect(r.videos.length, 3);
      expect(r.recorded(clock.now()), const Duration(seconds: 120));
    });
  });

  test('End ride saves the ride; ended while the screen is away it notifies and shows on return', () {
    ride((a, p, cam, loc, rides, notes, view) {
      cam.statusCtl.add(status(recording: true));
      view.isActive = false;
      cam.statusCtl.add(status());
      p.endRide();
      a.flushMicrotasks();
      expect(rides.saved.length, 1);
      expect(view.summaries, isEmpty);
      expect(notes.alerts, ['Ride ended – see summary']);
      expect(p.state.riding, isFalse);
      view.isActive = true;
      p.viewResumed();
      expect(view.summaries.single.id, rides.saved.keys.single);
    });
  });

  test('30 idle minutes end the ride at the last activity; recording keeps it going', () {
    ride((a, p, cam, loc, rides, notes, view) {
      cam.statusCtl.add(status(recording: true));
      a.elapse(const Duration(minutes: 45)); // still recording: no auto-end
      expect(p.state.riding, isTrue);
      cam.statusCtl.add(status());
      final stopped = clock.now();
      a.elapse(const Duration(minutes: 29));
      expect(p.state.riding, isTrue);
      a.elapse(const Duration(minutes: 2));
      expect(p.state.riding, isFalse);
      expect(view.summaries.single.end, stopped);
    });
  });

  test('track: GPS jitter while standing still adds no distance', () {
    ride((a, p, cam, loc, rides, notes, view) {
      cam.statusCtl.add(status(recording: true));
      for (final lat in [11.5600, 11.5601, 11.5599, 11.5601]) {
        loc.fix = fix(clock.now(), lat, speed: 0.3);
        a.elapse(const Duration(seconds: 1));
      }
      p.endRide();
      a.flushMicrotasks();
      expect(view.summaries.single.distanceM, 0);
    });
  });

  test('track: distance and top speed from good fixes; poor fixes are dropped', () {
    ride((a, p, cam, loc, rides, notes, view) {
      cam.statusCtl.add(status(recording: true));
      loc.fix = fix(clock.now(), 11.560, speed: 8);
      a.elapse(const Duration(seconds: 1));
      loc.fix = fix(clock.now(), 11.561, speed: 12);
      a.elapse(const Duration(seconds: 1));
      loc.fix = fix(clock.now(), 11.700, speed: 40, accuracy: 300); // a jump from a bad fix
      a.elapse(const Duration(seconds: 1));
      loc.fix = fix(clock.now(), 11.561, speed: 15, speedAccuracy: 9); // noise: speed within its own error
      a.elapse(const Duration(seconds: 1));
      p.endRide();
      a.flushMicrotasks();
      final r = view.summaries.single;
      expect(r.points.length, 3);
      expect(r.distanceM, closeTo(111.2, 0.5));
      expect(r.topSpeedMps, 12);
    });
  });

  test('ride file round-trip keeps marks, videos, tags and the history preview', () {
    final r = Ride(id: '1', start: DateTime(2026, 12, 2, 14), end: DateTime(2026, 12, 2, 15), distanceM: 4200)
      ..points.addAll([
        TrackPoint(DateTime(2026, 12, 2, 14), 11.5, 104.9, 3),
        TrackPoint(DateTime(2026, 12, 2, 15), 11.6, 104.95, 9),
      ])
      ..videos.add(Video(DateTime(2026, 12, 2, 14, 30), DateTime(2026, 12, 2, 14, 40)))
      ..marks.add(Mark(n: 1, time: DateTime(2026, 12, 2, 14, 32), lat: 11.55, lon: 104.92, tag: 'View'));
    final meta = Ride.fromJson(r.metaJson());
    expect(meta.points, isEmpty); // the list view never loads tracks
    expect(meta.preview, [(11.5, 104.9), (11.6, 104.95), (11.6, 104.95)]);
    expect(meta.marks.single.tag, 'View');
    expect(meta.recorded(DateTime(2027)), const Duration(minutes: 10));
    final full = Ride.fromJson(r.metaJson(), [for (final p in r.points) p.toJson()]);
    expect(full.points.last.speedMps, 9);
  });

  test('GPX: track points in order, marks as named waypoints, text escaped', () {
    final r = Ride(id: '1', start: DateTime.utc(2026, 12, 2, 7))
      ..points.addAll([
        TrackPoint(DateTime.utc(2026, 12, 2, 7), 11.5, 104.9, 3),
        TrackPoint(DateTime.utc(2026, 12, 2, 7, 1), 11.6, 104.95, 9),
      ])
      ..marks.addAll([
        Mark(n: 1, time: DateTime.utc(2026, 12, 2, 7, 0, 30), lat: 11.55, lon: 104.92, tag: 'Near miss & co'),
        Mark(n: 2, time: DateTime.utc(2026, 12, 2, 7, 0, 40)), // no position: left out
      ]);
    final gpx = rideToGpx(r);
    expect(gpx, startsWith('<?xml'));
    expect(RegExp('<trkpt').allMatches(gpx).length, 2);
    expect(gpx.indexOf('lat="11.5"'), lessThan(gpx.indexOf('lat="11.6"')));
    expect(
      gpx,
      contains(
        '<wpt lat="11.55" lon="104.92"><time>2026-12-02T07:00:30.000Z</time><name>Mark 1 · Near miss &amp; co</name></wpt>',
      ),
    );
    expect(RegExp('<wpt').allMatches(gpx).length, 1);
  });

  test('place names: road and district from the most specific parts that exist', () {
    expect(placeName({'road': 'Riverside Rd', 'suburb': 'Daun Penh', 'city': 'Phnom Penh'}), 'Riverside Rd, Daun Penh');
    expect(placeName({'neighbourhood': 'Boeng Keng Kang', 'city': 'Phnom Penh'}), 'Boeng Keng Kang, Phnom Penh');
    expect(placeName({'country': 'Cambodia'}), isNull);
  });

  test('time formats: 12-hour clock and short day', () {
    expect(formatTime(DateTime(2026, 12, 2, 14, 32, 28), seconds: true), '2:32:28 PM');
    expect(formatTime(DateTime(2026, 12, 2, 0, 5)), '12:05 AM');
    expect(formatTime(DateTime(2026, 12, 2, 12)), '12:00 PM');
    expect(formatDay(DateTime(2026, 12, 2)), 'Wed 2 Dec');
  });

  test('summary: tags toggle and save; place lookup stops at the first failure and keeps what it found', () {
    fakeAsync((a) {
      final repo = FakeRides(), places = FakePlaces(['Riverside Rd, Daun Penh', null]);
      final r = Ride(id: '1', start: DateTime(2026, 12, 2, 14))
        ..marks.addAll([
          for (var n = 1; n <= 3; n++) Mark(n: n, time: DateTime(2026, 12, 2, 14, n), lat: 11.5, lon: 104.9),
        ]);
      final p = RidesPresenter(repo, places);
      p.tag(r, r.marks.first, 'View');
      expect(r.marks.first.tag, 'View');
      p.tag(r, r.marks.first, 'View');
      expect(r.marks.first.tag, isNull);
      p.fillPlaces(r);
      a.elapse(const Duration(seconds: 5));
      expect(r.marks.map((m) => m.place), ['Riverside Rd, Daun Penh', null, null]);
      expect(places.asked, 2); // gave up after the failed lookup instead of hammering the server
      expect(repo.saved['1'], same(r));
    });
  });
}
