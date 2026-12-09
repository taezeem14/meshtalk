import 'package:flutter/material.dart';
import 'package:meshtalk/design_system/tokens/mesh_colors.dart';
import 'package:meshtalk/design_system/tokens/mesh_spacing.dart';

/// Semantic tone for toast/snackbar feedback.
enum MeshToastTone {
  info,
  success,
  warning,
  error,
}

/// Helper for displaying consistent floating toast banners.
abstract final class MeshToast {
  static void show(
    BuildContext context, {
    required String message,
    MeshToastTone tone = MeshToastTone.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final colors = MeshColorScheme.of(context);
    final (IconData icon, Color accent) = switch (tone) {
      MeshToastTone.info => (Icons.info_outline_rounded, colors.accent),
      MeshToastTone.success => (
        Icons.check_circle_outline_rounded,
        colors.success,
      ),
      MeshToastTone.warning => (Icons.warning_amber_rounded, colors.warning),
      MeshToastTone.error => (Icons.error_outline_rounded, colors.danger),
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          content: Row(
            children: [
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: MeshSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
