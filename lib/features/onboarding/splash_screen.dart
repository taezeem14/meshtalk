import 'package:flutter/material.dart';
import 'package:meshtalk/design_system/design_system.dart';

/// Offline splash screen shown briefly while identity and local DB bootstrap.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(MeshSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MeshVisualizer(peerCount: 3, isActive: true, size: 120),
              const SizedBox(height: MeshSpacing.lg),
              Text('MeshTalk', style: textTheme.displaySmall),
              const SizedBox(height: MeshSpacing.xs),
              Text(
                'Offline E2EE Mesh Messenger',
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: MeshSpacing.xl),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: colors.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
