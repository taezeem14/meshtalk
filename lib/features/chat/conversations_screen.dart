import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';

/// Monochrome Chats Inbox featuring tactile search pill, live node counter,
/// monogram avatars, verified badges, and delivery status ticks.
class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key});

  @override
  ConsumerState<ConversationsScreen> createState() =>
      _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(meshControllerProvider);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final colors = MeshColorScheme.of(context);
        final allContacts = state.contacts;
        final q = _query.trim().toLowerCase();
        final contacts = q.isEmpty
            ? allContacts
            : allContacts
                  .where((c) => c.displayName.toLowerCase().contains(q))
                  .toList(growable: false);

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('MeshTalk'),
                Text(
                  'OFFLINE · ${state.connectedPeerIds.length} NODES',
                  style: MeshTypography.mono(
                    fontSize: 10,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: MeshSpacing.sm),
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
          body: allContacts.isEmpty
              ? EmptyState(
                  icon: Icons.forum_outlined,
                  title: 'No conversations yet',
                  message:
                      'Pair with a friend in person using QR codes to start '
                      'end-to-end encrypted offline messaging.',
                  actionLabel: 'Pair First Contact',
                  onAction: () => context.push('/contacts/add'),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        MeshSpacing.lg,
                        MeshSpacing.sm,
                        MeshSpacing.lg,
                        MeshSpacing.sm,
                      ),
                      child: TextField(
                        key: const Key('conversations_search_field'),
                        controller: _searchController,
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: 'Search conversations…',
                          isDense: true,
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 20,
                          ),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                ),
                          border: const OutlineInputBorder(
                            borderRadius: MeshRadius.borderPill,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: MeshRadius.borderPill,
                            borderSide: BorderSide(color: colors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: MeshRadius.borderPill,
                            borderSide: BorderSide(
                              color: colors.accent,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: contacts.isEmpty
                          ? const EmptyState(
                              icon: Icons.search_off_rounded,
                              title: 'No matching chats',
                              message: 'Try a different contact name.',
                            )
                          : ListView.separated(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                MeshSpacing.lg,
                                MeshSpacing.xs,
                                MeshSpacing.lg,
                                MeshSpacing.xl,
                              ),
                              itemCount: contacts.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: MeshSpacing.sm),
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
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () =>
                                        context.push('/chats/${contact.id}'),
                                    child: Padding(
                                      padding: const EdgeInsetsDirectional.all(
                                        MeshSpacing.md,
                                      ),
                                      child: Row(
                                        children: [
                                          _MonochromeAvatar(
                                            name: contact.displayName,
                                            verified: contact.verified,
                                          ),
                                          const SizedBox(width: MeshSpacing.md),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        contact.displayName,
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .titleMedium
                                                            ?.copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                    if (timeStr.isNotEmpty)
                                                      Text(
                                                        timeStr,
                                                        style:
                                                            MeshTypography.mono(
                                                              fontSize: 11,
                                                              color: colors
                                                                  .textSecondary,
                                                            ),
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Row(
                                                  children: [
                                                    if (last != null &&
                                                        last.isOutgoing) ...[
                                                      StatusTicks(
                                                        state: _mapTick(
                                                          last.status,
                                                        ),
                                                        size: 14,
                                                      ),
                                                      const SizedBox(
                                                        width: MeshSpacing.xs,
                                                      ),
                                                    ],
                                                    Expanded(
                                                      child: Text(
                                                        last?.body ??
                                                            'Tap to send an encrypted message',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .bodySmall
                                                            ?.copyWith(
                                                              color: colors
                                                                  .textSecondary,
                                                            ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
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

class _MonochromeAvatar extends StatelessWidget {
  const _MonochromeAvatar({required this.name, required this.verified});

  final String name;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            shape: BoxShape.circle,
            border: Border.all(color: colors.border),
          ),
          child: Text(
            initial,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
        ),
        if (verified)
          PositionedDirectional(
            end: -2,
            bottom: -2,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: colors.accent,
                shape: BoxShape.circle,
                border: Border.all(color: colors.surface, width: 2),
              ),
              child: Icon(
                Icons.check_rounded,
                size: 11,
                color: colors.outgoingInk,
              ),
            ),
          ),
      ],
    );
  }
}
