import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osmo_remote/app/app.dart';
import 'package:osmo_remote/app/theme_presenter.dart';
import 'package:osmo_remote/core/theme/palette.dart';
import 'package:osmo_remote/features/remote/remote_presenter_impl.dart';
import 'package:osmo_remote/features/ride/rides_presenter.dart';

import 'fakes/fakes.dart';

void main() {
  test('theme cycles phone -> light -> dark -> phone', () {
    final t = ThemePresenter();
    expect(t.theme, AppTheme.system);
    t.cycle();
    expect(t.theme, AppTheme.light);
    t.cycle();
    expect(t.theme, AppTheme.dark);
    t.cycle();
    expect(t.theme, AppTheme.system);
  });

  // Regression: palette colours snapped at the midpoint of MaterialApp's theme fade while the
  // page background was still fading, so cards and text flashed against the page.
  testWidgets('palette and page background agree on every frame of a theme switch', (tester) async {
    final theme = ThemePresenter();
    final remote = RemotePresenterImpl(FakeCamera(), FakeLocation(), FakeNotifications(), FakeSettings(), FakeRides());
    await tester.pumpWidget(
      OsmoRemoteApp(remote: remote, theme: theme, rides: RidesPresenter(FakeRides(), FakePlaces())),
    );
    final ctx = tester.element(find.text('Osmo Remote'));

    theme.cycle(); // system (light in tests) -> light: no change
    theme.cycle(); // light -> dark
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(Palette.of(ctx).page, Theme.of(ctx).scaffoldBackgroundColor, reason: 'frame $i');
    }
  });
}
