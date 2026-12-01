import 'package:flutter/material.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/dimens.dart';
import '../../../../core/theme/palette.dart';
import '../../../../core/utils/strings.dart';
import '../../remote_contract.dart';
import 'mode_bar.dart';

/// Built-in modes plus the custom presets list: tap to switch the camera to one, pencil to rename it. Stays open and follows live state.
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
                Text(S.modes, style: AppText.button.copyWith(color: c.primary)),
                const SizedBox(height: Space.md),
                ModeBar(state: s, onSelect: presenter.switchMode),
                const SizedBox(height: Space.xl),
                Text(S.presets, style: AppText.button.copyWith(color: c.primary)),
                const SizedBox(height: Space.sm),
                if (s.presets.isEmpty) Text(S.noPresetsYet, style: AppText.body.copyWith(color: c.secondary)),
                for (final (n, name) in s.presets)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      s.currentPreset == n ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: s.currentPreset == n ? c.primary : c.muted,
                    ),
                    title: Text(name, style: AppText.body.copyWith(color: c.primary)),
                    onTap: () => presenter.selectPreset(n),
                    trailing: IconButton(
                      tooltip: S.renamePreset,
                      icon: Icon(Icons.edit_outlined, color: c.secondary),
                      onPressed: () => _rename(context, presenter, n, name),
                    ),
                  ),
                const SizedBox(height: Space.sm),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: s.findingPresets ? null : presenter.findPresets,
                    icon: const Icon(Icons.search, size: Sizes.icon),
                    label: Text(s.findingPresets ? S.findingPresets : S.findPresets),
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
