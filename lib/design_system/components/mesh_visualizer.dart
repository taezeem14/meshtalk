import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:meshtalk/design_system/tokens/mesh_colors.dart';
import 'package:meshtalk/design_system/tokens/mesh_motion.dart';

/// Tactile dot-matrix hardware radar dial visualizer (reduce-motion safe).
///
/// Renders a 36-dot precision outer bezel with an animated scanning sweep,
/// matte recessed inner hardware disc, solid connected node orbits, and
/// optional hollow discovered-peer rings.
class MeshVisualizer extends StatefulWidget {
  const MeshVisualizer({
    required this.peerCount,
    required this.isActive,
    this.discoveredCount = 0,
    this.size = 200,
    super.key,
  });

  final int peerCount;
  final int discoveredCount;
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
      _controller.value = 0.25;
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
        ? 'Mesh radio active, ${widget.peerCount} peers connected'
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
                discoveredCount: widget.discoveredCount,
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
    required this.discoveredCount,
    required this.isActive,
    required this.colors,
  });

  final double progress;
  final int peerCount;
  final int discoveredCount;
  final bool isActive;
  final MeshColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = math.min(size.width, size.height) * 0.47;
    final dialRadius = outerRadius * 0.84;

    // 1. Tactile 36-dot outer bezel ring (hardware dial motif)
    const dotCount = 36;
    final sweepIndex = (progress * dotCount) % dotCount;
    for (var i = 0; i < dotCount; i++) {
      final angle = (2 * math.pi * i / dotCount) - math.pi / 2;
      final dotPos = Offset(
        center.dx + outerRadius * math.cos(angle),
        center.dy + outerRadius * math.sin(angle),
      );
      var dist = (sweepIndex - i) % dotCount;
      if (dist < 0) dist += dotCount;
      final highlight = isActive && dist < 8 ? (1.0 - dist / 8.0) : 0.0;
      final dotAlpha = isActive ? (0.22 + 0.78 * highlight) : 0.18;
      final dotRadius = 2.0 + (highlight * 1.1);
      final dotPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = colors.accent.withValues(alpha: dotAlpha);
      canvas.drawCircle(dotPos, dotRadius, dotPaint);
    }

    // 2. Matte recessed hardware inner dial disc + crisp bezel hairline
    final discFill = Paint()
      ..style = PaintingStyle.fill
      ..color = colors.surfaceElevated;
    final discBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = colors.border;
    canvas
      ..drawCircle(center, dialRadius, discFill)
      ..drawCircle(center, dialRadius, discBorder);

    // 3. Concentric inner range rings
    final innerRingPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = colors.border.withValues(alpha: 0.75);
    canvas
      ..drawCircle(center, dialRadius * 0.42, innerRingPaint)
      ..drawCircle(center, dialRadius * 0.72, innerRingPaint);

    // 4. Subtle monochrome radar pulse wave
    if (isActive) {
      final pulseRadius = dialRadius * (0.18 + 0.80 * progress);
      final pulseAlpha = (1.0 - progress).clamp(0.0, 1.0) * 0.45;
      final pulsePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = colors.accent.withValues(alpha: pulseAlpha);
      canvas.drawCircle(center, pulseRadius, pulsePaint);
    }

    // 5. Discovered-but-not-yet-connected hollow orbital markers
    final pendingVisible = (discoveredCount - peerCount).clamp(0, 6);
    if (pendingVisible > 0) {
      final pendingPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = colors.textSecondary;
      for (var i = 0; i < pendingVisible; i++) {
        final angle = (2 * math.pi * i / pendingVisible) + math.pi / 4;
        final pos = Offset(
          center.dx + dialRadius * 0.72 * math.cos(angle),
          center.dy + dialRadius * 0.72 * math.sin(angle),
        );
        canvas.drawCircle(pos, 4.5, pendingPaint);
      }
    }

    // 6. Connected peer nodes (solid high-contrast dots + hairline spokes)
    final visiblePeers = peerCount.clamp(0, 8);
    final linkPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = colors.accent.withValues(alpha: 0.55);
    final peerPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = colors.accent;

    for (var i = 0; i < visiblePeers; i++) {
      final angle = (2 * math.pi * i / visiblePeers) - math.pi / 2;
      final orbit = dialRadius * (i.isEven ? 0.52 : 0.76);
      final pos = Offset(
        center.dx + orbit * math.cos(angle),
        center.dy + orbit * math.sin(angle),
      );
      canvas
        ..drawLine(center, pos, linkPaint)
        ..drawCircle(pos, 5.5, peerPaint);
    }

    // 7. Hardware center hub indicator
    final hubRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = colors.accent.withValues(alpha: isActive ? 0.5 : 0.25);
    final hubCore = Paint()
      ..style = PaintingStyle.fill
      ..color = isActive ? colors.accent : colors.textSecondary;

    canvas
      ..drawCircle(center, 12, hubRing)
      ..drawCircle(center, 5.5, hubCore);
  }

  @override
  bool shouldRepaint(covariant _MeshVisualizerPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.peerCount != peerCount ||
        oldDelegate.discoveredCount != discoveredCount ||
        oldDelegate.isActive != isActive ||
        oldDelegate.colors != colors;
  }
}
