import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';
import 'package:meshtalk/l10n/generated/app_localizations.dart';

/// Security center: contact verification overview, Argon2id encrypted identity
/// backup export/restore, biometric/PIN app lock, and confirmed Panic Wipe.
class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  final TextEditingController _passphraseController = TextEditingController();
  final TextEditingController _restoreBlobController = TextEditingController();
  final TextEditingController _restorePassController = TextEditingController();
  bool _busy = false;
  String? _lastExportedBackupBase64;

  @override
  void dispose() {
    _passphraseController.dispose();
    _restoreBlobController.dispose();
    _restorePassController.dispose();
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
        setState(() => _lastExportedBackupBase64 = b64);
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

  Future<void> _restoreBackup() async {
    final rawB64 = _restoreBlobController.text.trim();
    final pass = _restorePassController.text;
    if (rawB64.isEmpty) {
      MeshToast.show(
        context,
        message: 'Paste an encrypted MeshTalk backup string first.',
        tone: MeshToastTone.error,
      );
      return;
    }

    final Uint8List bytes;
    try {
      bytes = base64Decode(rawB64);
    } on FormatException {
      MeshToast.show(
        context,
        message: 'Backup text is not valid Base64.',
        tone: MeshToastTone.error,
      );
      return;
    }

    setState(() => _busy = true);
    final controller = ref.read(meshControllerProvider);
    final res = await controller.restoreEncryptedIdentityBackup(
      bytes: bytes,
      passphrase: pass,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (res) {
      case Ok(:final value):
        _restoreBlobController.clear();
        _restorePassController.clear();
        MeshToast.show(
          context,
          message: 'Restored encrypted identity for ${value.displayName}.',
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
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final verifiedCount = state.contacts.where((c) => c.verified).length;
        final colors = MeshColorScheme.of(context);

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n?.securityTitle ?? 'Security & Privacy'),
          ),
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
                        key: const Key('backup_export_button'),
                        label: 'Export Encrypted Backup',
                        icon: Icons.key_rounded,
                        isLoading: _busy,
                        onPressed: _exportBackup,
                      ),
                      if (_lastExportedBackupBase64 != null) ...[
                        const SizedBox(height: MeshSpacing.sm),
                        SelectableText(
                          _lastExportedBackupBase64!,
                          key: const Key('backup_exported_blob_text'),
                          maxLines: 3,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.textSecondary),
                        ),
                      ],
                    ],
                  ),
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
                        l10n?.backupRestoreTitle ?? 'Restore Encrypted Backup',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: MeshSpacing.xs),
                      Text(
                        'Paste a previously exported Base64 MTBK backup blob '
                        'and its passphrase to restore your identity keys.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: MeshSpacing.md),
                      TextField(
                        key: const Key('backup_restore_blob_field'),
                        controller: _restoreBlobController,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Encrypted backup (Base64)',
                        ),
                      ),
                      const SizedBox(height: MeshSpacing.sm),
                      TextField(
                        key: const Key('backup_restore_passphrase_field'),
                        controller: _restorePassController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Backup passphrase',
                        ),
                      ),
                      const SizedBox(height: MeshSpacing.md),
                      PrimaryButton(
                        key: const Key('backup_restore_button'),
                        label:
                            l10n?.backupRestoreButton ??
                            'Restore Identity Backup',
                        icon: Icons.restore_rounded,
                        isLoading: _busy,
                        onPressed: _restoreBackup,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: MeshSpacing.md),
              Card(
                child: SwitchListTile(
                  key: const Key('app_lock_switch'),
                  secondary: Icon(
                    Icons.lock_outline_rounded,
                    color: colors.accent,
                  ),
                  title: const Text('Require App Lock'),
                  subtitle: const Text(
                    'Locks automatically in background and requires biometrics '
                    'or device PIN to unlock.',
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
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(color: colors.danger),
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
