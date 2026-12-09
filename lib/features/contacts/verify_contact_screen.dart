import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';

/// Contact safety number verification and per-contact receipt privacy toggle.
class VerifyContactScreen extends ConsumerWidget {
  const VerifyContactScreen({required this.contactId, super.key});

  final String contactId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(meshControllerProvider);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final contact = controller.state.contacts
            .where((c) => c.id == contactId)
            .firstOrNull;
        if (contact == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Verify Contact')),
            body: const EmptyState(
              icon: Icons.person_off_outlined,
              title: 'Contact not found',
              message: 'This contact may have been removed.',
            ),
          );
        }

        final safetyNumber = controller.safetyNumberFor(contact);
        final textTheme = Theme.of(context).textTheme;

        return Scaffold(
          appBar: AppBar(title: Text('Verify ${contact.displayName}')),
          body: ListView(
            padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
            children: [
              Text(
                'Compare these 60 digits with ${contact.displayName} in person '
                'to confirm no one substituted your public keys.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: MeshSpacing.lg),
              SafetyNumberView(
                safetyNumber: safetyNumber,
                isVerified: contact.verified,
                onCopy: () {
                  unawaited(
                    Clipboard.setData(ClipboardData(text: safetyNumber)),
                  );
                  MeshToast.show(context, message: 'Safety number copied');
                },
                onToggleVerified: () => unawaited(
                  controller.setContactVerified(
                    contact.id,
                    verified: !contact.verified,
                  ),
                ),
              ),
              const SizedBox(height: MeshSpacing.lg),
              Card(
                child: SwitchListTile(
                  title: const Text('Send delivery receipts'),
                  subtitle: const Text(
                    'Disable to reduce return-packet metadata visible to relays.',
                  ),
                  value: contact.receiptsEnabled,
                  onChanged: (enabled) => unawaited(
                    controller.setContactReceiptsEnabled(
                      contact.id,
                      enabled: enabled,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: MeshSpacing.lg),
              PrimaryButton(
                label: 'Open Encrypted Chat',
                icon: Icons.chat_bubble_outline_rounded,
                onPressed: () => context.go('/chats/${contact.id}'),
              ),
            ],
          ),
        );
      },
    );
  }
}
