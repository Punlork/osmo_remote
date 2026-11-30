import 'package:flutter/foundation.dart';

import '../core/utils/strings.dart';

enum AppTheme { system, light, dark }

/// App-level presenter for the light/dark choice. Pure Dart; the app maps [AppTheme] to Flutter's ThemeMode.
class ThemePresenter extends ChangeNotifier {
  // shortcut: not saved, resets to "follow phone" on restart; add shared_preferences if that annoys.
  AppTheme theme = AppTheme.system;

  String get label => switch (theme) {
    AppTheme.system => S.themeSystem,
    AppTheme.light => S.themeLight,
    AppTheme.dark => S.themeDark,
  };

  /// Follow phone -> light -> dark -> follow phone.
  void cycle() {
    theme = AppTheme.values[(theme.index + 1) % AppTheme.values.length];
    notifyListeners();
  }
}
