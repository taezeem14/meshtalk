import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:meshtalk/design_system/components/status_ticks.dart';
import 'package:meshtalk/design_system/tokens/mesh_colors.dart';
import 'package:meshtalk/design_system/tokens/mesh_radius.dart';
import 'package:meshtalk/design_system/tokens/mesh_spacing.dart';

/// Bidi-safe, RTL-aware chat message bubble with mesh delivery ticks and expiry badge.
class ChatBubble extends StatelessWidget {
  const ChatBubble({
    required this.body,
    required this.timestampLabel,
    required this.isOutgoing,
    this.status,
    this.expiryCountdownLabel,
    this.replyPreview,
    this.senderLabel,
    this.isUnknownSender = false,
    super.key,
  });

  final String body;
  final String timestampLabel;
  final bool isOutgoing;
  final DeliveryTickState? status;
  final String? expiryCountdownLabel;
  final String? replyPreview;
  final String? senderLabel;
  final bool isUnknownSender;

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final bubbleColor = isOutgoing
        ? colors.outgoingBubble
        : colors.incomingBubble;

    // Estimate paragraph direction per message so mixed English/Urdu renders cleanly.
    final isRtlText = intl.Bidi.detectRtlDirectionality(body);
    final bodyDirection = isRtlText ? TextDirection.rtl : TextDirection.ltr;

    final borderRadius = BorderRadiusDirectional.only(
      topStart: const Radius.circular(MeshRadius.lg),
      topEnd: const Radius.circular(MeshRadius.lg),
      bottomStart: Radius.circular(isOutgoing ? MeshRadius.lg : MeshRadius.xs),
      bottomEnd: Radius.circular(isOutgoing ? MeshRadius.xs : MeshRadius.lg),
    );

    final semanticsStatus = status != null ? ', ${status!.name}' : '';
    final semanticsRole = isOutgoing ? 'Sent message' : 'Received message';

    return Semantics(
      container: true,
      label: '$semanticsRole: $body, at $timestampLabel$semanticsStatus',
      child: Align(
        alignment: isOutgoing
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Container(
            margin: const EdgeInsetsDirectional.symmetric(
              vertical: MeshSpacing.xs,
            ),
            padding: const EdgeInsetsDirectional.fromSTEB(
              MeshSpacing.md,
              MeshSpacing.sm,
              MeshSpacing.md,
              MeshSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: borderRadius,
              border: Border.all(
                color: isUnknownSender
                    ? colors.warning.withValues(alpha: 0.7)
                    : colors.border.withValues(alpha: 0.6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (senderLabel != null) ...[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          senderLabel!,
                          style: textTheme.labelMedium?.copyWith(
                            color: isUnknownSender
                                ? colors.warning
                                : colors.accent,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isUnknownSender) ...[
                        const SizedBox(width: MeshSpacing.xs),
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 14,
                          color: colors.warning,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: MeshSpacing.xs),
                ],
                if (replyPreview != null) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsetsDirectional.only(
                      bottom: MeshSpacing.xs,
                    ),
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: MeshSpacing.sm,
                      vertical: MeshSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.background.withValues(alpha: 0.45),
                      borderRadius: MeshRadius.borderSm,
                      border: BorderDirectional(
                        start: BorderSide(color: colors.accent, width: 3),
                      ),
                    ),
                    child: Text(
                      replyPreview!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
                Directionality(
                  textDirection: bodyDirection,
                  child: Text(
                    body,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: MeshSpacing.xs),
                Wrap(
                  spacing: MeshSpacing.sm,
                  runSpacing: MeshSpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.end,
                  children: [
                    if (expiryCountdownLabel != null)
                      Text(
                        expiryCountdownLabel!,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.warning,
                        ),
                      ),
                    Text(
                      timestampLabel,
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    if (isOutgoing && status != null)
                      StatusTicks(state: status!, size: 15),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
