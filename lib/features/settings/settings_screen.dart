import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';
import 'package:meshtalk/l10n/generated/app_localizations.dart';

/// Settings screen covering identity, routing defaults, language/RTL, theme,
/// battery optimization guide, security center, and developer redacted log.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(meshControllerProvider);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final settings = state.settings;
        final colors = MeshColorScheme.of(context);
        final l10n = AppLocalizations.of(context);

        return Scaffold(
          appBar: AppBar(title: Text(l10n?.settingsTitle ?? 'Settings')),
          body: ListView(
            padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
            children: [
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.person_outline, color: colors.accent),
                      title: const Text('Display Name'),
                      subtitle: Text(
                        state.identity?.displayName ?? settings.displayName,
                      ),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: () => _editDisplayName(context, controller),
                    ),
                    const Divider(),
                    ListTile(
                      leading: Icon(
                        Icons.timer_outlined,
                        color: colors.accent,
                      ),
                      title: const Text('Default Message Expiry'),
                      subtitle: Text('${settings.defaultExpiryHours} hours'),
                      trailing: DropdownButton<int>(
                        value: settings.defaultExpiryHours,
                        underline: const SizedBox.shrink(),
                        items: const <DropdownMenuItem<int>>[
                          DropdownMenuItem(value: 6, child: Text('6h')),
                          DropdownMenuItem(value: 12, child: Text('12h')),
                          DropdownMenuItem(value: 24, child: Text('24h')),
                          DropdownMenuItem(value: 48, child: Text('48h')),
                          DropdownMenuItem(value: 72, child: Text('72h')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            unawaited(
                              controller.updateSettings(
                                settings.copyWith(defaultExpiryHours: v),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: Icon(Icons.route_outlined, color: colors.accent),
                      title: const Text('Max Hop Limit'),
                      subtitle: Text('${settings.defaultHopLimit} hops'),
                      trailing: DropdownButton<int>(
                        value: settings.defaultHopLimit,
                        underline: const SizedBox.shrink(),
                        items: const <DropdownMenuItem<int>>[
                          DropdownMenuItem(value: 4, child: Text('4')),
                          DropdownMenuItem(value: 6, child: Text('6')),
                          DropdownMenuItem(value: 8, child: Text('8')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            unawaited(
                              controller.updateSettings(
                                settings.copyWith(defaultHopLimit: v),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      secondary: Icon(
                        Icons.done_all_rounded,
                        color: colors.accent,
                      ),
                      title: const Text('Send Delivery Receipts by Default'),
                      subtitle: const Text('Can also be toggled per contact.'),
                      value: settings.receiptsEnabledByDefault,
                      onChanged: (v) => unawaited(
                        controller.updateSettings(
                          settings.copyWith(receiptsEnabledByDefault: v),
                        ),
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      secondary: Icon(
                        Icons.restart_alt_rounded,
                        color: colors.accent,
                      ),
                      title: const Text('Restart Mesh After Reboot'),
                      subtitle: const Text(
                        'Opt-in Android boot receiver for MeshForegroundService.',
                      ),
                      value: state.autoStartOnBoot,
                      onChanged: (v) => unawaited(
                        controller.setAutoStartOnBoot(enabled: v),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: MeshSpacing.md),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.translate_rounded,
                        color: colors.accent,
                      ),
                      title: Text(l10n?.settingsLanguage ?? 'Language'),
                      trailing: DropdownButton<String>(
                        value: settings.localeCode ?? 'en',
                        underline: const SizedBox.shrink(),
                        items: const <DropdownMenuItem<String>>[
                          DropdownMenuItem(value: 'en', child: Text('English')),
                          DropdownMenuItem(
                            value: 'ur',
                            child: Text('اردو (Urdu)'),
                          ),
                          DropdownMenuItem(
                            value: 'hi',
                            child: Text('हिन्दी (Hindi)'),
                          ),
                          DropdownMenuItem(
                            value: 'ar',
                            child: Text('العربية (Arabic)'),
                          ),
                        ],
                        onChanged: (code) {
                          if (code != null) {
                            unawaited(
                              controller.updateSettings(
                                settings.copyWith(localeCode: code),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: Icon(
                        state.themeMode == ThemeMode.dark
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                        color: colors.accent,
                      ),
                      title: Text(l10n?.settingsTheme ?? 'Theme'),
                      trailing: SegmentedButton<ThemeMode>(
                        segments: const <ButtonSegment<ThemeMode>>[
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Light'),
                          ),
                        ],
                        selected: <ThemeMode>{state.themeMode},
                        onSelectionChanged: (s) =>
                            controller.setThemeMode(s.first),
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: Icon(
                        Icons.power_settings_new_rounded,
                        color: colors.accent,
                      ),
                      title: const Text('Power Mode'),
                      subtitle: Text(settings.powerMode.name),
                      trailing: DropdownButton<PowerMode>(
                        value: settings.powerMode,
                        underline: const SizedBox.shrink(),
                        items: const <DropdownMenuItem<PowerMode>>[
                          DropdownMenuItem(
                            value: PowerMode.low,
                            child: Text('Low'),
                          ),
                          DropdownMenuItem(
                            value: PowerMode.balanced,
                            child: Text('Balanced'),
                          ),
                          DropdownMenuItem(
                            value: PowerMode.maxReach,
                            child: Text('Max reach'),
                          ),
                        ],
                        onChanged: (mode) {
                          if (mode != null) {
                            unawaited(
                              controller.updateSettings(
                                settings.copyWith(powerMode: mode),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: MeshSpacing.md),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      key: const Key('spray_and_wait_switch'),
                      secondary: Icon(
                        Icons.alt_route_rounded,
                        color: colors.accent,
                      ),
                      title: const Text('Binary Spray-and-Wait Routing'),
                      subtitle: const Text(
                        'Bounds relay copies to O(L) with Wait-phase direct '
                        'delivery to cut radio traffic in dense crowds.',
                      ),
                      value: settings.featureFlags.enableSprayAndWait,
                      onChanged: (enabled) => unawaited(
                        controller.updateSettings(
                          settings.copyWith(
                            featureFlags: settings.featureFlags.copyWith(
                              enableSprayAndWait: enabled,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      key: const Key('contact_history_switch'),
                      secondary: Icon(
                        Icons.timeline_rounded,
                        color: colors.accent,
                      ),
                      title: const Text('Local Contact-History Heuristic'),
                      subtitle: const Text(
                        'Biases tight sync bursts toward active carriers using '
                        'strictly local anonymous stats (never broadcast).',
                      ),
                      value: settings.featureFlags.enableContactHistoryRouting,
                      onChanged: (enabled) => unawaited(
                        controller.updateSettings(
                          settings.copyWith(
                            featureFlags: settings.featureFlags.copyWith(
                              enableContactHistoryRouting: enabled,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: MeshSpacing.md),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.shield_outlined,
                        color: colors.accent,
                      ),
                      title: Text(
                        l10n?.settingsSecurityTitle ?? 'Security & Panic Wipe',
                      ),
                      subtitle: const Text(
                        'Encrypted backup, app lock & emergency data destruction',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/settings/security'),
                    ),
                    const Divider(),
                    ListTile(
                      leading: Icon(
                        Icons.battery_alert_rounded,
                        color: colors.warning,
                      ),
                      title: const Text('Battery & OEM Background Guide'),
                      subtitle: const Text(
                        'Keep MeshTalk alive on Xiaomi, Samsung, Oppo, Vivo, Huawei',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/settings/battery'),
                    ),
                    const Divider(),
                    ListTile(
                      leading: Icon(
                        Icons.terminal_rounded,
                        color: colors.accent,
                      ),
                      title: const Text('Developer Redacted Log'),
                      subtitle: const Text(
                        'Local ring buffer (private keys & plaintexts redacted)',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/settings/developer'),
                    ),
                    const Divider(),
                    ListTile(
                      leading: Icon(
                        Icons.palette_outlined,
                        color: colors.accent,
                      ),
                      title: const Text('Design System Gallery'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/settings/gallery'),
                    ),
                    const Divider(),
                    ListTile(
                      leading: Icon(
                        Icons.info_outline_rounded,
                        color: colors.accent,
                      ),
                      title: const Text('About & Open Source Licenses'),
                      subtitle: const Text(
                        'MeshTalk v0.1.0 • MIT • Zero Telemetry',
                      ),
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: 'MeshTalk',
                        applicationVersion: '0.1.0',
                        applicationLegalese:
                            'MIT License • Unaudited pre-1.0 offline mesh messenger.',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _editDisplayName(
    BuildContext context,
    MeshAppController controller,
  ) async {
    final textCtrl = TextEditingController(
      text: controller.state.identity?.displayName ?? '',
    );
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Display Name'),
        content: TextField(
          controller: textCtrl,
          maxLength: 64,
          decoration: const InputDecoration(labelText: 'Local display name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(textCtrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (updated != null && updated.isNotEmpty) {
      await controller.updateSettings(
        controller.state.settings.copyWith(displayName: updated),
      );
    }
  }
}
