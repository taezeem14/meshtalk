import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';

/// Monochrome encrypted 1:1 chat thread with inverted outgoing bubbles,
/// delivery ticks, quick mesh rescan banner, and pill composer.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({required this.contactId, super.key});

  final String contactId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _composer = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    if (text.isEmpty || _sending) return;
    if (utf8.encode(text).length > ProtocolConstants.maxPlaintextBytes - 200) {
      MeshToast.show(
        context,
        message: 'Message exceeds 1.8 KB v1 plaintext limit.',
        tone: MeshToastTone.warning,
      );
      return;
    }

    setState(() => _sending = true);
    final controller = ref.read(meshControllerProvider);
    final res = await controller.sendMessageToContact(
      contactId: widget.contactId,
      text: text,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    switch (res) {
      case Ok():
        _composer.clear();
      case Err(:final failure):
        MeshToast.show(
          context,
          message: failure.message,
          tone: MeshToastTone.error,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(meshControllerProvider);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final contact = state.contacts
            .where((c) => c.id == widget.contactId)
            .firstOrNull;
        final colors = MeshColorScheme.of(context);

        if (contact == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Chat')),
            body: const EmptyState(
              icon: Icons.person_off_outlined,
              title: 'Contact not found',
              message: 'This conversation is no longer available.',
            ),
          );
        }

        final messages =
            state.messagesByContact[contact.id] ?? const <MessageRecord>[];
        final nowMs = controller.deps.clock.nowEpochMs();

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(contact.displayName, overflow: TextOverflow.ellipsis),
                Text(
                  contact.verified
                      ? 'VERIFIED · E2EE MESH'
                      : 'UNVERIFIED · TAP SHIELD TO VERIFY',
                  style: MeshTypography.mono(
                    fontSize: 10,
                    color: contact.verified
                        ? colors.textPrimary
                        : colors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Verify safety number',
                onPressed: () => context.push('/contacts/${contact.id}/verify'),
                icon: Icon(
                  contact.verified
                      ? Icons.verified_user_rounded
                      : Icons.gpp_maybe_outlined,
                  color: contact.verified
                      ? colors.accent
                      : colors.textSecondary,
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              if (state.connectedPeerIds.isEmpty)
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(
                      top: BorderSide(color: colors.border),
                      bottom: BorderSide(color: colors.border),
                    ),
                  ),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: MeshSpacing.lg,
                    vertical: MeshSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 15,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(width: MeshSpacing.sm),
                      Expanded(
                        child: Text(
                          'No peers linked — messages queue locally until a '
                          'MeshTalk phone comes in range.',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: colors.textSecondary),
                        ),
                      ),
                      TextButton(
                        onPressed: () => unawaited(controller.syncNow()),
                        child: const Text('Scan'),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: messages.isEmpty
                    ? EmptyState(
                        icon: Icons.lock_outline_rounded,
                        title: 'End-to-end encrypted chat',
                        message:
                            'Messages sent to ${contact.displayName} are '
                            'sealed with libsodium and hop through nearby '
                            'devices until delivered.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsetsDirectional.all(
                          MeshSpacing.md,
                        ),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final m = messages[index];
                          final timeLabel = DateFormat.Hm().format(
                            DateTime.fromMillisecondsSinceEpoch(
                              m.createdAtEpochMs,
                            ),
                          );
                          final expiryLabel = _expiryBadge(m, nowMs);
                          return ChatBubble(
                            body: m.body,
                            timestampLabel: timeLabel,
                            isOutgoing: m.isOutgoing,
                            status: m.isOutgoing ? _mapTick(m.status) : null,
                            expiryCountdownLabel: expiryLabel,
                            isUnknownSender: !m.isOutgoing && !contact.verified,
                          );
                        },
                      ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    MeshSpacing.md,
                    MeshSpacing.sm,
                    MeshSpacing.md,
                    MeshSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(top: BorderSide(color: colors.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('chat_composer_field'),
                          controller: _composer,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: 'Encrypted offline message…',
                            isDense: true,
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
                      const SizedBox(width: MeshSpacing.sm),
                      SizedBox(
                        width: MeshSpacing.minTapTarget,
                        height: MeshSpacing.minTapTarget,
                        child: IconButton.filled(
                          key: const Key('chat_send_button'),
                          tooltip: 'Send encrypted message',
                          style: IconButton.styleFrom(
                            backgroundColor: colors.accent,
                            foregroundColor: colors.outgoingInk,
                          ),
                          onPressed: _sending ? null : _send,
                          icon: _sending
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colors.outgoingInk,
                                  ),
                                )
                              : const Icon(Icons.arrow_upward_rounded),
                        ),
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

  static String? _expiryBadge(MessageRecord m, int nowMs) {
    if (!m.isOutgoing || m.status == MessageDeliveryStatus.delivered) {
      return null;
    }
    final remainingMs = m.expiresAtEpochMs - nowMs;
    if (remainingMs <= 0) return 'Expired';
    final hours = remainingMs ~/ Duration.millisecondsPerHour;
    if (hours >= 1) return '${hours}h left';
    final mins = (remainingMs ~/ Duration.millisecondsPerMinute).clamp(1, 59);
    return '${mins}m left';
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
