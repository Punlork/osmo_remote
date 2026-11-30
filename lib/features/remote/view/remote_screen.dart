import 'package:flutter/material.dart';

import '../../../app/theme_presenter.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/dimens.dart';
import '../../../core/theme/palette.dart';
import '../../../core/utils/strings.dart';
import '../remote_contract.dart';
import '../remote_state.dart';
import 'widgets/alert_sheet.dart';
import 'widgets/gauges.dart';
import 'widgets/header.dart';
import 'widgets/mode_bar.dart';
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
                Header(state: s, theme: widget.theme),
                const SizedBox(height: Space.xxl),
                Gauges(state: s),
                const SizedBox(height: Space.lg),
                ModeBar(state: s, onSelect: presenter.switchMode),
                Expanded(
                  child: Center(
                    child: RecordKey(
                      enabled: s.connected,
                      recording: s.recording,
                      label: s.keyLabel,
                      onPressed: presenter.toggleRecord,
                    ),
                  ),
                ),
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
    final primary = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(Sizes.button),
      shape: shape,
      disabledBackgroundColor: c.card,
      disabledForegroundColor: c.muted,
      textStyle: AppText.button,
    );
    final secondary = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(Sizes.button),
      shape: shape,
      foregroundColor: c.primary,
      side: BorderSide(color: c.hairline),
      backgroundColor: c.card,
      textStyle: AppText.buttonSecondary,
    );

    if (state.connected) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: state.canSwitchMode ? presenter.quickSwitch : null,
              style: secondary,
              icon: const Icon(Icons.swap_horiz, size: Sizes.iconMd),
              label: const Text(S.quickSwitch),
            ),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: state.recording ? null : presenter.sleep,
              style: secondary,
              icon: const Icon(Icons.bedtime_outlined, size: Sizes.iconMd),
              label: const Text(S.sleep),
            ),
          ),
        ],
      );
    }
    if (state.asleep) {
      return FilledButton(onPressed: presenter.wake, style: primary, child: const Text(S.wakeCamera));
    }
    return FilledButton(
      onPressed: state.working ? null : presenter.connect,
      style: primary,
      child: Text(state.working ? S.connecting : S.connectCamera),
    );
  }
}
