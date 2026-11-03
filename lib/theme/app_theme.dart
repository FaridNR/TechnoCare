import 'package:flutter/material.dart';

class AppTheme {
  // Core Semantic Palette (Organic Biophilic / Campus Health & Next-Gen Discovery)
  static const Color primary = Color(0xFF15803D); // Vibrant Emerald Green
  static const Color primaryDark = Color(0xFF0F4A25); // Deep Forest Green (Anchor & Action)
  static const Color primaryContainer = Color(0xFFDCFCE7); // Mint Glow Container
  static const Color secondary = Color(0xFF059669); // Crisp Sage Green
  static const Color accent = Color(0xFFD97706); // Warm Amber Alert
  static const Color background = Color(0xFFF6F9F7); // Biophilic Off-White Canvas
  static const Color surface = Color(0xFFFFFFFF); // Clean White Card Surface
  static const Color surfaceMuted = Color(0xFFEEF5F1); // Soft Sage/Pistachio Tinted Surface
  static const Color border = Color(0xFFE0ECE5); // Delicate Bio-Border
  static const Color textPrimary = Color(0xFF0F1E17); // Deep Charcoal Slate
  static const Color textSecondary = Color(0xFF4B6056); // Muted Forest Gray
  static const Color urgentRed = Color(0xFFDC2626); // High Priority Urgent Red
  static const Color urgentContainer = Color(0xFFFEE2E2); // Alert Pink/Red Tint
  static const Color mintAccent = Color(0xFFA7F3D0); // Luminous Mint Highlight

  // Tactical Squircle Radii
  static const double radiusCard = 24.0;
  static const double radiusHero = 28.0;
  static const double radiusPill = 36.0;

  // Soft Ambient Shadows
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF0F4A25).withValues(alpha: 0.05),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  static List<BoxShadow> get floatingDockShadow => [
        BoxShadow(
          color: const Color(0xFF0A2E17).withValues(alpha: 0.12),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];

  static List<BoxShadow> get glowButtonShadow => [
        BoxShadow(
          color: primary.withValues(alpha: 0.35),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: secondary,
        surface: surface,
        error: urgentRed,
      ),
      scaffoldBackgroundColor: background,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: border, width: 1.2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryDark,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          minimumSize: const Size(64, 46),
          side: const BorderSide(color: border, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: border, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: border, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary, width: 1.8),
        ),
        labelStyle: const TextStyle(color: textSecondary, fontSize: 14),
        hintStyle: const TextStyle(color: textSecondary, fontSize: 14),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 1,
        indicatorColor: primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: primary,
            );
          }
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: textSecondary,
          );
        }),
      ),
    );
  }
}
