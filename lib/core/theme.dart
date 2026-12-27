import 'package:flutter/material.dart';

/// Talaash identity v3 (Dec 2026 redesign): deep navy ink, electric
/// teal and gold on ice. The old cream/plum/olive palette is gone.
/// Field names are kept stable so screens keep compiling; the values
/// are the new brand. Screens use [Pal] for accents; surfaces/text
/// come from the active [ThemeData] so dark mode works everywhere.
class Pal {
  static const bg =
          Color(0xFFEAF0F7), // ice
      ink =
          Color(0xFF0A1628), // navy ink text
      muted = Color(0xFF5B6B82),
      purple =
          Color(0xFF0B1F3A), // deep navy (primary)
      plumDeep =
          Color(0xFF050D1A), // darkest ink navy
      plumSoft =
          Color(0xFF14406E), // navy blue
      accentGold =
          Color(0xFFFFC24B), // gold
      lilac =
          Color(0xFFD9F6F0), // teal tint surface
      olive =
          Color(0xFF00BFA6), // electric teal
      gold =
          Color(0xFF9A6B00), // readable gold for text
      line = Color(0xFFD5DFEC),
      card = Color(0xFFFFFFFF);
  static const tealBright = Color(0xFF00E5C7);
  static const tealDeep = Color(0xFF00897B);
  // Dark surfaces: the same navy identity, full-bleed.
  static const darkBg = Color(0xFF050D1A),
      darkCard = Color(0xFF0C1E36),
      darkLine = Color(0xFF1D3557),
      darkInk = Color(0xFFEDF4FF),
      darkMuted = Color(0xFF93A7C4),
      darkLilac = Color(0xFF0E2E3A);

  static const brandGradient = LinearGradient(
    colors: [plumDeep, purple, plumSoft],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const heroGradient = LinearGradient(
    colors: [plumDeep, Color(0xFF0A2A52), Color(0xFF065A5E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const oliveGradient = LinearGradient(
    colors: [tealDeep, olive, tealBright],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const goldGradient = LinearGradient(
    colors: [Color(0xFFFFD97A), accentGold],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static List<BoxShadow> softShadow(bool dark) => [
    BoxShadow(
      color: (dark ? Colors.black : purple).withValues(alpha: dark ? .45 : .10),
      blurRadius: 26,
      offset: const Offset(0, 12),
    ),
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
        headlineLarge: TextStyle(
          fontSize: 38,
          fontWeight: FontWeight.w900,
          color: foreground,
          letterSpacing: -1.4,
          height: 1.08,
        ),
        headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: foreground,
          letterSpacing: -.8,
        ),
        titleLarge: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          color: foreground,
          letterSpacing: -.4,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
        bodyMedium: TextStyle(color: foreground, fontSize: 14.5, height: 1.45),
        labelLarge: TextStyle(
          color: foreground,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: TextStyle(color: foreground, fontSize: 16),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: olive,
          foregroundColor: plumDeep,
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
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
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: dark ? darkLine : line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: dark ? darkLine : line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: olive, width: 2),
        ),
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: dark ? darkLine : line),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: background,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: plumDeep,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: dark ? tealBright : tealDeep,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: surface,
      ),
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
