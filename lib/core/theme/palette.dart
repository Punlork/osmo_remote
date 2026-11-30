import 'package:flutter/material.dart';

/// Graphite light and dark ramps. Red is reserved for "camera is recording".
/// A ThemeExtension so its colours fade together with the rest of the theme on a switch.
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.brightness,
    required this.page,
    required this.card,
    required this.well,
    required this.hairline,
    required this.primary,
    required this.secondary,
    required this.muted,
    required this.tally,
    required this.low,
    required this.ring,
    required this.ringShadow,
    required this.lensLit,
    required this.lensIdle,
    required this.lensIdleText,
    required this.lensOff,
  });

  final Brightness brightness;
  final Color page, card, well, hairline, primary, secondary, muted, tally, low, ringShadow, lensIdleText;
  final List<Color> ring, lensLit, lensIdle, lensOff;

  static const dark = Palette(
    brightness: Brightness.dark,
    page: Color(0xFF141415),
    card: Color(0xFF19191B),
    well: Color(0xFF0F0F10),
    hairline: Color(0x14EDEDED),
    primary: Color(0xFFEDEDED),
    secondary: Color(0xFFA1A1A6),
    muted: Color(0xFF85858B),
    tally: Color(0xFFE5484D),
    low: Color(0xFFE8A33D),
    ring: [Color(0xFF2C2C2F), Color(0xFF161617)],
    ringShadow: Color(0x66000000),
    lensLit: [Color(0xFFFF7A7E), Color(0xFFE5484D), Color(0xFFB8323A)],
    lensIdle: [Color(0xFF5A2226), Color(0xFF3E181B), Color(0xFF2C1214)],
    lensIdleText: Color(0xFFE9A9AC),
    lensOff: [Color(0xFF2A2022), Color(0xFF221B1C), Color(0xFF1C1718)],
  );

  static const light = Palette(
    brightness: Brightness.light,
    page: Color(0xFFFAFAFA),
    card: Color(0xFFFFFFFF),
    well: Color(0xFFE4E4E7),
    hairline: Color(0x14171717),
    primary: Color(0xFF171717),
    secondary: Color(0xFF525252),
    muted: Color(0xFF737373),
    tally: Color(0xFFDC2626),
    low: Color(0xFFB45309),
    ring: [Color(0xFFFFFFFF), Color(0xFFDCDCDF)],
    ringShadow: Color(0x1F000000),
    lensLit: [Color(0xFFF87171), Color(0xFFDC2626), Color(0xFFB91C1C)],
    lensIdle: [Color(0xFFFDE2E3), Color(0xFFF6C9CB), Color(0xFFEEB3B6)],
    lensIdleText: Color(0xFFB42318),
    lensOff: [Color(0xFFF4F4F5), Color(0xFFECECEE), Color(0xFFE4E4E7)],
  );

  /// Hairline border that becomes a visible ring on keyboard/switch focus.
  WidgetStateBorderSide focusSide(Color idle) => WidgetStateBorderSide.resolveWith(
    (states) => states.contains(WidgetState.focused) ? BorderSide(color: primary, width: 2) : BorderSide(color: idle),
  );

  static Palette of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<Palette>() ?? (theme.brightness == Brightness.dark ? dark : light);
  }

  ThemeData get theme => ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: page,
    colorScheme: (brightness == Brightness.dark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      surface: page,
      primary: primary,
      onPrimary: page,
      onSurface: primary,
    ),
    extensions: [this],
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    filledButtonTheme: const FilledButtonThemeData(style: _noOverlay),
    outlinedButtonTheme: const OutlinedButtonThemeData(style: _noOverlay),
    textButtonTheme: const TextButtonThemeData(style: _noOverlay),
    iconButtonTheme: const IconButtonThemeData(style: _noOverlay),
  );

  static const _noOverlay = ButtonStyle(
    overlayColor: WidgetStatePropertyAll(Colors.transparent),
    splashFactory: NoSplash.splashFactory,
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    List<Color> l(List<Color> a, List<Color> b) => [for (var i = 0; i < a.length; i++) c(a[i], b[i])];
    return Palette(
      brightness: t < 0.5 ? brightness : other.brightness,
      page: c(page, other.page),
      card: c(card, other.card),
      well: c(well, other.well),
      hairline: c(hairline, other.hairline),
      primary: c(primary, other.primary),
      secondary: c(secondary, other.secondary),
      muted: c(muted, other.muted),
      tally: c(tally, other.tally),
      low: c(low, other.low),
      ring: l(ring, other.ring),
      ringShadow: c(ringShadow, other.ringShadow),
      lensLit: l(lensLit, other.lensLit),
      lensIdle: l(lensIdle, other.lensIdle),
      lensIdleText: c(lensIdleText, other.lensIdleText),
      lensOff: l(lensOff, other.lensOff),
    );
  }
}
