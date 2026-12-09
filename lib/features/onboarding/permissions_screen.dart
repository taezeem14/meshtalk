import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';
import 'package:meshtalk/transport/android_permission_bridge.dart';

/// Friendly Android 8–16 runtime permissions walkthrough + Play Services check.
class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({super.key});

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen> {
  PermissionStatusSnapshot? _permStatus;
  PlayServicesStatus? _playServices;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkStatus());
  }

  Future<void> _checkStatus() async {
    setState(() => _loading = true);
    final bridge = ref.read(meshControllerProvider).deps.permissionBridge;
    final permRes = await bridge.checkPermissions();
    final gmsRes = await bridge.checkPlayServices();
    if (!mounted) return;
    setState(() {
      _permStatus = permRes.valueOrNull;
      _playServices = gmsRes.valueOrNull;
      _loading = false;
    });
  }

  Future<void> _requestPermissions() async {
    setState(() => _loading = true);
    final bridge = ref.read(meshControllerProvider).deps.permissionBridge;
    final res = await bridge.requestPermissions();
    if (!mounted) return;
    setState(() {
      _permStatus = res.valueOrNull;
      _loading = false;
    });
    if (res.valueOrNull?.granted ?? false) {
      MeshToast.show(
        context,
        message: 'Nearby mesh permissions granted!',
        tone: MeshToastTone.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final bridge = ref.read(meshControllerProvider).deps.permissionBridge;

    final permGranted = _permStatus?.granted ?? false;
    final hasPermDenied = _permStatus?.hasPermanentlyDenied ?? false;
    final gmsUnavailable =
        _playServices != null &&
        !_playServices!.available &&
        _playServices!.statusCode != -1;

    return Scaffold(
      appBar: AppBar(title: const Text('Permissions & Radio Setup')),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
        children: [
          Text(
            'Why MeshTalk asks for nearby permissions',
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: MeshSpacing.sm),
          Text(
            'MeshTalk has NO internet permission. It only uses Bluetooth LE '
            'and Wi-Fi Direct to discover and swap encrypted blobs with nearby '
            'phones.',
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: MeshSpacing.lg),
          if (gmsUnavailable) ...[
            Card(
              color: colors.surfaceElevated,
              child: Padding(
                padding: const EdgeInsetsDirectional.all(MeshSpacing.md),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: colors.warning),
                    const SizedBox(width: MeshSpacing.md),
                    Expanded(
                      child: Text(
                        'Google Play Services is unavailable '
                        '(${_playServices!.statusMessage}). Nearby Connections '
                        'requires Google Play Services in v1.',
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: MeshSpacing.md),
          ],
          const _RationaleTile(
            icon: Icons.bluetooth_searching_rounded,
            title: 'Bluetooth & Nearby Wi-Fi',
            subtitle:
                'Used solely to find nearby MeshTalk phones and transfer '
                'encrypted payloads — never for location tracking.',
          ),
          const SizedBox(height: MeshSpacing.sm),
          const _RationaleTile(
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            subtitle:
                'Keeps the mesh foreground service alive in the background and '
                'alerts you when a message arrives (without showing plaintext '
                'on the lock screen).',
          ),
          const SizedBox(height: MeshSpacing.xl),
          PrimaryButton(
            label: permGranted
                ? 'Permissions Granted'
                : 'Grant Nearby Permissions',
            icon: permGranted
                ? Icons.check_circle_outline_rounded
                : Icons.security_rounded,
            isLoading: _loading,
            onPressed: permGranted ? null : _requestPermissions,
          ),
          if (hasPermDenied) ...[
            const SizedBox(height: MeshSpacing.sm),
            OutlinedButton.icon(
              onPressed: bridge.openAppSettings,
              icon: const Icon(Icons.settings_outlined),
              label: const Text('Open Android App Settings'),
            ),
          ],
          const SizedBox(height: MeshSpacing.md),
          OutlinedButton(
            key: const Key('permissions_continue_button'),
            onPressed: () => context.go('/create-identity'),
            child: Text(
              permGranted
                  ? 'Continue to Identity Setup'
                  : 'Skip for now (offline setup)',
            ),
          ),
        ],
      ),
    );
  }
}

class _RationaleTile extends StatelessWidget {
  const _RationaleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: ListTile(
        leading: Icon(icon, color: colors.accent),
        title: Text(title, style: textTheme.titleSmall),
        subtitle: Text(
          subtitle,
          style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
        ),
      ),
    );
  }
}
