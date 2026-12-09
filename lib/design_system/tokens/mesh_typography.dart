import 'package:flutter/material.dart';

/// Typography scale supporting Latin, Devanagari, Arabic, and Urdu Nastaliq.
///
/// Uses zero network fonts (offline-first). Urdu (`ur`) uses generous line
/// height (`1.95`) so Nastaliq ascenders/descenders never clip.
abstract final class MeshTypography {
  static const String sansFamily = 'sans-serif';
  static const String urduFamily = 'NotoNastaliqUrdu';
  static const String monoFamily = 'monospace';

  static TextTheme textTheme({
    required Color primaryColor,
    required Color secondaryColor,
    Locale? locale,
  }) {
    final isUrdu = locale?.languageCode == 'ur';
    final isArabic = locale?.languageCode == 'ar';
    final lineHeightMultiplier = isUrdu ? 1.95 : (isArabic ? 1.55 : 1.35);
    final family = isUrdu ? urduFamily : sansFamily;
    final fallback = isUrdu ? const <String>[sansFamily] : null;

    TextStyle style({
      required double size,
      required FontWeight weight,
      Color? color,
      double? letterSpacing,
    }) {
      return TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: size,
        fontWeight: weight,
        height: lineHeightMultiplier,
        letterSpacing: isUrdu || isArabic ? 0 : letterSpacing,
        color: color ?? primaryColor,
      );
    }

    return TextTheme(
      displaySmall: style(size: 28, weight: FontWeight.w700),
      headlineMedium: style(size: 22, weight: FontWeight.w700),
      titleLarge: style(size: 18, weight: FontWeight.w600),
      titleMedium: style(size: 16, weight: FontWeight.w600),
      titleSmall: style(size: 14, weight: FontWeight.w600),
      bodyLarge: style(size: 16, weight: FontWeight.w400),
      bodyMedium: style(size: 14, weight: FontWeight.w400),
      bodySmall: style(
        size: 12,
        weight: FontWeight.w400,
        color: secondaryColor,
      ),
      labelLarge: style(size: 14, weight: FontWeight.w600, letterSpacing: 0.2),
      labelMedium: style(
        size: 12,
        weight: FontWeight.w600,
        color: secondaryColor,
      ),
      labelSmall: style(
        size: 11,
        weight: FontWeight.w500,
        color: secondaryColor,
      ),
    );
  }

  static TextStyle mono({
    required Color color,
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w600,
  }) {
    return TextStyle(
      fontFamily: monoFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: 1.2,
      height: 1.4,
      color: color,
    );
  }
}
