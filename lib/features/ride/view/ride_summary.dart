import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/theme/dimens.dart';
import '../../../core/theme/palette.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/strings.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../data/ride/ride.dart';
import '../rides_presenter.dart';
import 'full_map_page.dart';
import 'ride_actions.dart';
import 'ride_map.dart';

/// After End ride: the summary as a tall bottom sheet.
Future<void> showRideSummarySheet(BuildContext context, RidesPresenter rides, Ride ride) {
  final c = Palette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: c.page,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet))),
    builder: (context) => FractionallySizedBox(
      heightFactor: 0.92,
      child: RideSummary(rides: rides, ride: ride, title: S.rideComplete, onDone: () => Navigator.pop(context)),
    ),
  );
}

/// From history: the same summary as a full page with a back arrow.
class RideSummaryPage extends StatelessWidget {
  const RideSummaryPage({super.key, required this.rides, required this.ride});
  final RidesPresenter rides;
  final Ride ride;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: c.page,
        foregroundColor: c.primary,
        surfaceTintColor: Colors.transparent,
        title: Text(dayTitle(ride.start), style: AppText.sheetTitle.copyWith(color: c.primary)),
      ),
      body: SafeArea(
        top: false,
        child: RideSummary(rides: rides, ride: ride),
      ),
    );
  }
}

/// "Today · 2:04 PM" or "Wed 2 Dec · 2:04 PM".
String dayTitle(DateTime t) {
  final now = clock.now();
  final today = t.year == now.year && t.month == now.month && t.day == now.day;
  return '${today ? S.today : formatDay(t)} · ${formatTime(t)}';
}

class RideSummary extends StatefulWidget {
  const RideSummary({super.key, required this.rides, required this.ride, this.title, this.onDone});
  final RidesPresenter rides;
  final Ride ride;
  final String? title;
  final VoidCallback? onDone;

  @override
  State<RideSummary> createState() => _RideSummaryState();
}

class _RideSummaryState extends State<RideSummary> {
  int _play = 0; // bump to replay the opening animation

  Ride get ride => widget.ride;

  @override
  void initState() {
    super.initState();
    widget.rides.fillPlaces(ride);
  }

