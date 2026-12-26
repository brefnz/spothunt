import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color primary = Color(0xFFABE5CC);
  static const Color secondary = Color(0xFF87A1A4);
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFD8E9E6);
  static const Color textPrimary = Color(0xFF1D293E);
  static const Color textSecondary = secondary;
  static const Color error = Color(0xFFD9534F);

  static ThemeData get lightTheme {
    TextStyle heading(TextStyle? s) => GoogleFonts.poppins(
      textStyle: s,
      color: textPrimary,
      fontWeight: FontWeight.w600,
    );
    final base = GoogleFonts.interTextTheme().apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );
    OutlineInputBorder field(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: BorderSide(color: c, width: w),
    );
    final pill = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(28),
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        onPrimary: textPrimary,
        secondary: secondary,
        surface: background,
        onSurface: textPrimary,
        error: error,
      ),
      textTheme: base.copyWith(
        headlineMedium: heading(base.headlineMedium),
        headlineSmall: heading(base.headlineSmall),
        titleLarge: heading(base.titleLarge),
        titleMedium: heading(base.titleMedium),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: heading(const TextStyle(fontSize: 19)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: background,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 14,
        ),
        border: field(surface),
        enabledBorder: field(surface),
        focusedBorder: field(primary, 2),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: textPrimary,
          minimumSize: const Size(double.infinity, 50),
          shape: pill,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          minimumSize: const Size(double.infinity, 50),
          side: const BorderSide(color: primary, width: 1.5),
          shape: pill,
        ),
      ),
    );
  }
}
