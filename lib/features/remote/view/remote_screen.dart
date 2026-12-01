import 'package:flutter/material.dart';

import '../../../app/theme_presenter.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/dimens.dart';
import '../../../core/theme/palette.dart';
import '../../../core/utils/strings.dart';
import '../../../core/widgets/press_scale.dart';
import '../remote_contract.dart';
import '../remote_state.dart';
import 'widgets/alert_sheet.dart';
import 'widgets/details_sheet.dart';
import 'widgets/gauges.dart';
import 'widgets/header.dart';
import 'widgets/mode_bar.dart';
import 'widgets/preset_sheet.dart';
import 'widgets/record_key.dart';

/// Passive view: renders [RemotePresenter.state], forwards taps, and implements [RemoteView].
class RemoteScreen extends StatefulWidget {
  const RemoteScreen({super.key, required this.presenter, required this.theme});
  final RemotePresenter presenter;
  final ThemePresenter theme;

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen> implements RemoteView {
  RemotePresenter get presenter => widget.presenter;

  @override
  void initState() {
    super.initState();
    presenter.attachView(this);
  }

  @override
  void dispose() {
    presenter.detachView();
    super.dispose();
  }

  // ---- RemoteView ----
  @override
  bool get isActive => mounted && WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void showAlert(CameraAlert alert) =>
      showAlertSheet(context, alert, onReconnect: alert.kind == AlertKind.disconnected ? presenter.connect : null);

  @override
  void showHint(String text) {
    if (!mounted) return;
    final c = Palette.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text, style: AppText.body.copyWith(color: c.page)),
          backgroundColor: c.primary,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          // Sits above the bottom buttons so it never covers Connect.
          margin: const EdgeInsets.fromLTRB(Space.xxl, 0, Space.xxl, Space.xxl + Sizes.button + Space.md),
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
          return Padding(
            padding: const EdgeInsets.fromLTRB(Space.xxl, Space.lg, Space.xxl, Space.xxl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Header(state: s, theme: widget.theme, onToggleGps: presenter.toggleGps),
                const SizedBox(height: Space.xxl),
                GestureDetector(
                  onTap: s.details.isEmpty ? null : () => showDetailsSheet(context, presenter),
                  child: Gauges(state: s),
                ),
                const SizedBox(height: Space.lg),
                ModeBar(state: s, onSelect: presenter.switchMode),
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

    if (state.connected) {
      return Row(
        children: [
          Expanded(
            child: PressScale(
              child: OutlinedButton.icon(
                onPressed: () => showPresetSheet(context, presenter),
                style: secondary(available: state.canSwitchMode),
                icon: const Icon(Icons.tune_outlined, size: Sizes.icon),
                label: Text(
                  state.presets.where((p) => p.$1 == state.currentPreset).map((p) => p.$2).firstOrNull ?? S.presets,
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
      );
    }
    if (state.asleep) {
      // Nothing to tap: only the camera's power button wakes it, and the app picks up on its own.
      return SizedBox(
        height: Sizes.button,
        child: Center(
          child: Text(
            S.pressPower,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: c.secondary),
          ),
        ),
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
