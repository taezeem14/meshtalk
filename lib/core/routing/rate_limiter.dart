import 'dart:collection';

import 'package:meshtalk/core/utils/clock.dart';

/// Per-peer token-bucket rate limiter and misbehavior tracker backed by
/// [MeshClock].
///
/// Enforces independent frame-rate and byte-rate token buckets per peer ID,
/// tracks decaying integer misbehavior penalty scores, and temporarily blocks
/// peers whose score reaches [blockThreshold].
final class PeerRateLimiter {
  PeerRateLimiter({
    required MeshClock clock,
    this.capacity = defaultCapacity,
    this.refillPerSecond = defaultRefillPerSecond,
    this.maxBytesPerSecond = defaultMaxBytesPerSecond,
    int? byteCapacity,
    this.blockThreshold = defaultBlockThreshold,
    this.blockDuration = defaultBlockDuration,
    this.decayInterval = defaultDecayInterval,
    this.decayPointsPerInterval = defaultDecayPointsPerInterval,
    this.maxTrackedPeers = defaultMaxTrackedPeers,
  }) : _clock = clock,
       byteCapacity = byteCapacity ?? maxBytesPerSecond {
    if (capacity < 1) {
      throw ArgumentError.value(
        capacity,
        'capacity',
        'capacity must be at least 1.',
      );
    }
    if (refillPerSecond.isNaN ||
        !refillPerSecond.isFinite ||
        refillPerSecond <= 0) {
      throw ArgumentError.value(
        refillPerSecond,
        'refillPerSecond',
        'refillPerSecond must be a finite positive number.',
      );
    }
    if (maxBytesPerSecond < 1) {
      throw ArgumentError.value(
        maxBytesPerSecond,
        'maxBytesPerSecond',
        'maxBytesPerSecond must be at least 1.',
      );
    }
    if (this.byteCapacity < 1) {
      throw ArgumentError.value(
        this.byteCapacity,
        'byteCapacity',
        'byteCapacity must be at least 1.',
      );
    }
    if (blockThreshold < 1) {
      throw ArgumentError.value(
        blockThreshold,
        'blockThreshold',
        'blockThreshold must be at least 1.',
      );
    }
    if (blockDuration <= Duration.zero) {
      throw ArgumentError.value(
        blockDuration,
        'blockDuration',
        'blockDuration must be positive.',
      );
    }
    if (decayInterval <= Duration.zero) {
      throw ArgumentError.value(
        decayInterval,
        'decayInterval',
        'decayInterval must be positive.',
      );
    }
    if (decayPointsPerInterval < 0) {
      throw ArgumentError.value(
        decayPointsPerInterval,
        'decayPointsPerInterval',
        'decayPointsPerInterval must be non-negative.',
      );
    }
    if (maxTrackedPeers < 1) {
      throw ArgumentError.value(
        maxTrackedPeers,
        'maxTrackedPeers',
        'maxTrackedPeers must be at least 1.',
      );
    }
  }

  /// Default frame burst capacity.
  static const int defaultCapacity = 30;

  /// Default sustained frame refill rate (frames per second).
  static const double defaultRefillPerSecond = 10;

  /// Default sustained byte rate (64 KiB per second).
  static const int defaultMaxBytesPerSecond = 65536;

  /// Default misbehavior score threshold that triggers a temporary block.
  static const int defaultBlockThreshold = 100;

  /// Default temporary block duration upon hitting [blockThreshold].
  static const Duration defaultBlockDuration = Duration(minutes: 15);

  /// Default clean-behavior interval for passive misbehavior score decay.
  static const Duration defaultDecayInterval = Duration(minutes: 1);

  /// Default penalty points decayed per [decayInterval].
  static const int defaultDecayPointsPerInterval = 1;

  /// Default maximum number of peer buckets retained in memory.
  static const int defaultMaxTrackedPeers = 4096;

  final MeshClock _clock;

  /// Maximum burst frame tokens per peer.
  final int capacity;

  /// Frame tokens refilled per second.
  final double refillPerSecond;

  /// Sustained byte refill rate per second.
  final int maxBytesPerSecond;

