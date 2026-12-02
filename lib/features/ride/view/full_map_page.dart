import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../core/theme/app_text.dart';
import '../../../core/theme/dimens.dart';
import '../../../core/theme/palette.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/strings.dart';
import '../../../data/ride/ride.dart';
import 'ride_actions.dart';
import 'ride_map.dart';
import 'ride_summary.dart';

/// The route full screen: pan and zoom, tap a mark (on the map, a chip or the speed graph) to see where and when.
class FullMapPage extends StatefulWidget {
  const FullMapPage({super.key, required this.ride});
  final Ride ride;

  @override
  State<FullMapPage> createState() => _FullMapPageState();
}

class _FullMapPageState extends State<FullMapPage> {
  final _map = MapController();
  int? _selected;

  Ride get ride => widget.ride;

  void _select(int n) {
    setState(() => _selected = n);
    final m = ride.marks.firstWhere((m) => m.n == n);
    if (m.lat != null) _map.move(LatLng(m.lat!, m.lon!), _map.camera.zoom < 15 ? 15 : _map.camera.zoom);
  }

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final mark = ride.marks.where((m) => m.n == _selected).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: c.page,
        foregroundColor: c.primary,
        surfaceTintColor: Colors.transparent,
        title: Text(dayTitle(ride.start), style: AppText.sheetTitle.copyWith(color: c.primary)),
        actions: [
          IconButton(
            tooltip: S.fitRoute,
            icon: const Icon(Icons.fit_screen_outlined),
            onPressed: ride.points.length > 1
                ? () => _map.fitCamera(RideMap.fit(ride, const EdgeInsets.all(48)))
                : null,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RideMap(
              ride: ride,
              interactive: true,
              controller: _map,
              selected: _selected,
              onSelect: _select,
              padding: const EdgeInsets.all(48),
              showTopSpeed: true,
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: c.card,
                border: Border(top: BorderSide(color: c.hairline)),
              ),
              padding: const EdgeInsets.fromLTRB(Space.xxl, Space.lg, Space.xxl, Space.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    S.rideStats(
                      formatKm(ride.distanceM),
                      formatDuration(ride.duration.inSeconds),
                      (ride.topSpeedMps * 3.6).round(),
                    ),
                    style: AppText.body.copyWith(color: c.secondary),
                  ),
                  if (ride.points.length > 1) ...[
                    const SizedBox(height: Space.md),
                    Text(S.speed, style: AppText.label.copyWith(color: c.muted)),
                    const SizedBox(height: Space.xs),
                    SizedBox(
                      height: 64,
                      width: double.infinity,
                      child: LayoutBuilder(
                        builder: (context, box) => GestureDetector(
                          onTapUp: (d) => _tapGraph(d.localPosition.dx / box.maxWidth),
                          child: CustomPaint(painter: _SpeedPainter(ride, _selected, c)),
                        ),
                      ),
                    ),
                  ],
                  if (ride.marks.isNotEmpty) ...[
                    const SizedBox(height: Space.md),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final m in ride.marks)
                            Padding(
                              padding: const EdgeInsets.only(right: Space.sm),
                              child: ChoiceChip(
                                label: Text('${S.mark} ${m.n} · ${formatTime(m.time)}'),
                                selected: m.n == _selected,
                                onSelected: (_) => _select(m.n),
                                showCheckmark: false,
                                labelStyle: AppText.label.copyWith(color: m.n == _selected ? c.onAccent : c.primary),
                                selectedColor: c.accent,
                                backgroundColor: c.page,
                                side: BorderSide(color: m.n == _selected ? c.accent : c.hairline),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (mark != null) ...[
                    const SizedBox(height: Space.md),
                    Text(
                      '${S.mark} ${mark.n} · ${formatTime(mark.time, seconds: true)}${mark.tag == null ? '' : ' · ${mark.tag}'}',
                      style: AppText.chip.copyWith(color: c.primary),
                    ),
                    if (mark.place != null) Text(mark.place!, style: AppText.body.copyWith(color: c.secondary)),
                    Text(
                      mark.videoStart == null
                          ? S.notRecording
                          : S.inVideo(formatTime(mark.videoStart!), formatClock(mark.offset!.inSeconds)),
                      style: AppText.label.copyWith(color: c.muted),
                    ),
                    if (mark.lat != null)
                      TextButton.icon(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: c.primary),
                        onPressed: () async {
                          final ok = await openInGoogleMaps(mark.lat!, mark.lon!).catchError((_) => false);
                          if (!ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.couldNotOpen)));
                          }
                        },
                        icon: const Icon(Icons.map_outlined, size: Sizes.icon),
                        label: const Text(S.openInGoogleMaps),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Tapping the graph selects the nearest mark in time.
  void _tapGraph(double x) {
    if (ride.marks.isEmpty) return;
    final t = ride.start.add(ride.duration * x.clamp(0, 1));
    final m = ride.marks.reduce((a, b) => a.time.difference(t).abs() <= b.time.difference(t).abs() ? a : b);
    _select(m.n);
  }
}

/// Speed over the ride's time, with a tick per mark (orange when selected).
class _SpeedPainter extends CustomPainter {
  _SpeedPainter(this.ride, this.selected, this.c);
  final Ride ride;
  final int? selected;
  final Palette c;

  @override
  void paint(Canvas canvas, Size s) {
    final total = ride.duration.inMilliseconds.clamp(1, 1 << 62);
    final top = max(ride.topSpeedMps, 5.0); // at least an 18 km/h scale, so standstill GPS noise stays flat
    double x(DateTime t) => s.width * (t.difference(ride.start).inMilliseconds / total).clamp(0, 1);
    final line = Path();
    for (final (i, p) in ride.points.indexed) {
      final y = s.height - 4 - (s.height - 8) * min(p.speedMps / top, 1);
      i == 0 ? line.moveTo(x(p.time), y) : line.lineTo(x(p.time), y);
    }
    final fill = Path.from(line)
      ..lineTo(x(ride.points.last.time), s.height)
      ..lineTo(x(ride.points.first.time), s.height)
      ..close();
    canvas
      ..drawPath(fill, Paint()..color = c.accent.withValues(alpha: 0.12))
      ..drawPath(
        line,
        Paint()
          ..color = c.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round,
      );
    for (final m in ride.marks) {
      final on = m.n == selected;
      canvas.drawLine(
        Offset(x(m.time), 0),
        Offset(x(m.time), s.height),
        Paint()
          ..color = on ? c.accent : c.muted
          ..strokeWidth = on ? 2 : 1,
      );
    }
  }

  @override
  bool shouldRepaint(_SpeedPainter old) => old.selected != selected || old.c != c || old.ride != ride;
}
