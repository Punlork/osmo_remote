import 'package:flutter/material.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/dimens.dart';
import '../../../../core/theme/palette.dart';
import '../../../../core/utils/strings.dart';
import '../../remote_contract.dart';

/// Read-only list of everything the camera reports about its current mode. Follows live state.
Future<void> showDetailsSheet(BuildContext context, RemotePresenter presenter) {
  final c = Palette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet))),
    builder: (context) => SafeArea(
      child: ListenableBuilder(
        listenable: presenter,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.xxl, Space.xxl, Space.xxl, Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(S.details, style: AppText.button.copyWith(color: c.primary)),
              const SizedBox(height: Space.md),
              for (final (label, value) in presenter.state.details)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(label, style: AppText.body.copyWith(color: c.secondary)),
                      ),
                      Text(value, style: AppText.body.copyWith(color: c.primary)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
