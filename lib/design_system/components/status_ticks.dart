import 'package:flutter/material.dart';
import 'package:meshtalk/design_system/tokens/mesh_colors.dart';

/// Delivery lifecycle state shown on outgoing chat bubbles.
enum DeliveryTickState {
  queued,
  relayed,
  delivered,
  expired,
  failed,
}

/// Accessible delivery state indicator for mesh messages.
class StatusTicks extends StatelessWidget {
  const StatusTicks({
    required this.state,
    this.size = 16,
    this.showLabel = false,
    super.key,
  });

  final DeliveryTickState state;
  final double size;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final (IconData icon, Color color, String label) = switch (state) {
      DeliveryTickState.queued => (
        Icons.schedule_rounded,
        colors.warning,
        'Queued on device',
      ),
      DeliveryTickState.relayed => (
        Icons.done_rounded,
        colors.accent,
        'Relayed to mesh',
      ),
      DeliveryTickState.delivered => (
        Icons.done_all_rounded,
        colors.success,
        'Delivered with signed receipt',
      ),
      DeliveryTickState.expired => (
        Icons.timer_off_outlined,
        colors.warning,
        'Expired before delivery',
      ),
      DeliveryTickState.failed => (
        Icons.error_outline_rounded,
        colors.danger,
        'Failed to queue',
      ),
    };

    return Semantics(
      label: label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: size, color: color),
          if (showLabel) ...[
            const SizedBox(width: 4),
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: color),
            ),
          ],
        ],
      ),
    );
  }
}
