import 'package:flutter/material.dart';

/// Brand palette matched to talaash.microx.tech (cream #F6F3EE,
/// plum #3D2F45, olive #6F8F5A) + light/dark themes. Screens use [Pal] brand colours
/// for accents; surfaces/text come from the active [ThemeData] so dark
/// mode works everywhere without per-screen changes.
class Pal {
  static const bg = Color(0xFFF7F3EC),
      ink = Color(0xFF29282D),
      muted = Color(0xFF777E79),
      purple = Color(0xFF3D2F45),
      plumDeep = Color(0xFF241A2E),
      plumSoft = Color(0xFF5B4768),
      accentGold = Color(0xFFC9A227),
      lilac = Color(0xFFE9E3F1),
      olive = Color(0xFF6F8F5A),
      gold = Color(0xFF856B50),
      line = Color(0xFFE3DED6),
      card = Color(0xFFFFFFFF);
  // Dark surfaces
  static const darkBg = Color(0xFF17131C),
      darkCard = Color(0xFF221C2B),
      darkLine = Color(0xFF352D42),
      darkInk = Color(0xFFF1ECF7),
      darkMuted = Color(0xFFB3A8C4),
      darkLilac = Color(0xFF2E2440);

  static const brandGradient = LinearGradient(
    colors: [plumDeep, purple, plumSoft],
    begin: Alignment.topLeft, end: Alignment.bottomRight);
  static const oliveGradient = LinearGradient(
    colors: [Color(0xFF59744A), olive],
    begin: Alignment.topLeft, end: Alignment.bottomRight);
  static List<BoxShadow> softShadow(bool dark) => [
        BoxShadow(color: (dark ? Colors.black : purple).withValues(alpha: dark ? .35 : .08),
            blurRadius: 24, offset: const Offset(0, 10)),
      ];

  static ThemeData get theme => _build(Brightness.light);
  static ThemeData get darkTheme => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final background = dark ? darkBg : bg;
    final foreground = dark ? darkInk : ink;
    final surface = dark ? darkCard : card;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: background,
      fontFamily: 'Roboto',
      colorScheme: ColorScheme.fromSeed(
        seedColor: purple,
        brightness: brightness,
        surface: surface,
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: background,
        foregroundColor: foreground,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(fontSize: 33, fontWeight: FontWeight.w800, color: foreground, letterSpacing: -1.2, height: 1.12),
        headlineMedium: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: foreground, letterSpacing: -.7),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: foreground),
        bodyMedium: TextStyle(color: foreground, fontSize: 14.5, height: 1.45),
        labelLarge: TextStyle(color: foreground, fontSize: 15, fontWeight: FontWeight.w700),
        bodyLarge: TextStyle(color: foreground, fontSize: 16),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: dark ? darkCard : const Color(0xFFF0EFF3),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: olive, width: 1.6)),
        contentPadding: const EdgeInsets.all(16),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: dark ? darkLilac : const Color(0xFFE4EBD9),
        labelStyle: TextStyle(color: foreground),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(color: dark ? darkLine : line),
        ),
      ),
      drawerTheme: DrawerThemeData(backgroundColor: background, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(right: Radius.circular(28)))),
      snackBarTheme: SnackBarThemeData(backgroundColor: purple, contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      listTileTheme: ListTileThemeData(iconColor: dark ? darkInk : purple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)), backgroundColor: surface),
      dividerTheme: DividerThemeData(color: dark ? darkLine : line),
    );
  }
}

/// Theme-aware surface colours for shared widgets.
extension PalContext on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get surfaceColor => isDark ? Pal.darkCard : Pal.card;
  Color get lineColor => isDark ? Pal.darkLine : Pal.line;
  Color get inkColor => isDark ? Pal.darkInk : Pal.ink;
  Color get mutedColor => isDark ? Pal.darkMuted : Pal.muted;
  Color get lilacColor => isDark ? Pal.darkLilac : Pal.lilac;
}
