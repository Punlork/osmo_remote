import 'package:flutter/material.dart';

import '../core/theme/palette.dart';
import '../core/utils/strings.dart';
import '../features/remote/remote_contract.dart';
import '../features/remote/view/remote_screen.dart';
import '../features/ride/rides_presenter.dart';
import 'theme_presenter.dart';

class OsmoRemoteApp extends StatelessWidget {
  const OsmoRemoteApp({super.key, required this.remote, required this.theme, required this.rides});
  final RemotePresenter remote;
  final ThemePresenter theme;
  final RidesPresenter rides;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: theme,
    builder: (context, home) => MaterialApp(
      title: S.appName,
      theme: Palette.light.theme,
      darkTheme: Palette.dark.theme,
      themeMode: switch (theme.theme) {
        AppTheme.system => ThemeMode.system,
        AppTheme.light => ThemeMode.light,
        AppTheme.dark => ThemeMode.dark,
      },
      home: home,
    ),
    child: RemoteScreen(presenter: remote, theme: theme, rides: rides),
  );
}
