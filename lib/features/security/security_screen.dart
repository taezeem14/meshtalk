import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';

/// Security center: contact verification overview, Argon2id encrypted identity
/// backup export/restore, app-lock preference, and confirmed Panic Wipe.
class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  final TextEditingController _passphraseController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _passphraseController.dispose();
    super.dispose();
  }

  Future<void> _exportBackup() async {
    final pass = _passphraseController.text;
    setState(() => _busy = true);
    final controller = ref.read(meshControllerProvider);
    final res = await controller.exportEncryptedIdentityBackup(pass);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (res) {
      case Ok(:final value):
        final b64 = base64Encode(value);
        unawaited(Clipboard.setData(ClipboardData(text: b64)));
        _passphraseController.clear();
        MeshToast.show(
          context,
          message:
              'Encrypted backup copied (${value.length}B, Argon2id + XChaCha20).',
          tone: MeshToastTone.success,
        );
      case Err(:final failure):
        MeshToast.show(
          context,
          message: failure.message,
          tone: MeshToastTone.error,
        );
    }
  }

  Future<void> _confirmPanicWipe() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Panic Wipe'),
        content: const Text(
          'This permanently deletes your Ed25519/X25519 private keys, all '
          'contacts, all messages, relay blobs, and logs from this phone. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_panic_wipe_button'),
            style: FilledButton.styleFrom(
              backgroundColor: MeshColorScheme.of(ctx).danger,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Wipe Everything'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final controller = ref.read(meshControllerProvider);
    await controller.panicWipe();
    if (!mounted) return;
    context.go('/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(meshControllerProvider);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final verifiedCount = state.contacts.where((c) => c.verified).length;
        final colors = MeshColorScheme.of(context);

        return Scaffold(
          appBar: AppBar(title: const Text('Security & Privacy')),
          body: ListView(
            padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
            children: [
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.verified_user_rounded,
                    color: colors.accent,
                  ),
                  title: const Text('Verified Contacts'),
                  subtitle: Text(
                    '$verifiedCount of ${state.contacts.length} contact(s) '
                    'verified via safety numbers.',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.go('/contacts'),
                ),
              ),
              const SizedBox(height: MeshSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Passphrase-Encrypted Identity Backup',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: MeshSpacing.xs),
                      Text(
                        'Encrypts your private identity keys locally with '
                        'Argon2id + XChaCha20-Poly1305. Use a strong passphrase '
                        '(>= 8 characters). Never stored on any server.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: MeshSpacing.md),
                      TextField(
                        key: const Key('backup_passphrase_field'),
                        controller: _passphraseController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Backup passphrase (>= 8 chars)',
                        ),
                      ),
                      const SizedBox(height: MeshSpacing.md),
                      PrimaryButton(
                        label: 'Export Encrypted Backup',
                        icon: Icons.key_rounded,
                        isLoading: _busy,
                        onPressed: _exportBackup,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: MeshSpacing.md),
              Card(
                child: SwitchListTile(
                  secondary: Icon(
                    Icons.lock_outline_rounded,
                    color: colors.accent,
                  ),
                  title: const Text('Require App Lock'),
                  subtitle: const Text(
                    'Biometric / device PIN lock enforced on launch (Phase 6).',
                  ),
                  value: state.settings.appLockEnabled,
                  onChanged: (enabled) => unawaited(
                    controller.updateSettings(
                      state.settings.copyWith(appLockEnabled: enabled),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: MeshSpacing.xl),
              Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Emergency Panic Wipe',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: colors.danger,
                            ),
                      ),
                      const SizedBox(height: MeshSpacing.xs),
                      Text(
                        'Immediately destroys private keys in Android Keystore, '
                        'wipes SQLite tables, and clears local logs.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: MeshSpacing.md),
                      PrimaryButton(
                        key: const Key('panic_wipe_trigger_button'),
                        label: 'Panic Wipe Device Data',
                        icon: Icons.delete_forever_rounded,
                        isDestructive: true,
                        onPressed: _confirmPanicWipe,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
