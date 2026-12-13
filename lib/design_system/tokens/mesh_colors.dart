import 'package:flutter/material.dart';

/// Core pure-monochrome color tokens for MeshTalk's tactile hardware aesthetic
/// (Obsidian / Chalk dark theme & Dieter Rams Light Gray / Jet Black light
/// theme — zero decorative colors, maximum contrast).
abstract final class MeshColors {
  // Dark-first obsidian monochrome surfaces
  static const Color obsidianBg = Color(0xFF0A0A0A);
  static const Color obsidianSurface = Color(0xFF141414);
  static const Color obsidianSurfaceElevated = Color(0xFF1E1E1E);
  static const Color obsidianBorder = Color(0xFF2C2C2C);

  // Light monochrome surfaces (warm tactile hardware gray + pure white + jet black)
  static const Color lightBg = Color(0xFFEBEBEB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFDFDFDF);
  static const Color lightBorder = Color(0xFFC6C6C6);

  // Pure monochrome high-contrast accents (kept constant names for API stability)
  static const Color electricCyan = Color(0xFFFFFFFF);
  static const Color electricCyanDark = Color(0xFF111111);
  static const Color electricBlue = Color(0xFFB8B8B8);
  static const Color electricBlueDark = Color(0xFF525252);

  // Monochrome semantic tonal states (differentiated by icon + luminance + border)
  static const Color warningAmber = Color(0xFFD4D4D4);
  static const Color warningAmberDark = Color(0xFF404040);
  static const Color successGreen = Color(0xFFFFFFFF);
  static const Color successGreenDark = Color(0xFF111111);
  static const Color dangerCrimson = Color(0xFFE5E5E5);
  static const Color dangerCrimsonDark = Color(0xFF1C1C1C);

  // Text colors (AAA contrast verified > 12:1 on primary)
  static const Color darkTextPrimary = Color(0xFFFAFAFA);
  static const Color darkTextSecondary = Color(0xFF8E8E8E);
  static const Color lightTextPrimary = Color(0xFF0D0D0D);
  static const Color lightTextSecondary = Color(0xFF595959);

  // Chat bubble backgrounds (inverted high-contrast outgoing vs matte incoming)
  static const Color darkOutgoingBubble = Color(0xFFF5F5F5);
  static const Color darkOutgoingInk = Color(0xFF0A0A0A);
  static const Color darkIncomingBubble = Color(0xFF171717);
  static const Color lightOutgoingBubble = Color(0xFF141414);
  static const Color lightOutgoingInk = Color(0xFFFFFFFF);
  static const Color lightIncomingBubble = Color(0xFFFFFFFF);
}

/// ThemeExtension exposing MeshTalk semantic monochrome tokens across light & dark themes.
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
    this.outgoingInk = MeshColors.darkOutgoingInk,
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
    outgoingInk: MeshColors.lightOutgoingInk,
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
  final Color outgoingInk;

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
    Color? outgoingInk,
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
      outgoingInk: outgoingInk ?? this.outgoingInk,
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
      outgoingInk: Color.lerp(outgoingInk, other.outgoingInk, t) ?? outgoingInk,
    );
  }
}
