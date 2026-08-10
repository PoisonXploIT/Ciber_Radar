import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Professional instrument theme — sober, technical, trustworthy.
/// Dark slate base, blue accent; semantic colors only for status.
class AppTheme {
  // Colors
  static const Color background = Color(0xFF0F1419); // Deep slate
  static const Color surface = Color(0xFF161D24); // Cards/panels
  static const Color primary = Color(0xFF3B82F6); // Technical blue
  static const Color secondary = Color(0xFF2563EB); // Deeper blue
  static const Color accent = Color(0xFFEF4444); // Alerts (red)
  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color success = Color(0xFF22C55E); // Green
  static const Color textHigh = Color(0xFFE6EDF3); // High contrast text
  static const Color textMedium = Color(0xFF9DA9B3); // Medium contrast
  static const Color textDim = Color(0xFF5B6670); // Dimmed text

  static ThemeData get themeData {
    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      primaryColor: primary,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: secondary,
        surface: surface,
        error: accent,
        onPrimary: background,
        onSecondary: background,
        onSurface: textHigh,
        onError: background,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.roboto(color: textHigh, fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: 0.2),
        iconTheme: const IconThemeData(color: textMedium),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: background,
        selectedItemColor: primary,
        unselectedItemColor: textDim,
        type: BottomNavigationBarType.fixed,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          elevation: 0,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xFF243040)),
        ),
      ),
      dividerTheme: const DividerThemeData(color: Color(0xFF1E2936)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF243040)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF243040)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
    );

    return base.copyWith(
      textTheme: GoogleFonts.robotoTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.roboto(color: textHigh, fontWeight: FontWeight.w700),
        headlineMedium: GoogleFonts.roboto(color: textHigh, fontWeight: FontWeight.w600),
        titleLarge: GoogleFonts.roboto(color: textHigh, fontWeight: FontWeight.w600),
        bodyLarge: GoogleFonts.roboto(color: textHigh, fontSize: 16),
        bodyMedium: GoogleFonts.roboto(color: textMedium, fontSize: 14),
        labelLarge: GoogleFonts.roboto(color: Colors.white, fontWeight: FontWeight.w600), // Button text
      ),
    );
  }
}
