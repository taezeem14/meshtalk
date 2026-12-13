import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';

/// Monochrome paired contacts list with verification pills and quick QR pair CTA.
class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(meshControllerProvider);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final contacts = controller.state.contacts;
        final colors = MeshColorScheme.of(context);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Contacts'),
            actions: [
              IconButton(
                tooltip: 'Add contact via QR',
                onPressed: () => context.push('/contacts/add'),
                icon: const Icon(Icons.qr_code_scanner_rounded),
              ),
            ],
          ),
          body: contacts.isEmpty
              ? EmptyState(
                  icon: Icons.people_outline_rounded,
                  title: 'No contacts yet',
                  message:
                      'Meet someone in person and scan their MeshTalk QR code '
                      'to exchange public keys privately.',
                  actionLabel: 'Add Contact via QR',
                  onAction: () => context.push('/contacts/add'),
                )
              : ListView.separated(
                  padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
                  itemCount: contacts.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: MeshSpacing.sm),
                  itemBuilder: (context, index) {
                    final c = contacts[index];
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsetsDirectional.symmetric(
                          horizontal: MeshSpacing.md,
                          vertical: MeshSpacing.xs,
                        ),
                        leading: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.surfaceElevated,
                            shape: BoxShape.circle,
                            border: Border.all(color: colors.border),
                          ),
                          child: Text(
                            c.displayName.isEmpty
                                ? '?'
                                : c.displayName.characters.first.toUpperCase(),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        title: Text(
                          c.displayName,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          c.verified
                              ? 'VERIFIED SAFETY NUMBER'
                              : 'UNVERIFIED — TAP SHIELD',
                          style: MeshTypography.mono(
                            fontSize: 10,
                            color: c.verified
                                ? colors.textPrimary
                                : colors.textSecondary,
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: 'Verify safety number',
                          onPressed: () =>
                              context.push('/contacts/${c.id}/verify'),
                          icon: Icon(
                            c.verified
                                ? Icons.verified_user_rounded
                                : Icons.shield_outlined,
                            color: c.verified
                                ? colors.accent
                                : colors.textSecondary,
                          ),
                        ),
                        onTap: () => context.push('/chats/${c.id}'),
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => context.push('/contacts/add'),
            icon: const Icon(Icons.qr_code_2_rounded),
            label: const Text('Pair QR'),
          ),
        );
      },
    );
  }
}
