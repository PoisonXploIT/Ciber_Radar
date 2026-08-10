import 'package:flutter/material.dart';

/// Centralized color system — Professional instrument theme
/// Slate/graphite base + technical blue accent.
/// Semantic colors (green/amber/red) reserved for STATUS only.
class AppColors {
  // Private constructor to prevent instantiation
  AppColors._();

  // ========== Background (dark slate, neutral) ==========
  static const Color primaryBackground = Color(0xFF0F1419); // Deep slate
  static const Color secondaryBackground = Color(0xFF161D24); // Panels, cards
  static const Color surfaceElevated = Color(0xFF1C252E); // Elements above cards

  // ========== Text ==========
  static const Color primaryText = Color(0xFFE6EDF3); // Soft white
  static const Color secondaryText = Color(0xFF9DA9B3); // Muted gray
  static const Color disabledText = Color(0xFF5B6670); // Disabled elements

  // ========== Accent (technical blue) ==========
  static const Color primaryAccent = Color(0xFF3B82F6); // Technical blue
  static const Color accentHover = Color(0xFF60A5FA); // Lighter
  static const Color accentPressed = Color(0xFF2563EB); // Deeper

  // ========== Statuses (semantic only) ==========
  static const Color success = Color(0xFF22C55E); // Safe, success
  static const Color warning = Color(0xFFF59E0B); // Warning, in progress
  static const Color error = Color(0xFFEF4444); // Error, critical
  static const Color info = Color(0xFF3B82F6); // Info (blue)

  // ========== RF module specific ==========
  static const Color recording = Color(0xFFEF4444); // Recording (red)
  static const Color transmitting = Color(0xFF22C55E); // Transmitting (green)
  static const Color jamming = Color(0xFFF59E0B); // Jamming (amber)
  static const Color idle = Color(0xFF94A3B8); // Idle (neutral gray)
  static const Color searching = Color(0xFF3B82F6); // Scanning (blue)

  // ========== Borders ==========
  static const Color borderDefault = Color(0xFF243040);
  static const Color borderFocus = Color(0xFF3B82F6);
  static const Color divider = Color(0xFF1E2936);

  // ========== Logs / Console ==========
  static const Color logBackground = Color(0xFF0A0E12);
  static const Color logText = Color(0xFF94D8A0); // Pale green (console)
  static const Color logError = Color(0xFFEF4444);
  static const Color logSystem = Color(0xFF3B82F6);
  static const Color logUserInput = Color(0xFFE6EDF3);

  // ========== Colors for Material ColorScheme ==========
  
  /// Get ColorScheme for dark theme
  static ColorScheme get darkColorScheme {
    return const ColorScheme.dark(
      primary: primaryAccent,
      onPrimary: primaryBackground,
      secondary: primaryAccent,
      onSecondary: primaryBackground,
      error: error,
      onError: primaryText,
      surface: secondaryBackground,
      onSurface: primaryText,
      outline: borderDefault,
    );
  }

  /// Map a module state string to its semantic color.
  static Color getModuleStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'idle':
        return idle;
      case 'recordsignal':
      case 'recording':
        return recording;
      case 'sendsignal':
      case 'transmitting':
        return transmitting;
      case 'jamming':
        return jamming;
      case 'detectsignal':
      case 'searching':
        return searching;
      default:
        return secondaryText;
    }
  }
}
