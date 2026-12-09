import 'dart:collection';
import 'dart:math' as math;

import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/core/routing/relay_queue.dart';
import 'package:meta/meta.dart';

/// Immutable snapshot of a local, anonymous peer encounter record.
@immutable
final class PeerEncounterStats {
  const PeerEncounterStats({
    required this.peerId,
    required this.predictability,
    required this.lastEncounterEpochMs,
    required this.encounterCount,
    required this.successfulExchanges,
  });

  final String peerId;

  /// PRoPHET-inspired encounter utility in `[0.0, 1.0]`.
  final double predictability;

  final int lastEncounterEpochMs;
  final int encounterCount;
  final int successfulExchanges;
}

/// Privacy-preserving, strictly local contact-history routing heuristic
/// (`docs/ROUTING.md` §2.3, gated behind
/// `FeatureFlags.enableContactHistoryRouting`).
///
/// **Privacy invariant:** This heuristic NEVER broadcasts contact lists,
/// recipient tags, or encounter histories in `HELLO` or any wire frame. It
/// scores anonymous peer endpoints purely from local encounter frequency,
/// recency (exponential time aging), and successful sync exchanges so dense
/// meshes bias tight sync bursts toward active, well-connected carriers.
final class ContactHistoryRouter {
  ContactHistoryRouter({
    this.initialEncounterWeight = 0.45,
    this.agingFactorPerHour = 0.96,
    this.maxTrackedPeers = 512,
  }) : assert(
         initialEncounterWeight > 0 && initialEncounterWeight < 1,
         'initialEncounterWeight must be in (0, 1)',
       ),
       assert(
         agingFactorPerHour > 0 && agingFactorPerHour <= 1,
         'agingFactorPerHour must be in (0, 1]',
       ),
       assert(maxTrackedPeers >= 1, 'maxTrackedPeers must be >= 1');

  /// PRoPHET `P_init` weight applied on each fresh encounter.
  final double initialEncounterWeight;

  /// Hourly exponential aging constant `gamma` applied between encounters.
  final double agingFactorPerHour;

  /// Hard LRU memory cap on tracked anonymous peer records.
  final int maxTrackedPeers;

  final LinkedHashMap<String, PeerEncounterStats> _peers =
      LinkedHashMap<String, PeerEncounterStats>();

  int get trackedPeerCount => _peers.length;

  /// Records a peer encounter and updates its local predictability score:
  /// `P_new = P_aged + (1 - P_aged) * effectiveWeight`.
  PeerEncounterStats recordEncounter(
    String peerId, {
    required int nowEpochMs,
    int envelopesExchanged = 0,
  }) {
    final existing = _peers.remove(peerId);
    final aged = existing == null
        ? 0.0
        : _ageScore(
            existing.predictability,
            elapsedMs: nowEpochMs - existing.lastEncounterEpochMs,
          );
    final bonus = envelopesExchanged > 0
        ? (envelopesExchanged.clamp(0, 10) * 0.02)
        : 0.0;
    final effectiveWeight = (initialEncounterWeight + bonus).clamp(0.05, 0.85);
    final updatedScore = (aged + (1.0 - aged) * effectiveWeight).clamp(
      0.0,
      0.999,
    );

    final record = PeerEncounterStats(
      peerId: peerId,
      predictability: updatedScore,
      lastEncounterEpochMs: nowEpochMs,
      encounterCount: (existing?.encounterCount ?? 0) + 1,
      successfulExchanges:
          (existing?.successfulExchanges ?? 0) +
          (envelopesExchanged > 0 ? envelopesExchanged : 0),
    );
    _peers[peerId] = record;

    while (_peers.length > maxTrackedPeers) {
      _peers.remove(_peers.keys.first);
    }
    return record;
  }

  /// Returns the time-aged predictability score in `[0.0, 1.0]` for [peerId].
  double scoreForPeer(String peerId, {required int nowEpochMs}) {
    final existing = _peers[peerId];
    if (existing == null) {
      return 0;
    }
    return _ageScore(
      existing.predictability,
      elapsedMs: nowEpochMs - existing.lastEncounterEpochMs,
    );
  }

  /// Returns a snapshot of [peerId]'s raw stats, or `null` if never seen.
  PeerEncounterStats? statsForPeer(String peerId) => _peers[peerId];

  /// Ranks [peerIds] from highest to lowest aged encounter utility.
  List<String> rankPeers(
    Iterable<String> peerIds, {
    required int nowEpochMs,
  }) {
    final list = peerIds.toList(growable: false);
    final scores = <String, double>{
      for (final id in list) id: scoreForPeer(id, nowEpochMs: nowEpochMs),
    };
    list.sort((a, b) {
      final cmp = scores[b]!.compareTo(scores[a]!);
      if (cmp != 0) return cmp;
      return a.compareTo(b);
    });
    return list;
  }

  /// Orders and caps outbound [candidates] for [peerId] while strictly
  /// preserving MeshTalk's 3-tier priority invariant:
  /// `ownUndelivered > receipt > relay`.
  ///
  /// For higher-utility carriers (`score >= 0.5`), third-party relays prioritize
  /// fresher high-hop envelopes to maximize reach; for lower-utility carriers,
  /// relays prioritize soonest-expiring envelopes to rescue packets before TTL.
  List<StoredRelayEnvelope> selectOutboundBatch(
    List<StoredRelayEnvelope> candidates, {
    required String peerId,
    required int maxBatchSize,
    required int nowEpochMs,
  }) {
    if (maxBatchSize <= 0 || candidates.isEmpty) {
      return const <StoredRelayEnvelope>[];
    }

    final peerScore = scoreForPeer(peerId, nowEpochMs: nowEpochMs);
    final highUtilityPeer = peerScore >= 0.5;

    final ordered = candidates.toList(growable: false)
      ..sort((a, b) {
        final tierCmp = b.priority.level.compareTo(a.priority.level);
        if (tierCmp != 0) return tierCmp;

        if (a.priority == RelayPriority.relay) {
          if (highUtilityPeer) {
            final hopCmp = b.hopsLeft.compareTo(a.hopsLeft);
            if (hopCmp != 0) return hopCmp;
            return b.firstSeenAtEpochMs.compareTo(a.firstSeenAtEpochMs);
          } else {
            final expCmp = a.expiresAtEpochMs.compareTo(b.expiresAtEpochMs);
            if (expCmp != 0) return expCmp;
            return a.firstSeenAtEpochMs.compareTo(b.firstSeenAtEpochMs);
          }
        }
        return a.firstSeenAtEpochMs.compareTo(b.firstSeenAtEpochMs);
      });

    if (ordered.length <= maxBatchSize) {
      return ordered;
    }
    return ordered.sublist(0, maxBatchSize);
  }

  /// Clears all local encounter history (called on Panic Wipe).
  void clear() => _peers.clear();

  double _ageScore(double rawScore, {required int elapsedMs}) {
    if (elapsedMs <= 0) {
      return rawScore;
    }
    final elapsedHours = elapsedMs / Duration.millisecondsPerHour;
    return (rawScore * math.pow(agingFactorPerHour, elapsedHours)).clamp(
      0.0,
      1.0,
    );
  }
}
