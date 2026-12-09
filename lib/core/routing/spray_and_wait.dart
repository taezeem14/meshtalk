import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meta/meta.dart';

/// Result of a Binary Spray-and-Wait copy split when handing an envelope off
/// to a neighbor peer.
@immutable
final class CopySplitResult {
  const CopySplitResult({
    required this.retainedCopies,
    required this.handedOffCopies,
  });

  /// Copies kept locally by the sender (`ceil(L / 2)`).
  final int retainedCopies;

  /// Copies conceptually transferred to the receiver (`floor(L / 2)`).
  final int handedOffCopies;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CopySplitResult &&
        other.retainedCopies == retainedCopies &&
        other.handedOffCopies == handedOffCopies;
  }

  @override
  int get hashCode => Object.hash(retainedCopies, handedOffCopies);

  @override
  String toString() =>
      'CopySplitResult(retained: $retainedCopies, handedOff: $handedOffCopies)';
}

/// Pure-Dart Binary Spray-and-Wait routing policy (`docs/ROUTING.md` §2.2).
///
/// Each newly originated message begins with a local copy budget `L` (default
/// [defaultInitialCopies] = 8). During the **Spray phase** (`copiesLeft > 1`),
/// handing an envelope to a peer splits the budget in half:
/// - Sender retains `ceil(L / 2)` copies.
/// - Receiver starts with `floor(L / 2)` copies (minimum 1).
///
/// Once a carrier reaches the **Wait phase** (`copiesLeft == 1`), it stops
/// forwarding to arbitrary relays and holds its last copy for direct delivery
/// (or until expiry), capping total network copies to `O(L)` instead of `O(N)`.
final class SprayAndWaitPolicy {
  const SprayAndWaitPolicy({
    this.initialCopies = defaultInitialCopies,
    this.alwaysRelayReceipts = true,
  }) : assert(
         initialCopies >= minCopies && initialCopies <= maxCopies,
         'initialCopies must be between $minCopies and $maxCopies',
       );

  /// Default initial copy budget for newly originated messages.
  static const int defaultInitialCopies = 8;

  /// Minimum valid copy count (Wait phase).
  static const int minCopies = 1;

  /// Hard upper bound on initial copy budget to avoid epidemic runaway.
  static const int maxCopies = 32;

  /// Initial copy budget assigned to newly authored outgoing messages.
  final int initialCopies;

  /// Whether compact delivery receipts bypass wait-phase suppression so
  /// senders receive delivery confirmation promptly.
  final bool alwaysRelayReceipts;

  /// Computes the binary split for [copiesLeft].
  ///
  /// For `copiesLeft <= 1`, returns `(retained: 1, handedOff: 0)` (Wait phase).
  /// For `copiesLeft > 1`, hands off `floor(L / 2)` and retains `ceil(L / 2)`.
  CopySplitResult binarySplit(int copiesLeft) {
    if (copiesLeft <= 1) {
      return const CopySplitResult(retainedCopies: 1, handedOffCopies: 0);
    }
    final handedOff = copiesLeft ~/ 2;
    final retained = copiesLeft - handedOff;
    return CopySplitResult(
      retainedCopies: retained,
      handedOffCopies: handedOff,
    );
  }

  /// Estimates the initial local copy budget assigned to a newly received
  /// third-party relay envelope based on its remaining [hopsLeft] and
  /// [maxHops].
  ///
  /// Because MeshTalk does not expose copy budgets on the wire (preventing
  /// untrusted relays from inflating or probing copy counts), each hop derives
  /// a strictly decreasing bounded local budget (`floor(L / 2^(hopsUsed))`,
  /// clamped to `[1, initialCopies]`).
  int initialCopiesForRelayedEnvelope({
    required int hopsLeft,
    required int maxHops,
  }) {
    final safeMax = maxHops < 1 ? 1 : maxHops;
    final clampedHops = hopsLeft.clamp(0, safeMax);
    final hopsUsed = (safeMax - clampedHops).clamp(1, 16);
    var budget = initialCopies;
    for (var i = 0; i < hopsUsed && budget > 1; i++) {
      budget = budget ~/ 2;
    }
    return budget < 1 ? 1 : budget;
  }

  /// Returns `true` if [envelope] may be transmitted to a generic relay peer
  /// during this sync session under Spray-and-Wait.
  ///
  /// - In Spray phase (`copiesLeft > 1`): allowed.
  /// - Delivery receipts when [alwaysRelayReceipts] is `true`: allowed so
  ///   delivery confirmations propagate reliably.
  /// - Own undelivered messages in Wait phase (`copiesLeft == 1`): allowed
  ///   when [allowWaitPhaseDirectDelivery] is `true` (so the originator can
  ///   still deliver directly to its recipient when they meet!).
  /// - Third-party relays in Wait phase (`copiesLeft == 1`): suppressed unless
  ///   [peerIsLikelyTarget] is explicitly `true`.
  bool shouldTransmit(
    StoredRelayEnvelope envelope, {
    bool peerIsLikelyTarget = false,
    bool allowWaitPhaseDirectDelivery = true,
  }) {
    if (envelope.copiesLeft > 1) {
      return true;
    }
    if (alwaysRelayReceipts && envelope.priority == RelayPriority.receipt) {
      return true;
    }
    if (peerIsLikelyTarget) {
      return true;
    }
    if (envelope.isOwnMessage && allowWaitPhaseDirectDelivery) {
      return true;
    }
    return false;
  }
}