  Future<void> _open(Future<bool> Function() action) async {
    var ok = false;
    try {
      ok = await action();
    } catch (_) {}
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.couldNotOpen)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final animate = !MediaQuery.of(context).disableAnimations;
    return ListenableBuilder(
      listenable: widget.rides,
      builder: (context, _) => TweenAnimationBuilder<double>(
        key: ValueKey(_play),
        tween: Tween(begin: animate ? 0 : 1, end: 1),
        duration: const Duration(milliseconds: 1600),
        curve: Motion.ease,
        builder: (context, t, _) => ListView(
          padding: const EdgeInsets.fromLTRB(Space.xxl, Space.xl, Space.xxl, Space.xxl),
          children: [
            if (widget.title != null) ...[
              Text(widget.title!, style: AppText.sheetTitle.copyWith(color: c.primary)),
              const SizedBox(height: Space.xs),
              Text(dayTitle(ride.start), style: AppText.body.copyWith(color: c.secondary)),
              const SizedBox(height: Space.lg),
            ],
            _mapCard(c, t),
            const SizedBox(height: Space.lg),
            _stats(c, t),
            const SizedBox(height: Space.md),
            Text(
              [
                S.videosRecorded(ride.videos.length, formatDuration(ride.recorded(ride.endOrLast).inSeconds)),
                if (ride.batteryStart != null && ride.batteryEnd != null)
                  S.batteryUsed(ride.batteryStart!, ride.batteryEnd!),
              ].join(' · '),
              style: AppText.body.copyWith(color: c.secondary),
            ),
            const SizedBox(height: Space.xl),
            Text(S.marks, style: AppText.button.copyWith(color: c.primary)),
            const SizedBox(height: Space.sm),
            if (ride.marks.isEmpty)
              Text(S.noMarks, style: AppText.body.copyWith(color: c.secondary))
            else ...[
              Text(S.tagHint, style: AppText.body.copyWith(color: c.secondary)),
              for (final m in ride.marks) _mark(c, m),
            ],
            const SizedBox(height: Space.xl),
            Text(S.gpxHint, style: AppText.label.copyWith(color: c.muted)),
            const SizedBox(height: Space.sm),
            Row(
              children: [
                Expanded(
                  child: PressScale(
                    child: OutlinedButton.icon(
                      onPressed: ride.points.isEmpty
                          ? null
                          : () => _open(() async {
                              await shareGpx(ride);
                              return true;
                            }),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(Sizes.button),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.button)),
                        foregroundColor: c.primary,
                        backgroundColor: c.card,
                        textStyle: AppText.buttonSecondary,
                      ).copyWith(side: c.focusSide(c.hairline)),
                      icon: const Icon(Icons.ios_share, size: Sizes.icon),
                      label: const Text(S.shareGpx),
                    ),
                  ),
                ),
                if (widget.onDone != null) ...[
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: PressScale(
                      child: FilledButton(
                        onPressed: widget.onDone,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(Sizes.button),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.button)),
                          backgroundColor: c.primary,
                          foregroundColor: c.page,
                          textStyle: AppText.button,
                        ),
                        child: const Text(S.done),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _mapCard(Palette c, double t) => ClipRRect(
    borderRadius: BorderRadius.circular(Radii.card),
    child: Container(
      height: 220,
      decoration: BoxDecoration(
        border: Border.all(color: c.hairline),
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RideMap(ride: ride, progress: t, showTopSpeed: true),
          ),
          if (ride.points.isNotEmpty)
            Positioned(
              top: Space.sm,
              right: Space.sm,
              child: Row(
                children: [
                  _MapButton(icon: Icons.replay, tooltip: S.replay, onTap: () => setState(() => _play++)),
                  const SizedBox(width: Space.sm),
                  _MapButton(
                    icon: Icons.open_in_full,
                    tooltip: S.fullMap,
                    onTap: () =>
                        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FullMapPage(ride: ride))),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  Widget _stats(Palette c, double t) {
    Widget stat(String value, String label) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppText.figure.copyWith(color: c.primary)),
          Text(label, style: AppText.label.copyWith(color: c.secondary)),
        ],
      ),
    );
    return Row(
      children: [
        stat(formatKm(ride.distanceM * t), S.km),
        stat(formatDuration((ride.duration.inSeconds * t).round()), S.rideTime),
        stat('${(ride.topSpeedMps * 3.6 * t).round()}', S.topKmh),
      ],
    );
  }

  Widget _mark(Palette c, Mark m) {
    final has = m.lat != null && m.lon != null;
    return Container(
      margin: const EdgeInsets.only(top: Space.md),
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: c.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${S.mark} ${m.n} · ${formatTime(m.time, seconds: true)}',
                  style: AppText.chip.copyWith(color: c.primary),
                ),
              ),
              if (has)
                IconButton(
                  tooltip: S.openInGoogleMaps,
                  iconSize: Sizes.icon,
                  color: c.secondary,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _open(() => openInGoogleMaps(m.lat!, m.lon!)),
                  icon: const Icon(Icons.map_outlined),
                ),
            ],
          ),
          if (m.place != null) Text(m.place!, style: AppText.body.copyWith(color: c.secondary)),
          Text(
            m.videoStart == null
                ? S.notRecording
                : S.inVideo(formatTime(m.videoStart!), formatClock(m.offset!.inSeconds)),
            style: AppText.label.copyWith(color: c.muted),
          ),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final tag in S.tags)
                _TagChip(tag: tag, on: m.tag == tag, onTap: () => widget.rides.tag(ride, m, tag)),
            ],
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.tag, required this.on, required this.onTap});
  final String tag;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return Semantics(
      button: true,
      selected: on,
      child: PressScale(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: Motion.state,
            curve: Motion.ease,
            padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
            decoration: BoxDecoration(
              color: on ? c.accent : c.page,
              borderRadius: BorderRadius.circular(Radii.control),
              border: Border.all(color: on ? c.accent : c.hairline),
            ),
            child: Text(tag, style: AppText.label.copyWith(color: on ? c.onAccent : c.secondary)),
          ),
        ),
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      iconSize: Sizes.icon,
      color: c.primary,
      style: IconButton.styleFrom(
        backgroundColor: c.card,
        side: BorderSide(color: c.hairline),
        overlayColor: Colors.transparent,
      ),
      icon: Icon(icon),
    );
  }
}
