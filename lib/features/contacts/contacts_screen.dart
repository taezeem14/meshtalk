import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';

/// Paired contacts list with verification badges and quick QR add CTA.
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
                        leading: CircleAvatar(
                          backgroundColor: colors.surfaceElevated,
                          foregroundColor: colors.accent,
                          child: Text(
                            c.displayName.isEmpty
                                ? '?'
                                : c.displayName.characters.first.toUpperCase(),
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                c.displayName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(
                              c.verified
                                  ? Icons.verified_user_rounded
                                  : Icons.gpp_maybe_outlined,
                              size: 18,
                              color: c.verified
                                  ? colors.success
                                  : colors.warning,
                            ),
                          ],
                        ),
                        subtitle: Text(
                          c.verified
                              ? 'Verified'
                              : 'Unverified — tap to verify',
                        ),
                        trailing: IconButton(
                          tooltip: 'Verify safety number',
                          onPressed: () =>
                              context.push('/contacts/${c.id}/verify'),
                          icon: const Icon(Icons.shield_outlined),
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
