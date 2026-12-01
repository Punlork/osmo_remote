import 'package:flutter/material.dart';

import '../../remote_state.dart';
import '../../../../core/utils/strings.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/dimens.dart';
import '../../../../core/theme/palette.dart';

class Gauges extends StatelessWidget {
  const Gauges({super.key, required this.state});
  final RemoteState state;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final p = state;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Space.xl),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: c.hairline),
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                _Gauge(S.battery, p.battery, low: p.batteryLow),
                VerticalDivider(width: 1, color: c.hairline),
                _Gauge(S.cardLeft, p.cardLeft, low: p.cardLow),
                VerticalDivider(width: 1, color: c.hairline),
                _Gauge(S.format, p.videoFormat),
              ],
            ),
          ),
          // The card opens the details sheet; say so, since a card doesn't look tappable.
          if (p.details.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            Text(
              p.heat == null ? S.detailsHint : '${p.heat} · ${S.detailsHint}',
              style: AppText.label.copyWith(color: p.heat == null ? c.secondary : c.low),
            ),
          ],
        ],
      ),
    );
  }
}

class _Gauge extends StatelessWidget {
  const _Gauge(this.label, this.value, {this.low = false});
  final String label, value;
  final bool low;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(value, maxLines: 1, style: AppText.figure.copyWith(color: low ? c.low : c.primary)),
          const SizedBox(height: Space.xs),
          Text(label, style: AppText.label.copyWith(color: c.secondary)),
        ],
      ),
    );
  }
}
