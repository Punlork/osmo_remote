import 'package:flutter/material.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/dimens.dart';
import '../../../../core/theme/palette.dart';
import '../../../../core/utils/strings.dart';
import '../../remote_state.dart';

/// Always-visible camera details below the gauges, 3 per row. Temperature turns to the warning colour when hot.
class DetailsPanel extends StatelessWidget {
  const DetailsPanel({super.key, required this.state});
  final RemoteState state;

  static const _columns = 3;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final d = state.details;
    if (d.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Space.md, horizontal: Space.lg),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: c.hairline),
      ),
      child: Column(
        children: [
          for (var r = 0; r < d.length; r += _columns)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = r; i < r + _columns; i++)
                    Expanded(
                      child: i >= d.length
                          ? const SizedBox.shrink()
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d[i].$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body.copyWith(
                                    color: d[i].$1 == S.dTemperature && state.heat != null ? c.low : c.primary,
                                  ),
                                ),
                                Text(d[i].$1, style: AppText.label.copyWith(color: c.secondary)),
                              ],
                            ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
