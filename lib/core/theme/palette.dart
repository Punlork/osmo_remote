import 'package:flutter/material.dart';

/// Graphite light and dark ramps. Red is reserved for "camera is recording"; orange [accent] marks ride things only.
/// A ThemeExtension so its colours fade together with the rest of the theme on a switch.
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.brightness,
    required this.page,
    required this.card,
    required this.hairline,
    required this.primary,
    required this.secondary,
    required this.muted,
    required this.tally,
    required this.low,
    required this.lensRec,
    required this.lensGlow,
    required this.lensIdle,
    required this.lensIdleText,
    required this.lensOff,
    required this.accent,
    required this.onAccent,
  });

  final Brightness brightness;
  final Color page, card, hairline, primary, secondary, muted, tally, low;

  /// Flat record key: solid while recording, a dark tint when ready, neutral when unavailable.
  final Color lensRec, lensGlow, lensIdle, lensIdleText, lensOff;

  /// Ride accent (route line, selected mark, speed graph) and the text that sits on it.
  final Color accent, onAccent;

  static const dark = Palette(
    brightness: Brightness.dark,
    page: Color(0xFF141415),
    card: Color(0xFF19191B),
    hairline: Color(0x14EDEDED),
    primary: Color(0xFFEDEDED),
    secondary: Color(0xFFA1A1A6),
    muted: Color(0xFF85858B),
    tally: Color(0xFFE5484D),
    low: Color(0xFFE8A33D),
    lensRec: Color(0xFFD93D42),
    lensGlow: Color(0x40D93D42),
    lensIdle: Color(0xFF2A1A1C),
    lensIdleText: Color(0xFFE9A9AC),
    lensOff: Color(0xFF1E1A1B),
    accent: Color(0xFFFC6A2F),
    onAccent: Color(0xFF141415),
  );

  static const light = Palette(
    brightness: Brightness.light,
    page: Color(0xFFFAFAFA),
    card: Color(0xFFFFFFFF),
    hairline: Color(0x14171717),
    primary: Color(0xFF171717),
    secondary: Color(0xFF525252),
    muted: Color(0xFF737373),
    tally: Color(0xFFDC2626),
    low: Color(0xFFB45309),
    lensRec: Color(0xFFDC2626),
    lensGlow: Color(0x38DC2626),
    lensIdle: Color(0xFFFDE2E3),
    lensIdleText: Color(0xFFB42318),
    lensOff: Color(0xFFF1F1F2),
    accent: Color(0xFFC2410C),
    onAccent: Color(0xFFFFFFFF),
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
    return Palette(
      brightness: t < 0.5 ? brightness : other.brightness,
      page: c(page, other.page),
      card: c(card, other.card),
      hairline: c(hairline, other.hairline),
      primary: c(primary, other.primary),
      secondary: c(secondary, other.secondary),
      muted: c(muted, other.muted),
      tally: c(tally, other.tally),
      low: c(low, other.low),
      lensRec: c(lensRec, other.lensRec),
      lensGlow: c(lensGlow, other.lensGlow),
      lensIdle: c(lensIdle, other.lensIdle),
      lensIdleText: c(lensIdleText, other.lensIdleText),
      lensOff: c(lensOff, other.lensOff),
      accent: c(accent, other.accent),
      onAccent: c(onAccent, other.onAccent),
    );
  }
}
