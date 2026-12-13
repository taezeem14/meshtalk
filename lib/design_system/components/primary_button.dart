import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meshtalk/design_system/tokens/mesh_colors.dart';
import 'package:meshtalk/design_system/tokens/mesh_spacing.dart';

/// Monochrome tactile stadium-pill CTA button enforcing >= 48dp touch target,
/// haptics, loading spinner, and high-contrast destructive styling.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isDestructive = false,
    this.expand = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isDestructive;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDestructive ? colors.surfaceElevated : colors.accent;
    final foreground = isDestructive
        ? colors.textPrimary
        : (isDark ? MeshColors.obsidianBg : Colors.white);

    final button = FilledButton(
      onPressed: isLoading || onPressed == null
          ? null
          : () {
              unawaited(HapticFeedback.lightImpact());
              onPressed?.call();
            },
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        minimumSize: Size(
          expand ? double.infinity : MeshSpacing.minTapTarget,
          MeshSpacing.minTapTarget,
        ),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: MeshSpacing.lg,
          vertical: MeshSpacing.md,
        ),
        shape: StadiumBorder(
          side: isDestructive
              ? BorderSide(color: colors.accent, width: 1.5)
              : BorderSide.none,
        ),
      ),
      child: isLoading
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: foreground,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20),
                  const SizedBox(width: MeshSpacing.sm),
                ],
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
    );

    return Semantics(
      button: true,
      enabled: onPressed != null && !isLoading,
      label: isLoading ? '$label, loading' : label,
      child: button,
    );
  }
}