  /// Maximum burst byte tokens per peer (defaults to [maxBytesPerSecond]).
  final int byteCapacity;

  /// Misbehavior score at or above which a peer is temporarily blocked.
  final int blockThreshold;

  /// Duration for which a peer remains blocked after crossing [blockThreshold].
  final Duration blockDuration;

  /// Elapsed clean-time interval per passive misbehavior decay step.
  final Duration decayInterval;

  /// Points subtracted from a peer's misbehavior score each [decayInterval].
  final int decayPointsPerInterval;

  /// Hard upper bound on simultaneously tracked peer records.
  final int maxTrackedPeers;

  final LinkedHashMap<String, _PeerState> _peers =
      LinkedHashMap<String, _PeerState>();

  /// Number of currently tracked peer records.
  int get trackedPeerCount => _peers.length;

  /// Attempts to admit a frame from [peerId] costing 1 frame token and
  /// [byteCost] byte tokens.
  ///
  /// Returns `false` if [peerId] is currently blocked or lacks sufficient
  /// frame or byte tokens. When `false` is returned, neither bucket is
  /// debited.
  bool allowFrame(String peerId, {int byteCost = 0}) {
    if (byteCost < 0) {
      throw ArgumentError.value(
        byteCost,
        'byteCost',
        'byteCost must be non-negative.',
      );
    }

    final nowMs = _clock.nowEpochMs();
    final state = _getOrCreatePeer(peerId, nowMs);
    _advanceState(state, nowMs);

    if (_isStateBlocked(state, nowMs)) {
      return false;
    }

    if (state.frameTokens < 1.0) {
      return false;
    }
    if (byteCost > 0 && state.byteTokens < byteCost) {
      return false;
    }

    state
      ..frameTokens -= 1.0
      ..byteTokens -= byteCost
      ..lastActivityEpochMs = nowMs;
    return true;
  }

  /// Records [points] of misbehavior against [peerId] with an optional
  /// diagnostic [reason].
  ///
  /// Passive decay is applied prior to adding [points]. If the resulting score
  /// reaches or exceeds [blockThreshold], [peerId] is blocked for
  /// [blockDuration] starting from the current clock time.
  void recordMisbehavior(String peerId, int points, {String? reason}) {
    if (points < 0) {
      throw ArgumentError.value(
        points,
        'points',
        'points must be non-negative.',
      );
    }

    final nowMs = _clock.nowEpochMs();
    final state = _getOrCreatePeer(peerId, nowMs);
    _advanceState(state, nowMs);

    if (points == 0) {
      state.lastActivityEpochMs = nowMs;
      return;
    }

    state
      ..score += points
      ..lastDecayEpochMs = nowMs
      ..lastActivityEpochMs = nowMs;
    if (reason != null) {
      state.lastMisbehaviorReason = reason;
    }

    if (state.score >= blockThreshold) {
      state.blockedUntilEpochMs = nowMs + blockDuration.inMilliseconds;
    }
  }

  /// Returns `true` if [peerId] is currently under a temporary block.
  bool isBlocked(String peerId) {
    final state = _peers[peerId];
    if (state == null) {
      return false;
    }
    final nowMs = _clock.nowEpochMs();
    _advanceState(state, nowMs);
    return _isStateBlocked(state, nowMs);
  }

  /// Returns the current decayed misbehavior score for [peerId] (`0` if
  /// unknown or fully decayed).
  int scoreOf(String peerId) {
    final state = _peers[peerId];
    if (state == null) {
      return 0;
    }
    _advanceState(state, _clock.nowEpochMs());
    return state.score;
  }

  /// Returns the UTC epoch millisecond timestamp until which [peerId] is
  /// blocked, or `null` if not currently blocked.
  int? blockedUntilEpochMs(String peerId) {
    final state = _peers[peerId];
    if (state == null) {
      return null;
    }
    final nowMs = _clock.nowEpochMs();
    _advanceState(state, nowMs);
    return _isStateBlocked(state, nowMs) ? state.blockedUntilEpochMs : null;
  }

