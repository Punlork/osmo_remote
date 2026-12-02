import 'dart:math';

import 'package:flutter/material.dart';

import '../../../app/theme_presenter.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/dimens.dart';
import '../../../core/theme/palette.dart';
import '../../../core/utils/strings.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../data/ride/ride.dart';
import '../../ride/rides_presenter.dart';
import '../../ride/view/history_page.dart';
import '../../ride/view/ride_summary.dart';
import '../remote_contract.dart';
import '../remote_state.dart';
import 'widgets/alert_sheet.dart';
import 'widgets/details_panel.dart';
import 'widgets/gauges.dart';
import 'widgets/header.dart';
import 'widgets/preset_sheet.dart';
import 'widgets/record_key.dart';

/// Passive view: renders [RemotePresenter.state], forwards taps, and implements [RemoteView].
class RemoteScreen extends StatefulWidget {
  const RemoteScreen({super.key, required this.presenter, required this.theme, required this.rides});
  final RemotePresenter presenter;
  final ThemePresenter theme;
  final RidesPresenter rides;

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen> with WidgetsBindingObserver implements RemoteView {
  RemotePresenter get presenter => widget.presenter;

  @override
  void initState() {
    super.initState();
    presenter.attachView(this);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) presenter.viewResumed();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    presenter.detachView();
    super.dispose();
  }

  // ---- RemoteView ----
  @override
  bool get isActive => mounted && WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void showAlert(CameraAlert alert) => showAlertSheet(context, alert);

  @override
  void showRideSummary(Ride ride) => showRideSummarySheet(context, widget.rides, ride);

  @override
  void showHint(String text) {
    if (!mounted) return;
    final c = Palette.of(context);
    final side = max(Space.xxl, (MediaQuery.sizeOf(context).width - 512) / 2); // matches the 560 content width
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text, style: AppText.body.copyWith(color: c.page)),
          backgroundColor: c.primary,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          // Sits above the bottom buttons (Mark moment, then Presets/Sleep) so it never covers them.
          margin: EdgeInsets.fromLTRB(side, 0, side, Space.xxl + 2 * (Sizes.button + Space.md)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.button)),
        ),
      );
  }

  // ---- Rendering ----
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([presenter, widget.theme]),
        builder: (context, _) {
          final s = presenter.state;
          // Tablets: keep the phone layout, centred, instead of stretching buttons across the screen.
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Space.xxl, Space.lg, Space.xxl, Space.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Header(
                      state: s,
                      theme: widget.theme,
                      onToggleGps: presenter.toggleGps,
                      onHistory: () => Navigator.of(
                        context,
                      ).push(MaterialPageRoute<void>(builder: (_) => HistoryPage(rides: widget.rides))),
                    ),
                    const SizedBox(height: Space.xxl),
                    Gauges(state: s),
                    const SizedBox(height: Space.md),
                    DetailsPanel(state: s),
                    if (s.riding) ...[const SizedBox(height: Space.md), _RideStrip(state: s, onEnd: presenter.endRide)],
                    Expanded(
                      child: Center(
                        child: RecordKey(
                          available: s.connected,
                          recording: s.recording,
                          label: s.keyLabel,
                          onPressed: presenter.toggleRecord,
                        ),
                      ),
                    ),
                    if (s.message != null) ...[
                      Text(
                        s.message!,
                        textAlign: TextAlign.center,
                        style: AppText.body.copyWith(color: Palette.of(context).secondary),
                      ),
                      const SizedBox(height: Space.md),
                    ],
                    _Actions(state: s, presenter: presenter),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _Actions extends StatelessWidget {
  const _Actions({required this.state, required this.presenter});
  final RemoteState state;
  final RemotePresenter presenter;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.button));
    // Buttons always respond; when they can't act, the presenter explains why. Muted = not available now.
    ButtonStyle primary({bool available = true}) => FilledButton.styleFrom(
      overlayColor: Colors.transparent, // press feedback is PressScale only

      minimumSize: const Size.fromHeight(Sizes.button),
      shape: shape,
      backgroundColor: available ? c.primary : c.card,
      foregroundColor: available ? c.page : c.muted,
      textStyle: AppText.button,
    ).copyWith(side: c.focusSide(Colors.transparent));
    ButtonStyle secondary({bool available = true}) => OutlinedButton.styleFrom(
      overlayColor: Colors.transparent, // press feedback is PressScale only

      minimumSize: const Size.fromHeight(Sizes.button),
      shape: shape,
      foregroundColor: available ? c.primary : c.muted,
      backgroundColor: c.card,
      textStyle: AppText.buttonSecondary,
    ).copyWith(side: c.focusSide(c.hairline));

    final mark = PressScale(
      child: FilledButton.icon(
        onPressed: presenter.mark,
        style: primary(),
        icon: const Icon(Icons.bookmark_add_outlined, size: Sizes.icon),
        label: const Text(S.markMoment),
      ),
    );
    if (state.connected) {
      return Column(
        children: [
          mark,
          const SizedBox(height: Space.md),
          Row(
            children: [
              Expanded(
                child: PressScale(
                  child: OutlinedButton.icon(
                    onPressed: () => showPresetSheet(context, presenter),
                    style: secondary(available: state.canSwitchMode),
                    icon: const Icon(Icons.tune_outlined, size: Sizes.icon),
                    label: Text(
                      state.presets.where((p) => p.$1 == state.currentPreset).map((p) => p.$2).firstOrNull ??
                          S.modesPresets,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: PressScale(
                  child: OutlinedButton.icon(
                    onPressed: presenter.sleep,
                    style: secondary(available: !state.recording),
                    icon: const Icon(Icons.bedtime_outlined, size: Sizes.icon),
                    label: const Text(S.sleep),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }
    if (state.asleep) {
      // The camera's power button wakes it and the app picks up on its own; Reconnect is the way out if it
      // doesn't (camera shut down fully, or the kept link went stale).
      return Column(
        children: [
          Text(
            S.pressPower,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: c.secondary),
          ),
          const SizedBox(height: Space.md),
          PressScale(
            child: OutlinedButton(onPressed: presenter.connect, style: secondary(), child: const Text(S.reconnect)),
          ),
        ],
      );
    }
    return PressScale(
      child: FilledButton(
        onPressed: presenter.connect,
        style: primary(available: !state.working),
        child: Text(state.working ? S.connecting : S.connectCamera),
      ),
    );
  }
}

/// While a ride is on: since when, how far, how many marks, and the way to end it.
class _RideStrip extends StatelessWidget {
  const _RideStrip({required this.state, required this.onEnd});
  final RemoteState state;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.sm, Space.sm),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: c.hairline),
      ),
      child: Row(
        children: [
          Container(
            width: Sizes.dot,
            height: Sizes.dot,
            decoration: BoxDecoration(shape: BoxShape.circle, color: c.accent),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(state.rideSince!, style: AppText.chip.copyWith(color: c.primary)),
                Text(state.rideLine!, style: AppText.label.copyWith(color: c.secondary)),
              ],
            ),
          ),
          PressScale(
            child: TextButton(
              onPressed: onEnd,
              style: TextButton.styleFrom(
                foregroundColor: c.accent,
                textStyle: AppText.chip,
                minimumSize: const Size(0, Sizes.chip),
                overlayColor: Colors.transparent,
              ),
              child: const Text(S.endRide),
            ),
          ),
        ],
      ),
    );
  }
}
