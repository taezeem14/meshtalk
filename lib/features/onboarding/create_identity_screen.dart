import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';

/// First-run local cryptographic identity creation (Ed25519 + X25519).
class CreateIdentityScreen extends ConsumerStatefulWidget {
  const CreateIdentityScreen({super.key});

  @override
  ConsumerState<CreateIdentityScreen> createState() =>
      _CreateIdentityScreenState();
}

class _CreateIdentityScreenState extends ConsumerState<CreateIdentityScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _creating = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _creating = true;
      _error = null;
    });
    final controller = ref.read(meshControllerProvider);
    final res = await controller.createIdentity(_nameController.text);
    if (!mounted) return;
    switch (res) {
      case Ok():
        context.go('/chats');
      case Err(:final failure):
        setState(() {
          _creating = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Create Device Identity')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.all(MeshSpacing.xl),
          children: [
            Icon(Icons.fingerprint_rounded, size: 56, color: colors.accent),
            const SizedBox(height: MeshSpacing.lg),
            Text(
              'Your identity lives only on this phone',
              style: textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: MeshSpacing.sm),
            Text(
              'MeshTalk generates an Ed25519 signing key and an X25519 '
              'encryption key stored in Android Keystore. No phone number, no '
              'email, no server account.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: MeshSpacing.xl),
            TextField(
              key: const Key('identity_display_name_field'),
              controller: _nameController,
              maxLength: 64,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Local display name',
                hintText: 'e.g. Amina, Tariq, Device-1',
                errorText: _error,
              ),
            ),
            const SizedBox(height: MeshSpacing.lg),
            PrimaryButton(
              key: const Key('create_identity_button'),
              label: 'Generate Keys & Enter Mesh',
              icon: Icons.vpn_key_rounded,
              isLoading: _creating,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
