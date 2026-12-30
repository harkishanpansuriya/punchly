import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The night theme. Palette getters below read it, so flipping it repaints the app.
final nightMode = ValueNotifier<bool>(false);
bool get isNight => nightMode.value;
Color _pick(int day, int night) => Color(isNight ? night : day);

Color get ink => _pick(0xff30445b, 0xffeff5ff);
Color get muted => _pick(0xff587086, 0xffbccae5);
Color get hint => _pick(0xff667d90, 0xffa7b9d4);
Color get line => _pick(0xffe7edf1, 0xff314058);
Color get mist => _pick(0xfff0f6fa, 0xff202f4b);

/// The sheet the content sits on.
Color get surface => _pick(0xffffffff, 0xff15213a);

/// Raised blocks and fields on [surface].
Color get card => _pick(0xfff5f8fc, 0xff202f4b);
Color get cardLine => _pick(0xffe8f0fa, 0xff31405b);
const white = Colors.white;
const ease = Cubic(.2, .72, .27, 1);

enum Tone {
  mint(0xffd7f6e7, 0xff19755b),
  peach(0xffffedda, 0xffac5d25),
  blue(0xffe9f4ff, 0xff285681, 0xff283e61, 0xffb7ddff),
  lilac(0xffece9ff, 0xff6c57a3),
  rose(0xffffebe6, 0xffb94e38),
  apricot(0xffff6a25, 0xffffffff),
  plain(0xfff4f7fa, 0xff273f5b, 0xff202f4b, 0xffecf4ff);

  const Tone(this._bg, this._fg, [this._nightBg, this._nightFg]);
  final int _bg, _fg;
  final int? _nightBg, _nightFg;
  Color get background => _pick(_bg, _nightBg ?? _bg);
  Color get foreground => _pick(_fg, _nightFg ?? _fg);
}

TextStyle type(
  double size, {
  int weight = 500,
  Color? color,
  double? spacing,
  double height = 1.4,
  bool display = false,
  bool numbers = false,
}) => TextStyle(
  fontFamily: display ? 'Bricolage' : 'DM Sans',
  fontSize: size,
  color: color ?? ink,
  height: height,
  fontWeight: FontWeight.values[(weight / 100).round().clamp(1, 9) - 1],
  fontVariations: [
    FontVariation('wght', weight.toDouble()),
    FontVariation(
      'opsz',
      display
          ? 22
          : numbers
          ? 14
          : size.clamp(9, 40).toDouble(),
    ),
  ],
  letterSpacing: spacing ?? (display ? -.035 * size : -.16),
  fontFeatures: numbers ? const [FontFeature.tabularFigures()] : null,
);

TextStyle heading(double size) => type(size, weight: 735, display: true, height: 1.15);

SystemUiOverlayStyle get bars => isNight ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
ThemeData get daylight {
  final colors =
      ColorScheme.fromSeed(
        seedColor: const Color(0xffff8c49),
        brightness: isNight ? Brightness.dark : Brightness.light,
      ).copyWith(
        surface: surface,
        primary: _pick(0xff99502e, 0xffffb58e),
        onSurface: ink,
        onSurfaceVariant: muted,
        primaryContainer: _pick(0xffffdbb5, 0xff6a3a22),
        onPrimaryContainer: _pick(0xff7c3b18, 0xffffe3d2),
        secondaryContainer: Tone.blue.background,
        outlineVariant: line,
        error: Tone.rose.foreground,
      );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'DM Sans',
    colorScheme: colors,
    scaffoldBackgroundColor: surface,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      systemOverlayStyle: bars,
      surfaceTintColor: Colors.transparent,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: PredictiveBackPageTransitionsBuilder()},
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(29)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: cardLine, width: 1.4),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: surface,
      contentTextStyle: type(14, weight: 630),
      elevation: 5,
      actionTextColor: Tone.blue.foreground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
        side: BorderSide(color: cardLine),
      ),
    ),
  );
}
