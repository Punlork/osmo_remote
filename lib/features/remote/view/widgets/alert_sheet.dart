import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../remote_contract.dart';
import '../../../../core/utils/strings.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/dimens.dart';
import '../../../../core/theme/palette.dart';
import '../../../../core/widgets/press_scale.dart';

/// In-app alert: a bottom sheet plus a vibration, for when the phone is on the handlebar.
Future<void> showAlertSheet(BuildContext context, CameraAlert alert, {VoidCallback? onReconnect}) {
  HapticFeedback.vibrate();
  final c = Palette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: c.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet))),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.xxl, Space.xxl, Space.xxl, Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  switch (alert.kind) {
                    AlertKind.battery => Icons.battery_alert_outlined,
                    AlertKind.card => Icons.sd_card_alert_outlined,
                    AlertKind.heat => Icons.thermostat_outlined,
                    AlertKind.disconnected => Icons.bluetooth_disabled_outlined,
                  },
                  size: Sizes.icon,
                  color: alert.kind == AlertKind.disconnected ? c.secondary : c.low,
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Text(alert.title, style: AppText.sheetTitle.copyWith(color: c.primary)),
                ),
              ],
            ),
            const SizedBox(height: Space.sm),
            Padding(
              padding: const EdgeInsets.only(left: Sizes.icon + Space.md),
              child: Text(alert.body, style: AppText.body.copyWith(color: c.secondary)),
            ),
            const SizedBox(height: Space.xxl),
            if (onReconnect != null) ...[
              PressScale(
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onReconnect();
                  },
                  style: FilledButton.styleFrom(
                    overlayColor: Colors.transparent, // press feedback is PressScale only

                    minimumSize: const Size.fromHeight(Sizes.sheetButton),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.button)),
                  ),
                  child: const Text(S.reconnect),
                ),
              ),
              const SizedBox(height: Space.sm),
            ],
            PressScale(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  overlayColor: Colors.transparent, // press feedback is PressScale only

                  minimumSize: const Size.fromHeight(Sizes.sheetButton),
                  foregroundColor: c.secondary,
                ),
                child: Text(onReconnect != null ? S.notNow : S.ok),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
