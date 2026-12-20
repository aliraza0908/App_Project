import 'package:flutter/material.dart';

/// Talaash identity matched to talaash.microx.tech: cream paper,
/// plum ink, sage green, lavender and tan gold — the website's own
/// palette, so app and web feel like one product.
/// Field names are kept stable so screens keep compiling; the values
/// are the new brand. Screens use [Pal] for accents; surfaces/text
/// come from the active [ThemeData] so dark mode works everywhere.
class Pal {
  static const bg = Color(0xFFFAF8F2), // website cream
      ink = Color(0xFF33273E), // website plum
      muted = Color(0xFF5A5360),
      purple = Color(0xFF33273E), // plum (primary)
      plumDeep = Color(0xFF302B36), // website dark plum
      plumSoft = Color(0xFFA78BCA), // lavender deep
      accentGold = Color(0xFFD6CBA3), // website tan gold
      lilac = Color(0xFFECE5F4), // lavender tint surface
      olive = Color(0xFF86B06C), // website sage
      gold = Color(0xFF756548), // readable tan for text
      line = Color(0xFFD9D4CC),
      card = Color(0xFFFFFFFF);
  /// Editorial serif for italic accent words, as on the website.
  static const serif = 'Georgia';
  static const tealBright = Color(0xFFB9D6A6); // sage light, readable on plum
  static const tealDeep = Color(0xFF2F5D3A); // website auth green
  // Dark surfaces: the same plum identity, full-bleed.
  static const darkBg = Color(0xFF211B28),
      darkCard = Color(0xFF302B36),
      darkLine = Color(0xFF4C4451),
      darkInk = Color(0xFFF4F0E9),
      darkMuted = Color(0xFFB8ADBF),
      darkLilac = Color(0xFF3A3342);

  static const brandGradient = LinearGradient(
    colors: [plumDeep, purple, plumSoft],
    begin: Alignment.topLeft, end: Alignment.bottomRight);
  static const heroGradient = LinearGradient(
    colors: [plumDeep, purple, Color(0xFF4D3D58)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);
  static const oliveGradient = LinearGradient(
    colors: [tealDeep, olive, tealBright],
    begin: Alignment.topLeft, end: Alignment.bottomRight);
  static const goldGradient = LinearGradient(
    colors: [Color(0xFFE2D5A5), accentGold],
    begin: Alignment.topLeft, end: Alignment.bottomRight);
  static List<BoxShadow> softShadow(bool dark) => [
        BoxShadow(color: (dark ? Colors.black : purple).withValues(alpha: dark ? .45 : .10),
            blurRadius: 26, offset: const Offset(0, 12)),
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
        seedColor: olive,
        brightness: brightness,
        primary: dark ? tealBright : purple,
        secondary: olive,
        tertiary: accentGold,
        surface: surface,
      ),
      appBarTheme: const AppBarThemeData(
        backgroundColor: plumDeep,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: foreground, letterSpacing: -1.4, height: 1.08),
        headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: foreground, letterSpacing: -.8),
        titleLarge: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: foreground, letterSpacing: -.4),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: foreground),
        bodyMedium: TextStyle(color: foreground, fontSize: 14.5, height: 1.45),
        labelLarge: TextStyle(color: foreground, fontSize: 15, fontWeight: FontWeight.w700),
        bodyLarge: TextStyle(color: foreground, fontSize: 16),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: dark ? accentGold : purple,
          foregroundColor: dark ? plumDeep : Colors.white,
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: dark ? tealBright : tealDeep,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: dark ? darkCard : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: dark ? darkLine : line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: dark ? darkLine : line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: olive, width: 2)),
        contentPadding: const EdgeInsets.all(16),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: dark ? darkLilac : lilac,
        labelStyle: TextStyle(color: foreground, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(color: dark ? darkLine : line),
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: dark ? darkLine : line)),
      ),
      drawerTheme: DrawerThemeData(backgroundColor: background, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(right: Radius.circular(28)))),
      snackBarTheme: SnackBarThemeData(backgroundColor: plumDeep, contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      listTileTheme: ListTileThemeData(iconColor: dark ? tealBright : tealDeep, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)), backgroundColor: surface),
      dividerTheme: DividerThemeData(color: dark ? darkLine : line),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: olive),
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
