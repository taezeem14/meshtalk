import 'package:flutter/material.dart';
import 'package:meshtalk/design_system/tokens/mesh_colors.dart';
import 'package:meshtalk/design_system/tokens/mesh_elevation.dart';
import 'package:meshtalk/design_system/tokens/mesh_radius.dart';
import 'package:meshtalk/design_system/tokens/mesh_spacing.dart';
import 'package:meshtalk/design_system/tokens/mesh_typography.dart';

/// Material 3 dark-first and light themes for MeshTalk.
abstract final class MeshTheme {
  static ThemeData dark({Locale? locale}) => _build(
    brightness: Brightness.dark,
    tokens: MeshColorScheme.dark,
    locale: locale,
  );

  static ThemeData light({Locale? locale}) => _build(
    brightness: Brightness.light,
    tokens: MeshColorScheme.light,
    locale: locale,
  );

  static ThemeData _build({
    required Brightness brightness,
    required MeshColorScheme tokens,
    Locale? locale,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.accent,
      onPrimary: isDark ? MeshColors.obsidianBg : Colors.white,
      secondary: tokens.accentSecondary,
      onSecondary: Colors.white,
      error: tokens.danger,
      onError: Colors.white,
      surface: tokens.surface,
      onSurface: tokens.textPrimary,
      surfaceContainerHighest: tokens.surfaceElevated,
      outline: tokens.border,
      outlineVariant: tokens.border.withValues(alpha: 0.6),
    );

    final textTheme = MeshTypography.textTheme(
      primaryColor: tokens.textPrimary,
      secondaryColor: tokens.textSecondary,
      locale: locale,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.background,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.background,
        foregroundColor: tokens.textPrimary,
        elevation: MeshElevation.none,
        scrolledUnderElevation: MeshElevation.low,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: MeshElevation.none,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: MeshRadius.borderLg,
          side: BorderSide(color: tokens.border),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceElevated,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: MeshSpacing.lg,
          vertical: MeshSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: MeshRadius.borderMd,
          borderSide: BorderSide(color: tokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: MeshRadius.borderMd,
          borderSide: BorderSide(color: tokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: MeshRadius.borderMd,
          borderSide: BorderSide(color: tokens.accent, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.surface,
        indicatorColor: tokens.accent.withValues(alpha: isDark ? 0.16 : 0.14),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 68,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: tokens.surfaceElevated,
        contentTextStyle: textTheme.bodyMedium,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: MeshRadius.borderMd,
          side: BorderSide(color: tokens.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(
            MeshSpacing.minTapTarget,
            MeshSpacing.minTapTarget,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: MeshRadius.borderMd,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(
            MeshSpacing.minTapTarget,
            MeshSpacing.minTapTarget,
          ),
          side: BorderSide(color: tokens.border),
          shape: const RoundedRectangleBorder(
            borderRadius: MeshRadius.borderMd,
          ),
        ),
      ),
    );
  }
}
