import 'package:flutter/material.dart';

import '../../../../data/dji/dji_protocol.dart';
import '../../remote_state.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/dimens.dart';
import '../../../../core/theme/palette.dart';

/// One-tap camera modes. Disabled while recording, since the camera can't switch then.
class ModeBar extends StatelessWidget {
  const ModeBar({super.key, required this.state, required this.onSelect});
  final RemoteState state;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Sizes.chip,
    child: ListView(
      scrollDirection: Axis.horizontal,
      children: [
        for (final e in quickModes.entries) ...[
          _Mode(
            label: e.key,
            selected: state.currentMode == e.value,
            onTap: state.canSwitchMode ? () => onSelect(e.value) : null,
          ),
          const SizedBox(width: Space.sm),
        ],
      ],
    ),
  );
}

class _Mode extends StatelessWidget {
  const _Mode({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: Material(
        color: selected ? c.primary : c.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          side: BorderSide(color: selected ? c.primary : c.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.md),
            child: Center(
              child: Text(
                label,
                style: AppText.chip.copyWith(
                  color: selected
                      ? c.page
                      : onTap == null
                      ? c.muted
                      : c.secondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
