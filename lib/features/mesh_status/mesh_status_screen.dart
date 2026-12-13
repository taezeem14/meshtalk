import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';
import 'package:meshtalk/l10n/generated/app_localizations.dart';

/// Monochrome tactile hardware Mesh Radar & Status screen showing the 36-dot
/// radar dial, connected & discovered peers, telemetry counters, and power mode.
class MeshStatusScreen extends ConsumerStatefulWidget {
  const MeshStatusScreen({super.key});

  @override
  ConsumerState<MeshStatusScreen> createState() => _MeshStatusScreenState();
}

class _MeshStatusScreenState extends ConsumerState<MeshStatusScreen> {
  bool _rescanning = false;

  Future<void> _rescan() async {
    if (_rescanning) return;
    setState(() => _rescanning = true);
    final controller = ref.read(meshControllerProvider);
    await controller.syncNow();
    if (!mounted) return;
    setState(() => _rescanning = false);
    MeshToast.show(
      context,
      message: 'Mesh radio refreshed & sync triggered.',
    );
  }

  @override
  Widget build(BuildContext context) {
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
        final connectedSet = state.connectedPeerIds.toSet();
        final discoveredOnly = state.discoveredPeers.entries
            .where((e) => !connectedSet.contains(e.key))
            .toList(growable: false);

        final healthBadge = switch (state.transportHealth) {
          TransportHealth.running => 'LIVE · P2P_CLUSTER',
          TransportHealth.starting => 'STARTING RADIO',
          TransportHealth.bluetoothOff => 'BLUETOOTH OFF',
          TransportHealth.permissionDenied => 'PERMISSIONS NEEDED',
          TransportHealth.playServicesMissing => 'PLAY SERVICES MISSING',
          TransportHealth.stopped => 'RADIO STOPPED',
          TransportHealth.error => 'RADIO ERROR',
        };

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n?.meshStatusTitle ?? 'Mesh Status'),
            actions: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: MeshSpacing.md),
                child: Center(
                  child: FilledButton.icon(
                    key: const Key('mesh_rescan_button'),
                    onPressed: _rescanning ? null : _rescan,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 36),
                    ),
                    icon: _rescanning
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.outgoingInk,
                            ),
                          )
                        : const Icon(Icons.radar_rounded, size: 16),
                    label: const Text('Scan'),
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(MeshSpacing.xl),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceElevated,
                          borderRadius: MeshRadius.borderPill,
                          border: Border.all(
                            color: isRunning ? colors.accent : colors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: isRunning
                                    ? colors.accent
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isRunning
                                      ? colors.accent
                                      : colors.textSecondary,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              healthBadge,
                              style: MeshTypography.mono(
                                fontSize: 11,
                                color: colors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: MeshSpacing.lg),
                      MeshVisualizer(
                        peerCount: state.connectedPeerIds.length,
                        discoveredCount: state.discoveredPeers.length,
                        isActive: isRunning,
                        size: 204,
                      ),
                      const SizedBox(height: MeshSpacing.lg),
                      Text(
                        '${state.connectedPeerIds.length} peers connected',
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: MeshSpacing.xs),
                      Text(
                        discoveredOnly.isEmpty
                            ? 'Radio health: ${state.transportHealth.name}'
                            : '${discoveredOnly.length} nearby node(s) connecting…',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: MeshSpacing.xs),
                      Text(
                        '${state.settings.featureFlags.enableSprayAndWait ? 'SPRAY-AND-WAIT' : 'EPIDEMIC'}'
                        '${state.effectiveDutyCycle?.isForegroundBoosted == true ? ' · FG BOOST' : ''}',
                        style: MeshTypography.mono(
                          fontSize: 11,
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
                      label: 'QUEUED',
                      value: '${state.relayQueueCount}',
                      icon: Icons.inventory_2_outlined,
                    ),
                  ),
                  const SizedBox(width: MeshSpacing.sm),
                  Expanded(
                    child: _StatCard(
                      label: 'RELAYED',
                      value: '${state.envelopesRelayed}',
                      icon: Icons.alt_route_rounded,
                    ),
                  ),
                  const SizedBox(width: MeshSpacing.sm),
                  Expanded(
                    child: _StatCard(
                      label: 'STORAGE',
                      value: '$usedKb KB / $capMb MB',
                      icon: Icons.storage_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: MeshSpacing.lg),
              Text(
                l10n?.meshPowerMode ?? 'Power Mode',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: MeshSpacing.sm),
              SegmentedButton<PowerMode>(
                segments: <ButtonSegment<PowerMode>>[
                  ButtonSegment<PowerMode>(
                    value: PowerMode.low,
                    label: Text(l10n?.powerLow ?? 'Low'),
                    icon: const Icon(Icons.battery_saver_rounded, size: 18),
                  ),
                  ButtonSegment<PowerMode>(
                    value: PowerMode.balanced,
                    label: Text(l10n?.powerBalanced ?? 'Balanced'),
                    icon: const Icon(Icons.tune_rounded, size: 18),
                  ),
                  ButtonSegment<PowerMode>(
                    value: PowerMode.maxReach,
                    label: Text(l10n?.powerMax ?? 'Max'),
                    icon: const Icon(Icons.radar_rounded, size: 18),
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
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: MeshSpacing.sm),
              if (state.connectedPeerIds.isEmpty && discoveredOnly.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Listening on Bluetooth LE & Wi-Fi Direct',
                          style: textTheme.titleSmall,
                        ),
                        const SizedBox(height: MeshSpacing.xs),
                        Text(
                          'Nearby MeshTalk phones link automatically with '
                          'collision-free tie-breaking. Keep Bluetooth ON (and '
                          'Location ON for Android 8–12).',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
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
                        label: state.discoveredPeers[peerId] ?? peerId,
                        subtitle: 'LINKED · P2P',
                        isConnected: true,
                      ),
                    for (final entry in discoveredOnly)
                      PeerChip(
                        label: entry.value ?? entry.key,
                        subtitle: 'CONNECTING…',
                        isConnected: false,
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
            Icon(icon, size: 17, color: colors.accent),
            const SizedBox(height: MeshSpacing.sm),
            Text(
              value,
              style: MeshTypography.mono(
                fontSize: 14,
                color: colors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                letterSpacing: 0.8,
                fontSize: 10,
                color: colors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
