import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';
import 'package:meshtalk/l10n/generated/app_localizations.dart';

/// Live Mesh Status screen showing radar visualization, nearby peers, queue
/// size, relayed count, storage usage, and power mode controls.
class MeshStatusScreen extends ConsumerWidget {
  const MeshStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(meshControllerProvider);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final colors = MeshColorScheme.of(context);
        final textTheme = Theme.of(context).textTheme;
        final l10n = AppLocalizations.of(context);
        final isRunning = state.transportHealth == TransportHealth.running;
        final usedKb = (state.relayStorageBytes / 1024).toStringAsFixed(1);
        final capMb = (state.settings.relayStorageCapBytes / (1024 * 1024))
            .toStringAsFixed(0);

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n?.meshStatusTitle ?? 'Mesh Status'),
            actions: [
              IconButton(
                tooltip: 'Sync now',
                onPressed: () => unawaited(controller.syncNow()),
                icon: const Icon(Icons.sync_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
                  child: Column(
                    children: [
                      MeshVisualizer(
                        peerCount: state.connectedPeerIds.length,
                        isActive: isRunning,
                      ),
                      const SizedBox(height: MeshSpacing.md),
                      Text(
                        '${state.connectedPeerIds.length} peers connected',
                        style: textTheme.titleLarge,
                      ),
                      const SizedBox(height: MeshSpacing.xs),
                      Text(
                        'Radio health: ${state.transportHealth.name}',
                        style: textTheme.bodySmall?.copyWith(
                          color: isRunning ? colors.success : colors.warning,
                        ),
                      ),
                      const SizedBox(height: MeshSpacing.xs),
                      Text(
                        'Routing: '
                        '${state.settings.featureFlags.enableSprayAndWait ? 'Binary Spray-and-Wait' : 'Bounded Epidemic'}'
                        '${state.effectiveDutyCycle?.isForegroundBoosted == true ? ' · Foreground Boost' : ''}',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: MeshSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Queued blobs',
                      value: '${state.relayQueueCount}',
                      icon: Icons.inventory_2_outlined,
                    ),
                  ),
                  const SizedBox(width: MeshSpacing.sm),
                  Expanded(
                    child: _StatCard(
                      label: 'Relayed',
                      value: '${state.envelopesRelayed}',
                      icon: Icons.alt_route_rounded,
                    ),
                  ),
                  const SizedBox(width: MeshSpacing.sm),
                  Expanded(
                    child: _StatCard(
                      label: 'Storage',
                      value: '$usedKb KB / $capMb MB',
                      icon: Icons.storage_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: MeshSpacing.lg),
              Text(
                l10n?.meshPowerMode ?? 'Power Mode',
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: MeshSpacing.sm),
              SegmentedButton<PowerMode>(
                segments: <ButtonSegment<PowerMode>>[
                  ButtonSegment<PowerMode>(
                    value: PowerMode.low,
                    label: Text(l10n?.powerLow ?? 'Low'),
                    icon: const Icon(Icons.battery_saver_rounded),
                  ),
                  ButtonSegment<PowerMode>(
                    value: PowerMode.balanced,
                    label: Text(l10n?.powerBalanced ?? 'Balanced'),
                    icon: const Icon(Icons.balance_rounded),
                  ),
                  ButtonSegment<PowerMode>(
                    value: PowerMode.maxReach,
                    label: Text(l10n?.powerMax ?? 'Max'),
                    icon: const Icon(Icons.radar_rounded),
                  ),
                ],
                selected: <PowerMode>{state.settings.powerMode},
                onSelectionChanged: (selection) {
                  final next = selection.first;
                  unawaited(
                    controller.updateSettings(
                      state.settings.copyWith(powerMode: next),
                    ),
                  );
                },
              ),
              const SizedBox(height: MeshSpacing.lg),
              Text(
                l10n?.meshConnectedPeers ?? 'Connected Peers',
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: MeshSpacing.sm),
              if (state.connectedPeerIds.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsetsDirectional.all(MeshSpacing.lg),
                    child: Text(
                      'Scanning over Bluetooth LE & Wi-Fi Direct. Nearby '
                      'MeshTalk phones connect automatically.',
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: MeshSpacing.sm,
                  runSpacing: MeshSpacing.sm,
                  children: [
                    for (final peerId in state.connectedPeerIds)
                      PeerChip(
                        label: peerId,
                        subtitle: 'P2P_CLUSTER',
                        isConnected: true,
                      ),
                  ],
                ),
              const SizedBox(height: MeshSpacing.lg),
              OutlinedButton.icon(
                onPressed: () async {
                  final purged = await controller.runExpiryCleanup();
                  if (!context.mounted) return;
                  MeshToast.show(
                    context,
                    message: 'Purged $purged expired envelope(s).',
                  );
                },
                icon: const Icon(Icons.cleaning_services_outlined),
                label: const Text('Purge Expired Envelopes'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(MeshSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: colors.accent),
            const SizedBox(height: MeshSpacing.xs),
            Text(
              value,
              style: textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              label,
              style: textTheme.labelSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
