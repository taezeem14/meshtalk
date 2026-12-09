import 'package:flutter/widgets.dart';

/// Motion tokens with built-in reduce-motion accessibility support.
abstract final class MeshMotion {
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration normal = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 360);
  static const Duration pulse = Duration(milliseconds: 2400);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeInOutCubic;

  /// Returns [Duration.zero] when the user has enabled system reduce-motion.
  static Duration durationOf(BuildContext context, Duration base) {
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context);
    if (disableAnimations ?? false) {
      return Duration.zero;
    }
    return base;
  }

  /// Returns whether animations should be reduced/disabled.
  static bool reduceMotionOf(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }
}
