import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/l10n/generated/app_localizations.dart';

/// Honest first-run onboarding explaining store-and-forward mesh networking.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.all(MeshSpacing.xl),
          children: [
            const SizedBox(height: MeshSpacing.lg),
            const Center(
              child: MeshVisualizer(peerCount: 4, isActive: true, size: 160),
            ),
            const SizedBox(height: MeshSpacing.xl),
            Text(
              l10n?.onboardingWelcome ?? 'Welcome to MeshTalk',
              style: textTheme.displaySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: MeshSpacing.sm),
            Text(
              l10n?.onboardingSubtitle ??
                  'Message nearby family and friends with zero internet, zero '
                      'SIM, zero accounts, and zero servers.',
              style: textTheme.bodyLarge?.copyWith(color: colors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: MeshSpacing.xl),
            const _InfoCard(
              icon: Icons.hub_outlined,
              title: 'Store-and-forward mesh',
              body:
                  'Messages hop through nearby phones over Bluetooth LE and '
                  'Wi-Fi Direct. Delivery can take minutes or hours, and is '
                  'never guaranteed if no carriers pass by.',
            ),
            const SizedBox(height: MeshSpacing.md),
            const _InfoCard(
              icon: Icons.lock_outline_rounded,
              title: 'End-to-end encrypted',
              body:
                  'Relay phones carry opaque encrypted blobs using libsodium '
                  '(X25519 + XChaCha20-Poly1305 + Ed25519). Relays cannot read '
                  'your messages or learn who sent them.',
            ),
            const SizedBox(height: MeshSpacing.md),
            const _InfoCard(
              icon: Icons.qr_code_2_rounded,
              title: 'In-person QR pairing',
              body:
                  'There are no phone numbers or servers. Add contacts in '
                  'person by scanning QR codes and comparing safety numbers.',
            ),
            const SizedBox(height: MeshSpacing.xl),
            PrimaryButton(
              label: l10n?.onboardingContinue ?? 'Continue to Permissions',
              icon: Icons.arrow_forward_rounded,
              onPressed: () => context.go('/permissions'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.accent, size: 28),
            const SizedBox(width: MeshSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleMedium),
                  const SizedBox(height: MeshSpacing.xs),
                  Text(
                    body,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
