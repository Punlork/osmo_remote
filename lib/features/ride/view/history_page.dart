import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/theme/dimens.dart';
import '../../../core/theme/palette.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/strings.dart';
import '../../../data/ride/ride.dart';
import '../rides_presenter.dart';
import 'ride_summary.dart';

/// All saved rides, newest first. A row opens that ride's summary.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.rides});
  final RidesPresenter rides;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  @override
  void initState() {
    super.initState();
    widget.rides.refresh();
  }

  Future<void> _open(Ride listed) async {
    final ride = await widget.rides.load(listed.id);
    if (ride == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RideSummaryPage(rides: widget.rides, ride: ride),
      ),
    );
    widget.rides.refresh(); // tags may have changed
  }

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: c.page,
        foregroundColor: c.primary,
        surfaceTintColor: Colors.transparent,
        title: Text(S.rideHistory, style: AppText.sheetTitle.copyWith(color: c.primary)),
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: widget.rides,
          builder: (context, _) {
            final rides = widget.rides.rides;
            if (!widget.rides.loaded) return const SizedBox.shrink();
            if (rides.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(Space.xxl),
                  child: Text(
                    S.noRides,
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(color: c.secondary),
                  ),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(Space.xxl, Space.sm, Space.xxl, Space.xxl),
              children: [
                Text(S.ridesNote, style: AppText.body.copyWith(color: c.secondary)),
                const SizedBox(height: Space.sm),
                for (final r in rides) _Row(ride: r, onTap: () => _open(r)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.ride, required this.onTap});
  final Ride ride;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Space.md),
      child: Material(
        color: c.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
          side: BorderSide(color: c.hairline),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.card),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Space.md),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: c.page, borderRadius: BorderRadius.circular(Radii.button)),
                  child: CustomPaint(painter: _Thumb(ride.preview, c.accent)),
                ),
                const SizedBox(width: Space.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dayTitle(ride.start), style: AppText.chip.copyWith(color: c.primary)),
                      const SizedBox(height: 2),
                      Text(
                        S.rideStats(
                          formatKm(ride.distanceM),
                          formatDuration(ride.duration.inSeconds),
                          (ride.topSpeedMps * 3.6).round(),
                        ),
                        style: AppText.body.copyWith(color: c.secondary),
                      ),
                      Text(
                        S.rideCounts(ride.videos.length, ride.marks.length),
                        style: AppText.label.copyWith(color: c.muted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: c.muted, size: Sizes.icon),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The route's shape, fitted into the thumbnail (no map tiles: the list stays fast and works offline).
class _Thumb extends CustomPainter {
  _Thumb(this.pts, this.color);
  final List<(double, double)> pts;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    if (pts.length < 2) return;
    var (minLat, maxLat, minLon, maxLon) = (pts.first.$1, pts.first.$1, pts.first.$2, pts.first.$2);
    for (final (lat, lon) in pts) {
      minLat = min(minLat, lat);
      maxLat = max(maxLat, lat);
      minLon = min(minLon, lon);
      maxLon = max(maxLon, lon);
    }
    // Longitude degrees shrink with latitude; scale them so the shape isn't stretched.
    final k = cos(minLat * pi / 180);
    final span = max(max(maxLat - minLat, (maxLon - minLon) * k), 1e-6);
    final scale = (s.width - 16) / span;
    final ox = (s.width - (maxLon - minLon) * k * scale) / 2, oy = (s.height - (maxLat - minLat) * scale) / 2;
    final path = Path();
    for (final (i, (lat, lon)) in pts.indexed) {
      final p = Offset(ox + (lon - minLon) * k * scale, s.height - oy - (lat - minLat) * scale);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Thumb old) => old.pts != pts || old.color != color;
}
