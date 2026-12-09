import 'package:flutter/material.dart';
import 'package:meshtalk/design_system/components/chat_bubble.dart';
import 'package:meshtalk/design_system/components/empty_state.dart';
import 'package:meshtalk/design_system/components/mesh_toast.dart';
import 'package:meshtalk/design_system/components/mesh_visualizer.dart';
import 'package:meshtalk/design_system/components/peer_chip.dart';
import 'package:meshtalk/design_system/components/primary_button.dart';
import 'package:meshtalk/design_system/components/safety_number_view.dart';
import 'package:meshtalk/design_system/components/skeleton_loader.dart';
import 'package:meshtalk/design_system/components/status_ticks.dart';
import 'package:meshtalk/design_system/tokens/mesh_colors.dart';
import 'package:meshtalk/design_system/tokens/mesh_spacing.dart';

/// Interactive Design System Gallery showcasing MeshTalk tokens and components.
class DesignSystemGalleryScreen extends StatefulWidget {
  const DesignSystemGalleryScreen({
    this.onToggleThemeMode,
    this.onToggleLocale,
    this.currentThemeMode = ThemeMode.dark,
    this.currentLocale = const Locale('en'),
    super.key,
  });

  final VoidCallback? onToggleThemeMode;
  final VoidCallback? onToggleLocale;
  final ThemeMode currentThemeMode;
  final Locale currentLocale;

  @override
  State<DesignSystemGalleryScreen> createState() =>
      _DesignSystemGalleryScreenState();
}

class _DesignSystemGalleryScreenState extends State<DesignSystemGalleryScreen> {
  bool _verified = true;

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MeshTalk Design System'),
        actions: [
          if (widget.onToggleLocale != null)
            IconButton(
              tooltip: 'Switch language / RTL',
              onPressed: widget.onToggleLocale,
              icon: const Icon(Icons.translate_rounded),
            ),
          if (widget.onToggleThemeMode != null)
            IconButton(
              tooltip: 'Toggle light/dark theme',
              onPressed: widget.onToggleThemeMode,
              icon: Icon(
                widget.currentThemeMode == ThemeMode.dark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
        children: [
          Text('Mesh Visualizer', style: textTheme.titleLarge),
          const SizedBox(height: MeshSpacing.md),
          Center(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(MeshSpacing.lg),
                child: Column(
                  children: [
                    const MeshVisualizer(peerCount: 4, isActive: true),
                    const SizedBox(height: MeshSpacing.sm),
                    Text(
                      '4 peers nearby • Offline BLE/Wi-Fi Direct',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: MeshSpacing.xl),
          Text('Peer Chips', style: textTheme.titleLarge),
          const SizedBox(height: MeshSpacing.sm),
          Wrap(
            spacing: MeshSpacing.sm,
            runSpacing: MeshSpacing.sm,
            children: [
              PeerChip(
                label: 'Amina',
                subtitle: 'Direct • 1 hop',
                isConnected: true,
                isVerified: true,
                onTap: () => MeshToast.show(
                  context,
                  message: 'Connected to Amina over P2P_CLUSTER',
                  tone: MeshToastTone.success,
                ),
              ),
              const PeerChip(
                label: 'Relay #7F2A',
                subtitle: 'Discovered • syncing',
                isConnected: false,
              ),
            ],
          ),
          const SizedBox(height: MeshSpacing.xl),
          Text('Chat Bubbles & Delivery Ticks', style: textTheme.titleLarge),
          const SizedBox(height: MeshSpacing.sm),
          const ChatBubble(
            body: 'Assalam-o-Alaikum! Network is down here, using MeshTalk.',
            timestampLabel: '14:02',
            isOutgoing: false,
            senderLabel: 'Amina',
          ),
          const ChatBubble(
            body:
                'وعلیکم السلام! ہم سب خیریت سے ہیں — stay safe near Lal Chowk.',
            timestampLabel: '14:05',
            isOutgoing: true,
            status: DeliveryTickState.delivered,
            replyPreview: 'Assalam-o-Alaikum! Network is down here...',
          ),
          const ChatBubble(
            body: 'Queued for next nearby carrier phone.',
            timestampLabel: '14:09',
            isOutgoing: true,
            status: DeliveryTickState.queued,
            expiryCountdownLabel: '23h left',
          ),
          const SizedBox(height: MeshSpacing.md),
          const Wrap(
            spacing: MeshSpacing.md,
            runSpacing: MeshSpacing.sm,
            children: [
              StatusTicks(state: DeliveryTickState.queued, showLabel: true),
              StatusTicks(state: DeliveryTickState.relayed, showLabel: true),
              StatusTicks(state: DeliveryTickState.delivered, showLabel: true),
              StatusTicks(state: DeliveryTickState.expired, showLabel: true),
              StatusTicks(state: DeliveryTickState.failed, showLabel: true),
            ],
          ),
          const SizedBox(height: MeshSpacing.xl),
          Text('Safety Number Verification', style: textTheme.titleLarge),
          const SizedBox(height: MeshSpacing.sm),
          SafetyNumberView(
            safetyNumber:
                '48291 10482 99310 55218 77341 62019 31415 92653 58979 32384 62643 38327',
            isVerified: _verified,
            onCopy: () => MeshToast.show(
              context,
              message: 'Safety number copied',
            ),
            onToggleVerified: () => setState(() => _verified = !_verified),
          ),
          const SizedBox(height: MeshSpacing.xl),
          Text('Buttons & Toasts', style: textTheme.titleLarge),
          const SizedBox(height: MeshSpacing.sm),
          PrimaryButton(
            label: 'Show Offline Warning Toast',
            icon: Icons.wifi_off_rounded,
            onPressed: () => MeshToast.show(
              context,
              message: 'No peers in range. Message stored for relay.',
              tone: MeshToastTone.warning,
            ),
          ),
          const SizedBox(height: MeshSpacing.sm),
          PrimaryButton(
            label: 'Panic Wipe Action Style',
            icon: Icons.delete_forever_rounded,
            isDestructive: true,
            onPressed: () => MeshToast.show(
              context,
              message: 'Preview only — no data deleted',
              tone: MeshToastTone.error,
            ),
          ),
          const SizedBox(height: MeshSpacing.xl),
          Text('Skeleton & Empty State', style: textTheme.titleLarge),
          const SizedBox(height: MeshSpacing.sm),
          Container(
            padding: const EdgeInsets.all(MeshSpacing.md),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonLoader(width: 180, height: 16),
                SizedBox(height: MeshSpacing.sm),
                SkeletonLoader(width: double.infinity, height: 14),
              ],
            ),
          ),
          const SizedBox(height: MeshSpacing.md),
          EmptyState(
            icon: Icons.hub_outlined,
            title: 'Waiting for nearby peers',
            message:
                'Messages hop automatically when another MeshTalk phone passes within Bluetooth or Wi-Fi Direct range.',
            actionLabel: 'Scan QR Contact',
            onAction: () => MeshToast.show(
              context,
              message: 'QR pairing ships in Phase 2 & 4',
            ),
          ),
        ],
      ),
    );
  }
}
