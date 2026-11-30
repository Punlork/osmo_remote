import 'package:flutter/material.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/dimens.dart';
import '../../../../core/theme/palette.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../../../data/dji/dji_protocol.dart';
import '../../remote_state.dart';

/// One-tap camera modes as a 3 x 2 grid: all visible, glove-sized. Muted when the camera can't switch.
class ModeBar extends StatelessWidget {
  const ModeBar({super.key, required this.state, required this.onSelect});
  final RemoteState state;
  final ValueChanged<int> onSelect;

  static const _columns = 3;

  @override
  Widget build(BuildContext context) {
    final modes = quickModes.entries.toList();
    return Column(
      children: [
        for (var r = 0; r < modes.length; r += _columns) ...[
          if (r > 0) const SizedBox(height: Space.sm),
          Row(
            children: [
              for (var i = r; i < r + _columns; i++) ...[
                if (i > r) const SizedBox(width: Space.sm),
                Expanded(
                  child: i < modes.length
                      ? _Mode(
                          label: modes[i].key,
                          selected: state.currentMode == modes[i].value,
                          available: state.canSwitchMode,
                          onTap: () => onSelect(modes[i].value),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _Mode extends StatelessWidget {
  const _Mode({required this.label, required this.selected, required this.available, required this.onTap});
  final String label;
  final bool selected, available;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return Semantics(
      selected: selected,
      child: PressScale(
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            overlayColor: Colors.transparent, // press feedback is PressScale only

            minimumSize: const Size.fromHeight(Sizes.chip),
            padding: const EdgeInsets.symmetric(horizontal: Space.sm),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control)),
            backgroundColor: selected ? c.primary : (available ? c.card : Colors.transparent),
            foregroundColor: selected ? c.page : (available ? c.secondary : c.muted),
            textStyle: AppText.chip,
          ).copyWith(side: c.focusSide(selected ? c.primary : (available ? c.hairline : Colors.transparent))),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}
