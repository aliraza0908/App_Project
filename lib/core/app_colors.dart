import 'package:flutter/material.dart';

/// App ke saare colors ek hi jagah par.
/// Theme: "Emerald Trust + Gold"
///  - Green  = trust / safety
///  - Blue   = Active Member (Blue Tick)
///  - Gold   = Verified Pro (Gold Tag)
class AppColors {
  AppColors._();

  // Main brand colors
  static const Color primary = Color(0xFF0E5A4F);
  static const Color primaryDark = Color(0xFF062F2A);
  static const Color accent = Color(0xFF16C79A);

  // Trust tier colors
  static const Color gold = Color(0xFFF5B73B);
  static const Color goldDark = Color(0xFF9A6200);
  static const Color goldSoft = Color(0xFFFFF4DB);
  static const Color blue = Color(0xFF2F7DF6);
  static const Color blueDark = Color(0xFF1858B8);
  static const Color blueSoft = Color(0xFFE6F0FF);

  // Neutral colors
  static const Color background = Color(0xFFF4F8F6);
  static const Color card = Colors.white;
  static const Color textDark = Color(0xFF10201D);
  static const Color textGrey = Color(0xFF6A7B77);
  static const Color border = Color(0xFFE0E9E6);
  static const Color mintSoft = Color(0xFFE3F6EF);

  // Status colors
  static const Color success = Color(0xFF1FA971);
  static const Color danger = Color(0xFFE5484D);

  // Gradients
  static const LinearGradient mainGradient = LinearGradient(
    colors: [primaryDark, primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [primary, accent],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFFFD36B), gold],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
