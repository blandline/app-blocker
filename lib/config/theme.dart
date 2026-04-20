// lib/config/theme.dart
// QRBrick premium glassmorphism theme — dark-first, auto light.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class QRBrickTheme {
  QRBrickTheme._();

  // ─── Color Palette ───────────────────────────────────────────────────

  // Dark
  static const Color darkBackground = Color(0xFF0A0E21);
  static const Color darkSurface = Color(0xFF141829);
  static const Color darkCard = Color(0xFF1C2235);
  static const Color darkAccent = Color(0xFF00D4FF);
  static const Color darkAccentSecondary = Color(0xFF7B5EA7);
  static const Color darkText = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFB0B8D0);
  static const Color darkDivider = Color(0xFF2A3050);

  // Light
  static const Color lightBackground = Color(0xFFF5F7FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightAccent = Color(0xFF1A237E);
  static const Color lightAccentSecondary = Color(0xFF7B5EA7);
  static const Color lightText = Color(0xFF0A0E21);
  static const Color lightTextSecondary = Color(0xFF5C6B8A);
  static const Color lightDivider = Color(0xFFE0E6F0);

  // Status
  static const Color colorLocked = Color(0xFFFF4757);
  static const Color colorUnlocked = Color(0xFF2ED573);
  static const Color colorWarning = Color(0xFFFFB142);

  // Glass
  static const double glassBlur = 20.0;
  static const double glassOpacityDark = 0.10;
  static const double glassOpacityLight = 0.75;

  // Borders
  static const double cardRadius = 20.0;
  static const double buttonRadius = 16.0;
  static const double chipRadius = 10.0;

  // ─── Text Styles ─────────────────────────────────────────────────────

  static TextStyle _inter(double size, FontWeight weight, Color color) =>
      GoogleFonts.inter(fontSize: size, fontWeight: weight, color: color);

  static TextStyle displayLarge(Color c) => _inter(32, FontWeight.w700, c);
  static TextStyle displayMedium(Color c) => _inter(26, FontWeight.w700, c);
  static TextStyle titleLarge(Color c) => _inter(22, FontWeight.w600, c);
  static TextStyle titleMedium(Color c) => _inter(18, FontWeight.w600, c);
  static TextStyle titleSmall(Color c) => _inter(15, FontWeight.w600, c);
  static TextStyle bodyLarge(Color c) => _inter(16, FontWeight.w400, c);
  static TextStyle bodyMedium(Color c) => _inter(14, FontWeight.w400, c);
  static TextStyle bodySmall(Color c) => _inter(12, FontWeight.w400, c);
  static TextStyle labelLarge(Color c) => _inter(14, FontWeight.w600, c);
  static TextStyle labelSmall(Color c) => _inter(11, FontWeight.w500, c);

  // ─── Gradient Helpers ────────────────────────────────────────────────

  static LinearGradient accentGradient({bool dark = true}) => LinearGradient(
        colors: dark
            ? [darkAccent, darkAccentSecondary]
            : [lightAccent, lightAccentSecondary],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static LinearGradient backgroundGradient({bool dark = true}) =>
      LinearGradient(
        colors: dark
            ? [darkBackground, const Color(0xFF0D1226)]
            : [lightBackground, const Color(0xFFEDF0F7)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );

  // ─── Material ThemeData ──────────────────────────────────────────────

  static ThemeData dark() => _buildTheme(Brightness.dark);
  static ThemeData light() => _buildTheme(Brightness.light);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? darkBackground : lightBackground;
    final surface = isDark ? darkSurface : lightSurface;
    final accent = isDark ? darkAccent : lightAccent;
    final textColor = isDark ? darkText : lightText;
    final textSec = isDark ? darkTextSecondary : lightTextSecondary;
    final divider = isDark ? darkDivider : lightDivider;

    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: accent,
        onPrimary: isDark ? darkBackground : Colors.white,
        secondary: isDark ? darkAccentSecondary : lightAccentSecondary,
        onSecondary: Colors.white,
        error: colorLocked,
        onError: Colors.white,
        surface: surface,
        onSurface: textColor,
      ),
      textTheme: TextTheme(
        displayLarge: _inter(32, FontWeight.w700, textColor),
        displayMedium: _inter(26, FontWeight.w700, textColor),
        titleLarge: _inter(22, FontWeight.w600, textColor),
        titleMedium: _inter(18, FontWeight.w600, textColor),
        titleSmall: _inter(15, FontWeight.w600, textColor),
        bodyLarge: _inter(16, FontWeight.w400, textColor),
        bodyMedium: _inter(14, FontWeight.w400, textColor),
        bodySmall: _inter(12, FontWeight.w400, textSec),
        labelLarge: _inter(14, FontWeight.w600, textColor),
        labelSmall: _inter(11, FontWeight.w500, textSec),
      ),
      dividerColor: divider,
      iconTheme: IconThemeData(color: textColor),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textColor),
        titleTextStyle: _inter(18, FontWeight.w600, textColor),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: isDark ? darkBackground : Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: _inter(16, FontWeight.w600, Colors.white),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          side: BorderSide(color: accent),
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: isDark ? darkBackground : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? Colors.white.withAlpha(13)
            : Colors.black.withAlpha(8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(chipRadius),
          borderSide: BorderSide.none,
        ),
        hintStyle: _inter(14, FontWeight.w400, textSec),
      ),
      cardTheme: CardTheme(
        color: isDark ? darkCard : lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark
            ? Colors.white.withAlpha(20)
            : Colors.black.withAlpha(10),
        labelStyle: _inter(12, FontWeight.w500, textColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? darkSurface : lightSurface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: isDark ? darkSurface : lightSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? darkCard : lightCard,
        contentTextStyle: _inter(14, FontWeight.w400, textColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// Extension for easy access to custom colors from context
extension QRBrickColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get accent =>
      isDark ? QRBrickTheme.darkAccent : QRBrickTheme.lightAccent;
  Color get textPrimary =>
      isDark ? QRBrickTheme.darkText : QRBrickTheme.lightText;
  Color get textSecondary =>
      isDark ? QRBrickTheme.darkTextSecondary : QRBrickTheme.lightTextSecondary;
  Color get bg =>
      isDark ? QRBrickTheme.darkBackground : QRBrickTheme.lightBackground;
  Color get surface =>
      isDark ? QRBrickTheme.darkSurface : QRBrickTheme.lightSurface;
  Color get cardBg =>
      isDark ? QRBrickTheme.darkCard : QRBrickTheme.lightCard;
}
