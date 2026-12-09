import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// In-person QR contact exchange screen (Show My QR + Scan / Paste Contact QR).
class AddContactQrScreen extends ConsumerStatefulWidget {
  const AddContactQrScreen({
    this.enableCameraScanner = true,
    super.key,
  });

  /// Disabled in headless widget tests where camera channels are absent.
  final bool enableCameraScanner;

  @override
  ConsumerState<AddContactQrScreen> createState() => _AddContactQrScreenState();
}

class _AddContactQrScreenState extends ConsumerState<AddContactQrScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _uriController = TextEditingController();
  bool _handlingScan = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _uriController.dispose();
    super.dispose();
  }

  Future<void> _importUri(String raw) async {
    if (_handlingScan) return;
    setState(() {
      _handlingScan = true;
      _error = null;
    });
    final controller = ref.read(meshControllerProvider);
    final res = await controller.addContactFromQrUri(raw);
    if (!mounted) return;
    switch (res) {
      case Ok(:final value):
        MeshToast.show(
          context,
          message: 'Added ${value.displayName}. Verify their safety number!',
          tone: MeshToastTone.success,
        );
        context.go('/contacts/${value.id}/verify');
      case Err(:final failure):
        setState(() {
          _handlingScan = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(meshControllerProvider);
    final myUri = controller.buildMyQrUri();
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pair Contact via QR'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const <Tab>[
            Tab(icon: Icon(Icons.qr_code_2_rounded), text: 'My QR'),
            Tab(icon: Icon(Icons.qr_code_scanner_rounded), text: 'Add / Scan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Show My QR
          ListView(
            padding: const EdgeInsetsDirectional.all(MeshSpacing.xl),
            children: [
              if (myUri == null)
                const EmptyState(
                  icon: Icons.key_off_rounded,
                  title: 'No identity yet',
                  message: 'Create a local identity first to generate your QR.',
                )
              else ...[
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(MeshSpacing.lg),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: MeshRadius.borderLg,
                      border: Border.all(color: colors.accent, width: 2),
                    ),
                    child: QrImageView(
                      data: myUri,
                      size: 220,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: MeshSpacing.lg),
                Text(
                  controller.state.identity?.displayName ?? '',
                  style: textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: MeshSpacing.xs),
                Text(
                  'Have your contact scan this QR in person, then compare '
                  'safety numbers.',
                  style: textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: MeshSpacing.lg),
                OutlinedButton.icon(
                  onPressed: () {
                    unawaited(Clipboard.setData(ClipboardData(text: myUri)));
                    MeshToast.show(context, message: 'Contact URI copied');
                  },
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('Copy Contact URI'),
                ),
              ],
            ],
          ),
          // Tab 2: Scan or Paste URI
          ListView(
            padding: const EdgeInsetsDirectional.all(MeshSpacing.lg),
            children: [
              if (widget.enableCameraScanner)
                ClipRRect(
                  borderRadius: MeshRadius.borderLg,
                  child: SizedBox(
                    height: 240,
                    child: MobileScanner(
                      onDetect: (capture) {
                        for (final barcode in capture.barcodes) {
                          final raw = barcode.rawValue;
                          if (raw != null && raw.startsWith('meshtalk://')) {
                            unawaited(_importUri(raw));
                            break;
                          }
                        }
                      },
                    ),
                  ),
                ),
              const SizedBox(height: MeshSpacing.lg),
              Text(
                'Or paste a MeshTalk contact URI',
                style: textTheme.titleSmall,
              ),
              const SizedBox(height: MeshSpacing.sm),
              TextField(
                key: const Key('qr_uri_input_field'),
                controller: _uriController,
                minLines: 2,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'meshtalk://v1/contact?ed=...&x=...&n=...',
                  errorText: _error,
                ),
              ),
              const SizedBox(height: MeshSpacing.md),
              PrimaryButton(
                key: const Key('qr_uri_add_button'),
                label: 'Add Contact',
                icon: Icons.person_add_alt_1_rounded,
                isLoading: _handlingScan,
                onPressed: () => _importUri(_uriController.text.trim()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