  /// Returns the most recent misbehavior reason recorded for [peerId], if any.
  String? lastMisbehaviorReason(String peerId) =>
      _peers[peerId]?.lastMisbehaviorReason;

  /// Clears all token bucket, score, and block state for [peerId].
  void resetPeer(String peerId) {
    _peers.remove(peerId);
  }

  /// Clears state for all tracked peers.
  void clear() {
    _peers.clear();
  }

  _PeerState _getOrCreatePeer(String peerId, int nowMs) {
    final existing = _peers.remove(peerId);
    if (existing != null) {
      _peers[peerId] = existing;
      return existing;
    }

    if (_peers.length >= maxTrackedPeers) {
      _evictLeastRecentPeer(nowMs);
    }

    final created = _PeerState(
      frameTokens: capacity.toDouble(),
      byteTokens: byteCapacity.toDouble(),
      lastRefillEpochMs: nowMs,
      lastDecayEpochMs: nowMs,
      lastActivityEpochMs: nowMs,
    );
    _peers[peerId] = created;
    return created;
  }

  void _evictLeastRecentPeer(int nowMs) {
    String? candidate;
    for (final entry in _peers.entries) {
      final state = entry.value;
      _advanceState(state, nowMs);
      if (!_isStateBlocked(state, nowMs)) {
        candidate = entry.key;
        break;
      }
    }
    candidate ??= _peers.keys.first;
    _peers.remove(candidate);
  }

  void _advanceState(_PeerState state, int nowMs) {
    // Refill token buckets (guard against backwards clock jumps).
    final refillElapsedMs = nowMs - state.lastRefillEpochMs;
    if (refillElapsedMs > 0) {
      final elapsedSeconds = refillElapsedMs / 1000.0;
      state
        ..frameTokens = _clampDouble(
          state.frameTokens + elapsedSeconds * refillPerSecond,
          0,
          capacity.toDouble(),
        )
        ..byteTokens = _clampDouble(
          state.byteTokens + elapsedSeconds * maxBytesPerSecond,
          0,
          byteCapacity.toDouble(),
        )
        ..lastRefillEpochMs = nowMs;
    } else if (refillElapsedMs < 0) {
      state.lastRefillEpochMs = nowMs;
    }

    // Expire elapsed temporary blocks.
    final blockedUntil = state.blockedUntilEpochMs;
    if (blockedUntil != null && nowMs >= blockedUntil) {
      state.blockedUntilEpochMs = null;
    }

    // Apply passive misbehavior score decay while preserving partial intervals.
    if (state.score == 0) {
      state.lastDecayEpochMs = nowMs;
    } else if (decayPointsPerInterval > 0) {
      final decayElapsedMs = nowMs - state.lastDecayEpochMs;
      if (decayElapsedMs < 0) {
        state.lastDecayEpochMs = nowMs;
      } else {
        final intervalMs = decayInterval.inMilliseconds;
        final intervals = decayElapsedMs ~/ intervalMs;
        if (intervals > 0) {
          final reduction = intervals * decayPointsPerInterval;
          if (reduction >= state.score) {
            state
              ..score = 0
              ..lastDecayEpochMs = nowMs;
          } else {
            state
              ..score -= reduction
              ..lastDecayEpochMs += intervals * intervalMs;
          }
        }
      }
    }
  }

  bool _isStateBlocked(_PeerState state, int nowMs) {
    final blockedUntil = state.blockedUntilEpochMs;
    return blockedUntil != null && nowMs < blockedUntil;
  }

  static double _clampDouble(double value, double min, double max) {
    if (value < min) {
      return min;
    }
    if (value > max) {
      return max;
    }
    return value;
  }
}

final class _PeerState {
  _PeerState({
    required this.frameTokens,
    required this.byteTokens,
    required this.lastRefillEpochMs,
    required this.lastDecayEpochMs,
    required this.lastActivityEpochMs,
  });

  double frameTokens;
  double byteTokens;
  int lastRefillEpochMs;
  int lastDecayEpochMs;
  int lastActivityEpochMs;
  int score = 0;
  int? blockedUntilEpochMs;
  String? lastMisbehaviorReason;
}
