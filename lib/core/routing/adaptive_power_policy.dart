import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meta/meta.dart';

/// Recommended discovery duty cycle and effective radio [PowerMode].
@immutable
final class DiscoveryDutyCycle {
  const DiscoveryDutyCycle({
    required this.effectivePowerMode,
    required this.scanWindowMs,
    required this.idleWindowMs,
    required this.isForegroundBoosted,
  });

  final PowerMode effectivePowerMode;
  final int scanWindowMs;
  final int idleWindowMs;
  final bool isForegroundBoosted;

  /// Approximate radio active ratio in `(0.0, 1.0]`.
  double get dutyRatio {
    final total = scanWindowMs + idleWindowMs;
    if (total <= 0) return 1;
    return scanWindowMs / total;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DiscoveryDutyCycle &&
        other.effectivePowerMode == effectivePowerMode &&
        other.scanWindowMs == scanWindowMs &&
        other.idleWindowMs == idleWindowMs &&
        other.isForegroundBoosted == isForegroundBoosted;
  }

  @override
  int get hashCode => Object.hash(
    effectivePowerMode,
    scanWindowMs,
    idleWindowMs,
    isForegroundBoosted,
  );

  @override
  String toString() =>
      'DiscoveryDutyCycle(mode: ${effectivePowerMode.name}, '
      'scanMs: $scanWindowMs, idleMs: $idleWindowMs, '
      'boosted: $isForegroundBoosted)';
}

/// Pure-Dart adaptive discovery duty-cycle policy balancing battery life and
/// delivery latency across [PowerMode] settings, app foreground state, and
/// pending undelivered messages.
final class AdaptivePowerPolicy {
  const AdaptivePowerPolicy();

  static const int lowScanMs = 5000;
  static const int lowIdleMs = 55000;

  static const int balancedScanMs = 10000;
  static const int balancedIdleMs = 20000;

  static const int maxReachScanMs = 30000;
  static const int maxReachIdleMs = 0;

  /// Resolves the effective [DiscoveryDutyCycle] from user preference and live
  /// runtime context.
  ///
  /// - `PowerMode.low`: stays low in background; gently boosts to `balanced`
  ///   only while the app is open in the foreground with pending own messages
  ///   and zero connected peers.
  /// - `PowerMode.balanced`: runs `balanced` in background; boosts to
  ///   `maxReach` while foregrounded with pending own messages so fresh chats
  ///   connect rapidly.
  /// - `PowerMode.maxReach`: always runs continuous discovery.
  DiscoveryDutyCycle resolve({
    required PowerMode userPreference,
    required bool isAppForeground,
    required int pendingOwnMessages,
    required int connectedPeerCount,
  }) {
    final needsActiveSearch = pendingOwnMessages > 0 && connectedPeerCount == 0;

    switch (userPreference) {
      case PowerMode.low:
        if (isAppForeground && needsActiveSearch) {
          return const DiscoveryDutyCycle(
            effectivePowerMode: PowerMode.balanced,
            scanWindowMs: balancedScanMs,
            idleWindowMs: balancedIdleMs,
            isForegroundBoosted: true,
          );
        }
        return const DiscoveryDutyCycle(
          effectivePowerMode: PowerMode.low,
          scanWindowMs: lowScanMs,
          idleWindowMs: lowIdleMs,
          isForegroundBoosted: false,
        );

      case PowerMode.balanced:
        if (isAppForeground && (needsActiveSearch || pendingOwnMessages > 0)) {
          return const DiscoveryDutyCycle(
            effectivePowerMode: PowerMode.maxReach,
            scanWindowMs: maxReachScanMs,
            idleWindowMs: maxReachIdleMs,
            isForegroundBoosted: true,
          );
        }
        return const DiscoveryDutyCycle(
          effectivePowerMode: PowerMode.balanced,
          scanWindowMs: balancedScanMs,
          idleWindowMs: balancedIdleMs,
          isForegroundBoosted: false,
        );

      case PowerMode.maxReach:
        return const DiscoveryDutyCycle(
          effectivePowerMode: PowerMode.maxReach,
          scanWindowMs: maxReachScanMs,
          idleWindowMs: maxReachIdleMs,
          isForegroundBoosted: false,
        );
    }
  }
}
