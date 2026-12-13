import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:meshtalk/design_system/components/status_ticks.dart';
import 'package:meshtalk/design_system/tokens/mesh_colors.dart';
import 'package:meshtalk/design_system/tokens/mesh_radius.dart';
import 'package:meshtalk/design_system/tokens/mesh_spacing.dart';

/// Bidi-safe, RTL-aware high-contrast monochrome chat message bubble with
/// inverted outgoing styling, mesh delivery ticks, and expiry badge.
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
    final primaryInk = isOutgoing ? colors.outgoingInk : colors.textPrimary;
    final secondaryInk = isOutgoing
        ? colors.outgoingInk.withValues(alpha: 0.65)
        : colors.textSecondary;

    final isRtlText = intl.Bidi.detectRtlDirectionality(body);
    final bodyDirection = isRtlText ? TextDirection.rtl : TextDirection.ltr;

    final borderRadius = BorderRadiusDirectional.only(
      topStart: const Radius.circular(20),
      topEnd: const Radius.circular(20),
      bottomStart: Radius.circular(isOutgoing ? 20 : 6),
      bottomEnd: Radius.circular(isOutgoing ? 6 : 20),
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
              MeshSpacing.sm + 2,
              MeshSpacing.md,
              MeshSpacing.sm + 2,
            ),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: borderRadius,
              border: Border.all(
                color: isUnknownSender
                    ? colors.accent
                    : (isOutgoing ? Colors.transparent : colors.border),
                width: isUnknownSender ? 1.5 : 1,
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
                            color: primaryInk,
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isUnknownSender) ...[
                        const SizedBox(width: MeshSpacing.xs),
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 14,
                          color: primaryInk,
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
                      color: primaryInk.withValues(alpha: 0.08),
                      borderRadius: MeshRadius.borderSm,
                      border: BorderDirectional(
                        start: BorderSide(color: primaryInk, width: 2.5),
                      ),
                    ),
                    child: Text(
                      replyPreview!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(color: secondaryInk),
                    ),
                  ),
                ],
                Directionality(
                  textDirection: bodyDirection,
                  child: Text(
                    body,
                    style: textTheme.bodyMedium?.copyWith(color: primaryInk),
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
                          color: secondaryInk,
                        ),
                      ),
                    Text(
                      timestampLabel,
                      style: textTheme.labelSmall?.copyWith(
                        color: secondaryInk,
                      ),
                    ),
                    if (isOutgoing && status != null)
                      StatusTicks(
                        state: status!,
                        size: 15,
                        colorOverride: primaryInk,
                      ),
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
