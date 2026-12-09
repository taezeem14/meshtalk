import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meshtalk/design_system/tokens/mesh_colors.dart';
import 'package:meshtalk/design_system/tokens/mesh_radius.dart';
import 'package:meshtalk/design_system/tokens/mesh_spacing.dart';
import 'package:meshtalk/design_system/tokens/mesh_typography.dart';

/// Displays a 60-digit safety number in scannable 5-digit blocks (always LTR).
class SafetyNumberView extends StatelessWidget {
  const SafetyNumberView({
    required this.safetyNumber,
    required this.isVerified,
    this.onToggleVerified,
    this.onCopy,
    super.key,
  });

  /// 60-digit safety number (may contain spaces; normalized into 5-digit groups).
  final String safetyNumber;
  final bool isVerified;
  final VoidCallback? onToggleVerified;
  final VoidCallback? onCopy;

  List<String> _groups() {
    final digitsOnly = safetyNumber.replaceAll(RegExp(r'\s+'), '');
    final groups = <String>[];
    for (var i = 0; i < digitsOnly.length; i += 5) {
      final end = (i + 5).clamp(0, digitsOnly.length);
      groups.add(digitsOnly.substring(i, end));
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final groups = _groups();

    return Semantics(
      container: true,
      label:
          'Safety number, ${isVerified ? 'verified' : 'unverified'}: ${groups.join(' ')}',
      child: Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    isVerified
                        ? Icons.verified_user_rounded
                        : Icons.gpp_maybe_outlined,
                    color: isVerified ? colors.success : colors.warning,
                  ),
                  const SizedBox(width: MeshSpacing.sm),
                  Expanded(
                    child: Text(
                      isVerified ? 'Verified contact' : 'Not yet verified',
                      style: textTheme.titleSmall?.copyWith(
                        color: isVerified ? colors.success : colors.warning,
                      ),
                    ),
                  ),
                  if (onCopy != null)
                    IconButton(
                      tooltip: 'Copy safety number',
                      constraints: const BoxConstraints(
                        minWidth: MeshSpacing.minTapTarget,
                        minHeight: MeshSpacing.minTapTarget,
                      ),
                      onPressed: () {
                        unawaited(HapticFeedback.lightImpact());
                        onCopy?.call();
                      },
                      icon: const Icon(Icons.copy_rounded),
                    ),
                ],
              ),
              const SizedBox(height: MeshSpacing.md),
              // Digits MUST stay left-to-right even in Urdu/Arabic RTL layouts.
              Directionality(
                textDirection: TextDirection.ltr,
                child: Container(
                  padding: const EdgeInsets.all(MeshSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: MeshRadius.borderMd,
                    border: Border.all(color: colors.border),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceEvenly,
                    spacing: MeshSpacing.md,
                    runSpacing: MeshSpacing.sm,
                    children: [
                      for (final group in groups)
                        Text(
                          group,
                          style: MeshTypography.mono(color: colors.textPrimary),
                        ),
                    ],
                  ),
                ),
              ),
              if (onToggleVerified != null) ...[
                const SizedBox(height: MeshSpacing.md),
                OutlinedButton.icon(
                  onPressed: () {
                    unawaited(HapticFeedback.mediumImpact());
                    onToggleVerified?.call();
                  },
                  icon: Icon(
                    isVerified
                        ? Icons.remove_moderator_outlined
                        : Icons.verified_user_outlined,
                  ),
                  label: Text(
                    isVerified ? 'Mark as unverified' : 'Mark as verified',
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
