// Reference theme for Unloud — values mirror design/tokens.json.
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

  // Quiet mode (dark) — pause screen + focus session
  static const darkBg = Color(0xFF151515);
  static const darkRaised = Color(0xFF2A2A28);
  static const darkLine = Color(0xFF3A3A37);
  static const darkText = Color(0xFFF4F4F1);
  static const darkMuted = Color(0xFFA3A39E);
  static const darkCalmFill = Color(0xFF1E2A24);
}

abstract final class USpace {
  static const screenX = 24.0;
  static const screenTop = 48.0;
  static const xs = 4.0,
      sm = 8.0,
      md = 12.0,
      lg = 16.0,
      xl = 20.0,
      xxl = 24.0,
      section = 28.0;
  static const minTouch = 44.0;
}

abstract final class URadius {
  static const card = 16.0;
  static const toggle = 13.0;
  static const bar = 2.0;
  static const pill = 999.0;
}

/// Text styles. Letter spacing in tokens is em → multiply by font size.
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
  static final small = _s(13, FontWeight.w400, height: 1.4);
  static final nav = _s(11, FontWeight.w400);
  static final label = _s(
    11,
    FontWeight.w400,
    em: 0.08,
    family: _mono,
  ); // render text in UPPERCASE
  static final mono12 = _s(12, FontWeight.w400, family: _mono);
  static final mono13 = _s(13, FontWeight.w400, family: _mono);
  static final mono14 = _s(14, FontWeight.w400, family: _mono);
}

ThemeData unloudLightTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: UColors.ink,
    onPrimary: UColors.paper,
    secondary: UColors.calm,
    onSecondary: Colors.white,
    error: UColors.loud,
    onError: Colors.white,
    surface: UColors.paper,
    onSurface: UColors.ink,
    outline: UColors.hairline,
  );
  return _base(
    scheme,
    UColors.paper,
    UColors.ink,
    UColors.muted,
    UColors.hairline,
  );
}

/// Used for the pause screen and focus session ("quiet mode = dark").
ThemeData unloudQuietTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: UColors.darkText,
    onPrimary: UColors.ink,
    secondary: UColors.calm,
    onSecondary: Colors.white,
    error: UColors.loud,
    onError: Colors.white,
    surface: UColors.darkBg,
    onSurface: UColors.darkText,
    outline: UColors.darkLine,
  );
  return _base(
    scheme,
    UColors.darkBg,
    UColors.darkText,
    UColors.darkMuted,
    UColors.darkLine,
  );
}

ThemeData _base(
  ColorScheme scheme,
  Color bg,
  Color fg,
  Color muted,
  Color line,
) {
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    fontFamily: 'Geist',
    splashFactory: NoSplash.splashFactory,
    dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
    textTheme: TextTheme(
      displayLarge: UText.display.copyWith(color: fg),
      headlineMedium: UText.headline.copyWith(color: fg),
      titleLarge: UText.title.copyWith(color: fg),
      titleMedium: UText.bodyLarge.copyWith(color: fg),
      bodyLarge: UText.body.copyWith(color: fg),
      bodyMedium: UText.body.copyWith(color: muted),
      bodySmall: UText.small.copyWith(color: muted),
      labelSmall: UText.label.copyWith(color: muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: fg,
        foregroundColor: bg,
        minimumSize: const Size.fromHeight(56),
        shape: const StadiumBorder(),
        textStyle: UText.bodyLarge,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: fg,
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        side: BorderSide(color: line),
        textStyle: UText.body.copyWith(fontWeight: FontWeight.w400),
      ),
    ),
  );
}
