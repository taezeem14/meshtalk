import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';

/// Conversations list showing paired contacts, latest message preview & ticks.
class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(meshControllerProvider);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final colors = MeshColorScheme.of(context);
        final contacts = state.contacts;

        return Scaffold(
          appBar: AppBar(
            title: const Text('MeshTalk'),
            actions: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: MeshSpacing.md),
                child: Center(
                  child: PeerChip(
                    label: '${state.connectedPeerIds.length} nearby',
                    isConnected: state.connectedPeerIds.isNotEmpty,
                    onTap: () => context.go('/mesh'),
                  ),
                ),
              ),
            ],
          ),
          body: contacts.isEmpty
              ? EmptyState(
                  icon: Icons.forum_outlined,
                  title: 'No conversations yet',
                  message:
                      'Pair with a friend in person using QR codes to start '
                      'end-to-end encrypted offline messaging.',
                  actionLabel: 'Pair First Contact',
                  onAction: () => context.push('/contacts/add'),
                )
              : ListView.separated(
                  padding: const EdgeInsetsDirectional.all(MeshSpacing.md),
                  itemCount: contacts.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: MeshSpacing.xs),
                  itemBuilder: (context, index) {
                    final contact = contacts[index];
                    final msgs =
                        state.messagesByContact[contact.id] ??
                        const <MessageRecord>[];
                    final last = msgs.isEmpty ? null : msgs.last;
                    final timeStr = last == null
                        ? ''
                        : DateFormat.Hm().format(
                            DateTime.fromMillisecondsSinceEpoch(
                              last.createdAtEpochMs,
                            ),
                          );

                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: colors.surfaceElevated,
                          foregroundColor: colors.accent,
                          child: Text(
                            contact.displayName.isEmpty
                                ? '?'
                                : contact.displayName.characters.first
                                      .toUpperCase(),
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                contact.displayName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (timeStr.isNotEmpty)
                              Text(
                                timeStr,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                          ],
                        ),
                        subtitle: Row(
                          children: [
                            if (last != null && last.isOutgoing) ...[
                              StatusTicks(
                                state: _mapTick(last.status),
                                size: 14,
                              ),
                              const SizedBox(width: MeshSpacing.xs),
                            ],
                            Expanded(
                              child: Text(
                                last?.body ??
                                    'Tap to send an encrypted message',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        onTap: () => context.push('/chats/${contact.id}'),
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            tooltip: 'Add contact via QR',
            onPressed: () => context.push('/contacts/add'),
            child: const Icon(Icons.qr_code_scanner_rounded),
          ),
        );
      },
    );
  }

  static DeliveryTickState _mapTick(MessageDeliveryStatus status) =>
      switch (status) {
        MessageDeliveryStatus.queued => DeliveryTickState.queued,
        MessageDeliveryStatus.relayed => DeliveryTickState.relayed,
        MessageDeliveryStatus.delivered => DeliveryTickState.delivered,
        MessageDeliveryStatus.expired => DeliveryTickState.expired,
        MessageDeliveryStatus.failed => DeliveryTickState.failed,
      };
}
