import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../core/theme/app_text.dart';
import '../../../core/theme/palette.dart';
import '../../../core/utils/strings.dart';
import '../../../data/ride/ride.dart';

/// Index of the track point closest in time to [t] (marks sit on the track where the rider was).
int pointIndexAt(Ride ride, DateTime t) {
  var best = 0;
  for (var i = 1; i < ride.points.length; i++) {
    if (ride.points[i].time.difference(t).abs() < ride.points[best].time.difference(t).abs()) best = i;
  }
  return best;
}

/// The ride's route on an OpenStreetMap map (darkened in dark mode), with start, finish and numbered marks.
/// [progress] 0..1 draws the route partway, for the summary's opening animation.
class RideMap extends StatelessWidget {
  const RideMap({
    super.key,
    required this.ride,
    this.progress = 1,
    this.selected,
    this.onSelect,
    this.interactive = false,
    this.controller,
    this.padding = const EdgeInsets.all(32),
    this.showTopSpeed = false,
  });

  final Ride ride;
  final double progress;
  final int? selected;
  final ValueChanged<int>? onSelect;
  final bool interactive, showTopSpeed;
  final MapController? controller;
  final EdgeInsets padding;

  static CameraFit fit(Ride ride, EdgeInsets padding) => CameraFit.coordinates(
    coordinates: [for (final p in ride.points) LatLng(p.lat, p.lon)],
    padding: padding,
    maxZoom: 17,
  );

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final pts = [for (final p in ride.points) LatLng(p.lat, p.lon)];
    if (pts.isEmpty) {
      return ColoredBox(
        color: c.page,
        child: Center(
          child: Text(S.noTrack, style: AppText.body.copyWith(color: c.secondary)),
        ),
      );
    }
    final dark = c.brightness == Brightness.dark;
    final drawn = max(2, (pts.length * progress).ceil()).clamp(0, pts.length);
    final topAt = ride.points.indexWhere((p) => p.speedMps == ride.topSpeedMps);
    bool reached(int i) => i < drawn || progress >= 1;
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: pts.first,
        initialZoom: 15,
        initialCameraFit: pts.length > 1 ? fit(ride, padding) : null,
        backgroundColor: c.page,
        interactionOptions: InteractionOptions(
          flags: interactive ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(
          // CARTO basemaps now need an API key; OSM's own tiles don't. Dark mode darkens them instead of a second style.
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.chek.osmo_remote',
          tileBuilder: dark ? darkModeTileBuilder : null,
        ),
        if (pts.length > 1)
          PolylineLayer(
            polylines: [
              // Light casing keeps the orange route apart from OSM's orange main roads.
              Polyline(
                points: pts.sublist(0, drawn),
                strokeWidth: 4,
                color: c.accent,
                borderStrokeWidth: 2,
                borderColor: c.card,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            Marker(
              point: pts.first,
              width: 18,
              height: 18,
              child: _Dot(fill: c.card, ring: c.primary),
            ),
            if (progress >= 1)
              Marker(
                point: pts.last,
                width: 22,
                height: 22,
                child: _Dot(fill: c.primary, ring: c.card, icon: Icons.sports_score, iconColor: c.page),
              ),
            if (showTopSpeed && topAt >= 0 && reached(topAt))
              Marker(
                point: pts[topAt],
                width: 110,
                height: 26,
                alignment: Alignment.bottomCenter,
                child: Center(child: _Label(S.topSpeed((ride.topSpeedMps * 3.6).round()))),
              ),
            // Selected last, so it draws on top of marks at the same spot.
            for (final m in [...ride.marks.where((m) => m.n != selected), ...ride.marks.where((m) => m.n == selected)])
              if (m.lat != null && reached(pointIndexAt(ride, m.time)))
                Marker(
                  point: LatLng(m.lat!, m.lon!),
                  width: 30,
                  height: 40,
                  alignment: Alignment.topCenter,
                  child: _Pin(n: m.n, selected: m.n == selected, onTap: onSelect == null ? null : () => onSelect!(m.n)),
                ),
          ],
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 0, 8, 6),
            child: Text(S.mapAttribution, style: AppText.label.copyWith(fontSize: 10, color: c.secondary)),
          ),
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.fill, required this.ring, this.icon, this.iconColor});
  final Color fill, ring;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: fill,
      border: Border.all(color: ring, width: 3),
    ),
    child: icon == null ? null : Center(child: Icon(icon, size: 12, color: iconColor)),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.hairline),
      ),
      child: Text(text, style: AppText.label.copyWith(color: c.primary)),
    );
  }
}

/// Numbered map pin; the selected one is orange and a little larger.
class _Pin extends StatelessWidget {
  const _Pin({required this.n, required this.selected, this.onTap});
  final int n;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final fill = selected ? c.accent : c.primary;
    return Semantics(
      button: onTap != null,
      label: 'Mark $n',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: selected ? 1.2 : 1,
          alignment: Alignment.bottomCenter,
          duration: const Duration(milliseconds: 160),
          child: CustomPaint(
            painter: _PinPainter(fill, c.card),
            child: Align(
              alignment: const Alignment(0, -0.55),
              child: Text(
                '$n',
                style: AppText.label.copyWith(fontWeight: FontWeight.w500, color: selected ? c.onAccent : c.page),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinPainter extends CustomPainter {
  _PinPainter(this.fill, this.edge);
  final Color fill, edge;

  @override
  void paint(Canvas canvas, Size s) {
    final r = s.width / 2 - 1;
    final path = Path()
      ..moveTo(s.width / 2, s.height - 1)
      ..quadraticBezierTo(1, s.height * 0.55, 1, r + 1)
      ..arcToPoint(Offset(s.width - 1, r + 1), radius: Radius.circular(r))
      ..quadraticBezierTo(s.width - 1, s.height * 0.55, s.width / 2, s.height - 1)
      ..close();
    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_PinPainter old) => old.fill != fill || old.edge != edge;
}
