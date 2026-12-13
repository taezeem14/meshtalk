import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meshtalk/design_system/tokens/mesh_colors.dart';
import 'package:meshtalk/design_system/tokens/mesh_radius.dart';
import 'package:meshtalk/design_system/tokens/mesh_spacing.dart';

/// Compact monochrome peer pill with solid dot (connected) vs hollow ring
/// (discovered) link indicator.
class PeerChip extends StatelessWidget {
  const PeerChip({
    required this.label,
    required this.isConnected,
    this.subtitle,
    this.isVerified = false,
    this.onTap,
    super.key,
  });

  final String label;
  final bool isConnected;
  final String? subtitle;
  final bool isVerified;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: MeshSpacing.minTapTarget),
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: MeshSpacing.md,
          vertical: MeshSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: MeshRadius.borderPill,
          border: Border.all(
            color: isConnected ? colors.accent : colors.border,
            width: isConnected ? 1.2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: isConnected ? colors.accent : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isConnected ? colors.accent : colors.textSecondary,
                  width: 1.8,
                ),
              ),
            ),
            const SizedBox(width: MeshSpacing.sm),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          style: textTheme.labelLarge,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: MeshSpacing.xs),
                        Icon(
                          Icons.verified_user_rounded,
                          size: 14,
                          color: colors.accent,
                        ),
                      ],
                    ],
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final statusDesc = isConnected ? 'connected' : 'discovered';
    final verifiedDesc = isVerified ? ', verified' : '';

    return Semantics(
      button: onTap != null,
      label: 'Peer $label, $statusDesc$verifiedDesc',
      child: onTap != null
          ? InkWell(
              onTap: () {
                unawaited(HapticFeedback.selectionClick());
                onTap?.call();
              },
              borderRadius: MeshRadius.borderPill,
              child: content,
            )
          : content,
    );
  }
}
