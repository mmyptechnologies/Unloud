// Unloud theme. Values mirror design/tokens.json; widgets use these tokens
// only (no hex values or font sizes in feature code).
import 'package:material_ui/material_ui.dart';

abstract final class UColors {
  static const paper = Color(0xFFF4F4F1);
  static const surface = Color(0xFFFFFFFF);
  static const chip = Color(0xFFE7E7E2);
  static const track = Color(0xFFE4E4DF);
  static const hairline = Color(0xFFDEDED8);
  static const switchOff = Color(0xFFC9C9C3);
  static const radioOff = Color(0xFFB9B9B3);
  static const ink = Color(0xFF151515);
  static const muted = Color(0xFF6A6A66);
  static const calm = Color(0xFF2F6B55);
  static const loud = Color(0xFFC2410C);
  static const knob = Color(0xFFFFFFFF);

  // Quiet mode (dark): pause screen + focus session.
  static const darkBg = Color(0xFF151515);
  static const darkRaised = Color(0xFF2A2A28);
  static const darkLine = Color(0xFF3A3A37);
  static const darkText = Color(0xFFF4F4F1);
  static const darkMuted = Color(0xFFA3A39E);
  static const darkCalmFill = Color(0xFF1E2A24);
}

/// The light or dark palette, picked from the ambient theme brightness so
/// shared widgets work on both paper and quiet-mode screens.
class UPalette {
  const UPalette._({
    required this.bg,
    required this.fg,
    required this.muted,
    required this.line,
    required this.raised,
  });

  final Color bg;
  final Color fg;
  final Color muted;
  final Color line;
  final Color raised;

  bool get isDark => bg == UColors.darkBg;

  static const light = UPalette._(
    bg: UColors.paper,
    fg: UColors.ink,
    muted: UColors.muted,
    line: UColors.hairline,
    raised: UColors.chip,
  );
  static const dark = UPalette._(
    bg: UColors.darkBg,
    fg: UColors.darkText,
    muted: UColors.darkMuted,
    line: UColors.darkLine,
    raised: UColors.darkRaised,
  );

  static UPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

abstract final class USpace {
  static const screenX = 24.0;
  static const screenTop = 48.0;
  static const screenBottom = 28.0;
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 20.0;
  static const xxl = 24.0, section = 28.0;
  static const minTouch = 44.0;
}

abstract final class USize {
  static const buttonPrimary = 56.0;
  static const buttonCompact = 52.0;
  static const buttonSecondary = 52.0;
  static const chip = 44.0;
  static const listRow = 60.0;
  static const toggleRow = 56.0;
  static const listRowCompact = 44.0;
  static const navBar = 72.0;
  static const appCircle = 36.0;
  static const toggleW = 44.0, toggleH = 26.0, knob = 20.0;
  static const icon = 22.0, iconSm = 18.0, iconXs = 14.0;
  static const noiseRing = 200.0;
  static const breath = 150.0;
  static const progressRing = 260.0;
  static const chartHeight = 120.0;
}

abstract final class URadius {
  static const card = 16.0;
  static const toggle = 13.0;
  static const bar = 2.0;
  static const chartBar = 4.0;
  static const pill = 999.0;
}

abstract final class UMotion {
  static const ui = Duration(milliseconds: 200);
  static const ring = Duration(milliseconds: 600);
  static const breath = Duration(seconds: 4);
  static const hold = Duration(seconds: 3);
  static const curve = Curves.easeOutCubic;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

/// Text styles. Letter spacing in tokens is em, so multiply by font size.
abstract final class UText {
  static const _sans = 'Geist';
  static const _mono = 'GeistMono';

  static TextStyle _s(
    double size,
    FontWeight w, {
    double em = 0,
    double? height,
    String family = _sans,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: w,
    letterSpacing: em * size,
    height: height,
  );

  static final display = _s(60, FontWeight.w300, em: -0.05, height: 1.0);
  static final timer = _s(54, FontWeight.w300, em: -0.04, family: _mono);
  static final stat = _s(36, FontWeight.w400, em: -0.04, height: 1.1);
  static final headline = _s(30, FontWeight.w500, em: -0.035, height: 1.1);
  static final title = _s(26, FontWeight.w500, em: -0.03);
  static final metric = _s(20, FontWeight.w500, em: -0.02);
  static final bodyLarge = _s(16, FontWeight.w500);
  static final body = _s(15, FontWeight.w400, height: 1.45);
  static final bodyMedium = _s(15, FontWeight.w500);
  static final caption = _s(14, FontWeight.w400);
  static final small = _s(13, FontWeight.w400, height: 1.4);
  static final smallMedium = _s(13, FontWeight.w500);
  static final nav = _s(11, FontWeight.w400);
  static final navActive = _s(11, FontWeight.w500);
  static final label = _s(
    11,
    FontWeight.w400,
    em: 0.08,
    family: _mono,
  ); // render text in UPPERCASE
  static final mono11 = _s(11, FontWeight.w400, family: _mono);
  static final mono12 = _s(12, FontWeight.w400, family: _mono);
  static final mono12Caps = _s(12, FontWeight.w400, em: 0.08, family: _mono);
  static final mono13 = _s(13, FontWeight.w400, family: _mono);
  static final mono14 = _s(14, FontWeight.w400, family: _mono);
  static final mono15Medium = _s(15, FontWeight.w500, family: _mono);
  static final mono16Medium = _s(16, FontWeight.w500, family: _mono);
  static final circleLetter = _s(15, FontWeight.w500);
}

ThemeData unloudLightTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: UColors.ink,
    onPrimary: UColors.paper,
    secondary: UColors.calm,
    onSecondary: UColors.surface,
    error: UColors.loud,
    onError: UColors.surface,
    surface: UColors.paper,
    onSurface: UColors.ink,
    outline: UColors.hairline,
  );
  return _base(scheme, UPalette.light);
}

/// Used for the pause screen and focus session ("quiet mode = dark").
ThemeData unloudQuietTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: UColors.darkText,
    onPrimary: UColors.ink,
    secondary: UColors.calm,
    onSecondary: UColors.surface,
    error: UColors.loud,
    onError: UColors.surface,
    surface: UColors.darkBg,
    onSurface: UColors.darkText,
    outline: UColors.darkLine,
  );
  return _base(scheme, UPalette.dark);
}

ThemeData _base(ColorScheme scheme, UPalette p) {
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    fontFamily: 'Geist',
    splashFactory: NoSplash.splashFactory,
    highlightColor: p.line.withValues(alpha: 0.4),
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    textTheme: TextTheme(
      displayLarge: UText.display.copyWith(color: p.fg),
      headlineMedium: UText.headline.copyWith(color: p.fg),
      titleLarge: UText.title.copyWith(color: p.fg),
      titleMedium: UText.bodyLarge.copyWith(color: p.fg),
      bodyLarge: UText.body.copyWith(color: p.fg),
      bodyMedium: UText.body.copyWith(color: p.muted),
      bodySmall: UText.small.copyWith(color: p.muted),
      labelSmall: UText.label.copyWith(color: p.muted),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.fg,
      contentTextStyle: UText.caption.copyWith(color: p.bg),
      behavior: SnackBarBehavior.floating,
    ),
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.fg),
  );
}
