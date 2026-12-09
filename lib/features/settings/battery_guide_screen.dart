import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';

/// OEM background battery-killer guide with Android settings deep links.
class BatteryGuideScreen extends ConsumerWidget {
  const BatteryGuideScreen({super.key});

  static const List<(String oem, String steps)> _oemGuides = <(String, String)>[
    (
      'Xiaomi / Redmi / POCO (MIUI / HyperOS)',
      '1. Settings > Apps > Manage Apps > MeshTalk > Enable Autostart.\n'
          '2. Battery Saver > select "No restrictions".\n'
          '3. Open Recents, long-press MeshTalk, and tap the Lock icon.',
    ),
    (
      'Samsung (One UI)',
      '1. Settings > Battery > Background usage limits > Never sleeping apps > Add MeshTalk.\n'
          '2. App Info > Battery > Unrestricted.',
    ),
    (
      'Oppo / Realme / OnePlus (ColorOS / OxygenOS)',
      '1. App Info > Battery usage > Enable "Allow background activity" and "Allow auto-launch".\n'
          '2. Disable "Pause app activity if unused".',
    ),
    (
      'Vivo / iQOO (Funtouch OS)',
      "1. Settings > Battery > Background power consumption management > MeshTalk > Don't restrict.\n"
          '2. iManager > App manager > Autostart > Enable MeshTalk.',
    ),
    (
      'Huawei / Honor (EMUI / MagicOS)',
      '1. Settings > Battery > App launch > MeshTalk > Switch to Manage manually.\n'
          '2. Enable Auto-launch, Secondary launch, and Run in background.',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bridge = ref.watch(meshControllerProvider).deps.permissionBridge;
    final colors = MeshColorScheme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('OEM Battery Guide')),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
        children: [
          Text(
            'Why OEMs stop background mesh relaying',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: MeshSpacing.sm),
          Text(
            'Many Android manufacturers aggressively kill background services '
            'even when a persistent foreground notification is active. Exempt '
            'MeshTalk from battery restrictions so your phone can keep '
            'exchanging encrypted blobs in your pocket.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: MeshSpacing.lg),
          PrimaryButton(
            label: 'Open Android Battery Settings',
            icon: Icons.battery_charging_full_rounded,
            onPressed: () async {
              final opened = await bridge.openBatteryOptimizationSettings();
              if (!context.mounted) return;
              if (!opened) {
                MeshToast.show(
                  context,
                  message:
                      'Open Settings > Battery > Battery optimization manually.',
                  tone: MeshToastTone.warning,
                );
              }
            },
          ),
          const SizedBox(height: MeshSpacing.lg),
          for (final (oem, steps) in _oemGuides) ...[
            Card(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(oem, style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: MeshSpacing.xs),
                    Text(
                      steps,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: MeshSpacing.sm),
          ],
        ],
      ),
    );
  }
}
