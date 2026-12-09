import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';

/// Read-only viewer for MeshTalk's bounded, automatically redacted diagnostic log.
class DeveloperLogScreen extends ConsumerStatefulWidget {
  const DeveloperLogScreen({super.key});

  @override
  ConsumerState<DeveloperLogScreen> createState() => _DeveloperLogScreenState();
}

class _DeveloperLogScreenState extends ConsumerState<DeveloperLogScreen> {
  @override
  Widget build(BuildContext context) {
    final logger = ref.watch(meshControllerProvider).deps.logger;
    final entries = logger.entries;
    final colors = MeshColorScheme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Developer Log (Redacted)'),
        actions: [
          IconButton(
            tooltip: 'Copy redacted log',
            onPressed: () {
              unawaited(
                Clipboard.setData(
                  ClipboardData(text: logger.exportFormatted()),
                ),
              );
              MeshToast.show(context, message: 'Redacted log copied');
            },
            icon: const Icon(Icons.copy_rounded),
          ),
          IconButton(
            tooltip: 'Clear log buffer',
            onPressed: () {
              logger.clear();
              setState(() {});
            },
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: entries.isEmpty
          ? const EmptyState(
              icon: Icons.terminal_rounded,
              title: 'Log buffer is empty',
              message:
                  'Diagnostic events appear here with private keys, passphrases, '
                  'and message plaintexts automatically redacted.',
            )
          : ListView.separated(
              padding: const EdgeInsetsDirectional.all(MeshSpacing.md),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, index) {
                final e = entries[entries.length - 1 - index];
                return Text(
                  e.toString(),
                  style: MeshTypography.mono(
                    color: colors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                );
              },
            ),
    );
  }
}
