import 'package:flutter/material.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';
import 'package:meshtalk/l10n/generated/app_localizations.dart';

/// Full-screen biometric / device-PIN lock gate displayed whenever App Lock is
/// enabled and the session is currently locked.
class AppLockScreen extends StatefulWidget {
  const AppLockScreen({required this.controller, super.key});

  final MeshAppController controller;

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  bool _authenticating = false;

  Future<void> _unlock() async {
    if (_authenticating) return;
    setState(() => _authenticating = true);
    final l10n = AppLocalizations.of(context);
    final ok = await widget.controller.unlockApp(
      localizedReason:
          l10n?.appLockSubtitle ??
          'Authenticate to unlock your encrypted MeshTalk chats.',
    );
    if (!mounted) return;
    setState(() => _authenticating = false);
    if (!ok) {
      MeshToast.show(
        context,
        message:
            l10n?.appLockFailedToast ??
            'Authentication failed. Please try again.',
        tone: MeshToastTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(MeshSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  label: l10n?.appLockTitle ?? 'MeshTalk is Locked',
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.border),
                    ),
                    child: Icon(
                      Icons.lock_rounded,
                      size: 42,
                      color: colors.accent,
                    ),
                  ),
                ),
                const SizedBox(height: MeshSpacing.xl),
                Text(
                  l10n?.appLockTitle ?? 'MeshTalk is Locked',
                  style: textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: MeshSpacing.sm),
                Text(
                  l10n?.appLockSubtitle ??
                      'Authenticate with biometrics or your device PIN to '
                          'access your encrypted messages.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: MeshSpacing.xl),
                PrimaryButton(
                  key: const Key('app_lock_unlock_button'),
                  label: l10n?.appLockUnlockButton ?? 'Unlock MeshTalk',
                  icon: Icons.fingerprint_rounded,
                  isLoading: _authenticating,
                  onPressed: _unlock,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
