import 'package:flutter/material.dart';

import '../../../../app/theme_presenter.dart';
import '../../remote_state.dart';
import '../../../../core/utils/strings.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/dimens.dart';
import '../../../../core/theme/palette.dart';
import '../../../../core/widgets/press_scale.dart';

class Header extends StatelessWidget {
  const Header({super.key, required this.state, required this.theme, required this.onToggleGps});
  final RemoteState state;
  final ThemePresenter theme;
  final VoidCallback onToggleGps;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final p = state;
    final color = p.recording
        ? c.tally
        : p.connected
        ? c.secondary
        : c.muted;
    return Row(
      children: [
        Text(S.appName, style: AppText.brand.copyWith(color: c.primary)),
        const SizedBox(width: Space.lg),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (p.connected) ...[
                PressScale(
                  child: IconButton(
                    onPressed: onToggleGps,
                    tooltip: !p.gpsEnabled
                        ? S.gpsDisabled
                        : p.gpsOn
                        ? S.gpsOn
                        : S.gpsSearching,
                    iconSize: Sizes.icon,
                    color: p.gpsOn ? c.secondary : c.muted,
                    style: IconButton.styleFrom(
                      overlayColor: Colors.transparent, // press feedback is PressScale only
                    ).copyWith(side: c.focusSide(Colors.transparent)),
                    icon: Icon(
                      !p.gpsEnabled
                          ? Icons.gps_off_outlined
                          : p.gpsOn
                          ? Icons.gps_fixed_outlined
                          : Icons.gps_not_fixed_outlined,
                    ),
                  ),
                ),
                const SizedBox(width: Space.xs),
                AnimatedContainer(
                  duration: Motion.state,
                  curve: Motion.ease,
                  width: Sizes.dot,
                  height: Sizes.dot,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: p.recording ? c.tally : c.muted),
                ),
                const SizedBox(width: Space.sm),
              ],
              Flexible(
                child: Text(
                  p.statusLine,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  textAlign: TextAlign.end,
                  style: AppText.body.copyWith(color: color),
                ),
              ),
              const SizedBox(width: Space.xs),
              PressScale(
                child: IconButton(
                  onPressed: theme.cycle,
                  tooltip: theme.label,
                  iconSize: Sizes.icon,
                  color: c.secondary,
                  style: IconButton.styleFrom(
                    overlayColor: Colors.transparent, // press feedback is PressScale only
                  ).copyWith(side: c.focusSide(Colors.transparent)),
                  icon: Icon(switch (theme.theme) {
                    AppTheme.system => Icons.brightness_auto_outlined,
                    AppTheme.light => Icons.light_mode_outlined,
                    AppTheme.dark => Icons.dark_mode_outlined,
                  }),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
