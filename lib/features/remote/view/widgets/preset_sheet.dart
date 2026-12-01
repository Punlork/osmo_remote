import 'package:flutter/material.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/dimens.dart';
import '../../../../core/theme/palette.dart';
import '../../../../core/utils/strings.dart';
import '../../remote_contract.dart';

/// Custom presets list: tap to switch the camera to one, pencil to rename it. Stays open and follows live state.
Future<void> showPresetSheet(BuildContext context, RemotePresenter presenter) {
  final c = Palette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet))),
    builder: (context) => SafeArea(
      child: ListenableBuilder(
        listenable: presenter,
        builder: (context, _) {
          final s = presenter.state;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Space.xxl, Space.xxl, Space.xxl, Space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(S.presets, style: AppText.button.copyWith(color: c.primary)),
                const SizedBox(height: Space.md),
                for (var i = 0; i < s.presets.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      s.currentPreset == i + 1 ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: s.currentPreset == i + 1 ? c.primary : c.muted,
                    ),
                    title: Text(s.presets[i], style: AppText.body.copyWith(color: c.primary)),
                    onTap: () => presenter.selectPreset(i + 1),
                    trailing: IconButton(
                      tooltip: S.renamePreset,
                      icon: Icon(Icons.edit_outlined, color: c.secondary),
                      onPressed: () => _rename(context, presenter, i + 1, s.presets[i]),
                    ),
                  ),
                const SizedBox(height: Space.md),
                Text(S.presetsNote, style: AppText.body.copyWith(color: c.secondary)),
              ],
            ),
          );
        },
      ),
    ),
  );
}

Future<void> _rename(BuildContext context, RemotePresenter presenter, int preset, String current) async {
  final field = TextEditingController(text: current);
  final name = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(S.renamePreset),
      content: TextField(
        controller: field,
        autofocus: true,
        maxLength: 20,
        decoration: const InputDecoration(hintText: S.presetNameHint),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text(S.cancel)),
        TextButton(onPressed: () => Navigator.pop(context, field.text), child: const Text(S.save)),
      ],
    ),
  );
  field.dispose();
  // Saving the default label unchanged would pin it as a custom name; treat it as "no name".
  if (name != null) await presenter.renamePreset(preset, name.trim() == S.preset(preset) ? '' : name);
}
