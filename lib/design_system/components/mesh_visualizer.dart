import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:meshtalk/design_system/tokens/mesh_colors.dart';
import 'package:meshtalk/design_system/tokens/mesh_motion.dart';

/// Animated (and reduce-motion-safe) radar/mesh node visualizer.
class MeshVisualizer extends StatefulWidget {
  const MeshVisualizer({
    required this.peerCount,
    required this.isActive,
    this.size = 200,
    super.key,
  });

  final int peerCount;
  final bool isActive;
  final double size;

  @override
  State<MeshVisualizer> createState() => _MeshVisualizerState();
}

class _MeshVisualizerState extends State<MeshVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: MeshMotion.pulse,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant MeshVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final reduceMotion = MeshMotion.reduceMotionOf(context);
    if (widget.isActive && !reduceMotion) {
      if (!_controller.isAnimating) {
        unawaited(_controller.repeat());
      }
    } else {
      if (_controller.isAnimating) {
        _controller.stop();
      }
      _controller.value = 0.35;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = MeshColorScheme.of(context);
    final label = widget.isActive
        ? 'Mesh radio active, ${widget.peerCount} peers nearby'
        : 'Mesh radio paused';

    return Semantics(
      label: label,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _MeshVisualizerPainter(
                progress: _controller.value,
                peerCount: widget.peerCount,
                isActive: widget.isActive,
                colors: colors,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MeshVisualizerPainter extends CustomPainter {
  _MeshVisualizerPainter({
    required this.progress,
    required this.peerCount,
    required this.isActive,
    required this.colors,
  });

  final double progress;
  final int peerCount;
  final bool isActive;
  final MeshColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.min(size.width, size.height) * 0.45;

    final ringColor = isActive ? colors.accent : colors.warning;
    final staticRingPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = colors.border;

    // Concentric range rings
    for (final factor in const <double>[0.35, 0.68, 1]) {
      canvas.drawCircle(center, maxRadius * factor, staticRingPaint);
    }

    // Animated pulse wave
    if (isActive) {
      final pulseRadius = maxRadius * (0.2 + 0.8 * progress);
      final pulseAlpha = (1.0 - progress).clamp(0.0, 1.0) * 0.5;
      final pulsePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = ringColor.withValues(alpha: pulseAlpha);
      canvas.drawCircle(center, pulseRadius, pulsePaint);
    }

    // Peer nodes + links
    final visiblePeers = peerCount.clamp(0, 8);
    final linkPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = colors.accentSecondary.withValues(alpha: 0.65);

    final peerPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = colors.accent;

    for (var i = 0; i < visiblePeers; i++) {
      final angle = (2 * math.pi * i / visiblePeers) - math.pi / 2;
      final orbit = maxRadius * (i.isEven ? 0.68 : 0.86);
      final pos = Offset(
        center.dx + orbit * math.cos(angle),
        center.dy + orbit * math.sin(angle),
      );
      canvas
        ..drawLine(center, pos, linkPaint)
        ..drawCircle(pos, 6, peerPaint);
    }

    // Local node at center
    final coreGlowPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = ringColor.withValues(alpha: 0.22);
    final corePaint = Paint()
      ..style = PaintingStyle.fill
      ..color = ringColor;

    canvas
      ..drawCircle(center, 16, coreGlowPaint)
      ..drawCircle(center, 9, corePaint);
  }

  @override
  bool shouldRepaint(covariant _MeshVisualizerPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.peerCount != peerCount ||
        oldDelegate.isActive != isActive ||
        oldDelegate.colors != colors;
  }
}
