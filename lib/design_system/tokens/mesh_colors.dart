import 'package:flutter/material.dart';

/// Core color tokens for MeshTalk's obsidian + electric cyan + amber palette.
abstract final class MeshColors {
  // Dark-first obsidian surfaces
  static const Color obsidianBg = Color(0xFF0A0D12);
  static const Color obsidianSurface = Color(0xFF121720);
  static const Color obsidianSurfaceElevated = Color(0xFF1A2230);
  static const Color obsidianBorder = Color(0xFF263244);

  // Light surfaces
  static const Color lightBg = Color(0xFFF6F8FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFEBF0F7);
  static const Color lightBorder = Color(0xFFCBD5E1);

  // Brand accents
  static const Color electricCyan = Color(0xFF00E5FF);
  static const Color electricCyanDark = Color(0xFF007A8C);
  static const Color electricBlue = Color(0xFF3B82F6);
  static const Color electricBlueDark = Color(0xFF1D4ED8);

  // Semantic statuses
  static const Color warningAmber = Color(0xFFFFB020);
  static const Color warningAmberDark = Color(0xFFB45309);
  static const Color successGreen = Color(0xFF22C55E);
  static const Color successGreenDark = Color(0xFF15803D);
  static const Color dangerCrimson = Color(0xFFEF4444);
  static const Color dangerCrimsonDark = Color(0xFFB91C1C);

  // Text colors (AA contrast verified)
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);

  // Chat bubble backgrounds
  static const Color darkOutgoingBubble = Color(0xFF0E3A4A);
  static const Color darkIncomingBubble = Color(0xFF18212F);
  static const Color lightOutgoingBubble = Color(0xFFD6F4FA);
  static const Color lightIncomingBubble = Color(0xFFE9EEF5);
}

/// ThemeExtension exposing MeshTalk semantic color tokens across light & dark themes.
@immutable
class MeshColorScheme extends ThemeExtension<MeshColorScheme> {
  const MeshColorScheme({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.accent,
    required this.accentSecondary,
    required this.warning,
    required this.success,
    required this.danger,
    required this.textPrimary,
    required this.textSecondary,
    required this.outgoingBubble,
    required this.incomingBubble,
  });

  static const MeshColorScheme dark = MeshColorScheme(
    background: MeshColors.obsidianBg,
    surface: MeshColors.obsidianSurface,
    surfaceElevated: MeshColors.obsidianSurfaceElevated,
    border: MeshColors.obsidianBorder,
    accent: MeshColors.electricCyan,
    accentSecondary: MeshColors.electricBlue,
    warning: MeshColors.warningAmber,
    success: MeshColors.successGreen,
    danger: MeshColors.dangerCrimson,
    textPrimary: MeshColors.darkTextPrimary,
    textSecondary: MeshColors.darkTextSecondary,
    outgoingBubble: MeshColors.darkOutgoingBubble,
    incomingBubble: MeshColors.darkIncomingBubble,
  );

  static const MeshColorScheme light = MeshColorScheme(
    background: MeshColors.lightBg,
    surface: MeshColors.lightSurface,
    surfaceElevated: MeshColors.lightSurfaceElevated,
    border: MeshColors.lightBorder,
    accent: MeshColors.electricCyanDark,
    accentSecondary: MeshColors.electricBlueDark,
    warning: MeshColors.warningAmberDark,
    success: MeshColors.successGreenDark,
    danger: MeshColors.dangerCrimsonDark,
    textPrimary: MeshColors.lightTextPrimary,
    textSecondary: MeshColors.lightTextSecondary,
    outgoingBubble: MeshColors.lightOutgoingBubble,
    incomingBubble: MeshColors.lightIncomingBubble,
  );

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color accent;
  final Color accentSecondary;
  final Color warning;
  final Color success;
  final Color danger;
  final Color textPrimary;
  final Color textSecondary;
  final Color outgoingBubble;
  final Color incomingBubble;

  static MeshColorScheme of(BuildContext context) {
    final ext = Theme.of(context).extension<MeshColorScheme>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  MeshColorScheme copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? accent,
    Color? accentSecondary,
    Color? warning,
    Color? success,
    Color? danger,
    Color? textPrimary,
    Color? textSecondary,
    Color? outgoingBubble,
    Color? incomingBubble,
  }) {
    return MeshColorScheme(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      accent: accent ?? this.accent,
      accentSecondary: accentSecondary ?? this.accentSecondary,
      warning: warning ?? this.warning,
      success: success ?? this.success,
      danger: danger ?? this.danger,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      outgoingBubble: outgoingBubble ?? this.outgoingBubble,
      incomingBubble: incomingBubble ?? this.incomingBubble,
    );
  }

  @override
  MeshColorScheme lerp(ThemeExtension<MeshColorScheme>? other, double t) {
    if (other is! MeshColorScheme) return this;
    return MeshColorScheme(
      background: Color.lerp(background, other.background, t) ?? background,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceElevated:
          Color.lerp(surfaceElevated, other.surfaceElevated, t) ??
          surfaceElevated,
      border: Color.lerp(border, other.border, t) ?? border,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accentSecondary:
          Color.lerp(accentSecondary, other.accentSecondary, t) ??
          accentSecondary,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      success: Color.lerp(success, other.success, t) ?? success,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      outgoingBubble:
          Color.lerp(outgoingBubble, other.outgoingBubble, t) ?? outgoingBubble,
      incomingBubble:
          Color.lerp(incomingBubble, other.incomingBubble, t) ?? incomingBubble,
    );
  }
}
