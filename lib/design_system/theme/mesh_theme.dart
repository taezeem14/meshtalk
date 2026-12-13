import 'package:flutter/material.dart';
import 'package:meshtalk/design_system/tokens/mesh_colors.dart';
import 'package:meshtalk/design_system/tokens/mesh_elevation.dart';
import 'package:meshtalk/design_system/tokens/mesh_radius.dart';
import 'package:meshtalk/design_system/tokens/mesh_spacing.dart';
import 'package:meshtalk/design_system/tokens/mesh_typography.dart';

/// Pure-monochrome tactile hardware Material 3 dark & light themes for MeshTalk.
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
    final onAccent = isDark ? MeshColors.obsidianBg : Colors.white;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.accent,
      onPrimary: onAccent,
      secondary: tokens.accentSecondary,
      onSecondary: onAccent,
      error: tokens.danger,
      onError: onAccent,
      surface: tokens.surface,
      onSurface: tokens.textPrimary,
      surfaceContainerHighest: tokens.surfaceElevated,
      outline: tokens.border,
      outlineVariant: tokens.border.withValues(alpha: 0.65),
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
        scrolledUnderElevation: MeshElevation.none,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: MeshElevation.none,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: tokens.border),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.border,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return onAccent;
          }
          return tokens.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.accent;
          }
          return tokens.surfaceElevated;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.accent;
          }
          return tokens.border;
        }),
        trackOutlineWidth: const WidgetStatePropertyAll<double>(1.5),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return tokens.accent;
            }
            return tokens.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return onAccent;
            }
            return tokens.textPrimary;
          }),
          side: WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: tokens.border),
          ),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceElevated,
        hintStyle: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        labelStyle: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: MeshSpacing.lg,
          vertical: MeshSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: tokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: tokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: tokens.accent, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: tokens.accent,
        indicatorShape: const StadiumBorder(),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: onAccent, size: 22);
          }
          return IconThemeData(color: tokens.textSecondary, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return textTheme.labelSmall?.copyWith(
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? tokens.textPrimary
                : tokens.textSecondary,
          );
        }),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 72,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tokens.accent,
        foregroundColor: onAccent,
        elevation: 0,
        shape: const StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: tokens.surfaceElevated,
        contentTextStyle: textTheme.bodyMedium,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: MeshRadius.borderPill,
          side: BorderSide(color: tokens.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.accent,
          foregroundColor: onAccent,
          minimumSize: const Size(
            MeshSpacing.minTapTarget,
            MeshSpacing.minTapTarget,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          minimumSize: const Size(
            MeshSpacing.minTapTarget,
            MeshSpacing.minTapTarget,
          ),
          side: BorderSide(color: tokens.border, width: 1.2),
          shape: const StadiumBorder(),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: tokens.border),
        ),
      ),
    );
  }
}
