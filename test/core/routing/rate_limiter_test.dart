import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/routing/rate_limiter.dart';
import 'package:meshtalk/core/utils/clock.dart';

void main() {
  group('PeerRateLimiter', () {
    test('allows burst up to capacity and refills over manual clock', () {
      final clock = ManualMeshClock.fromEpochMs(100000);
      final limiter = PeerRateLimiter(clock: clock);

      expect(limiter.capacity, PeerRateLimiter.defaultCapacity);
      expect(limiter.refillPerSecond, PeerRateLimiter.defaultRefillPerSecond);
      expect(
        limiter.maxBytesPerSecond,
        PeerRateLimiter.defaultMaxBytesPerSecond,
      );

      // Default burst capacity = 30 frames.
      for (var i = 0; i < 30; i++) {
        expect(limiter.allowFrame('peer-a'), isTrue);
      }
      // 31st frame immediately rejected.
      expect(limiter.allowFrame('peer-a'), isFalse);

      // Independent peer is unaffected.
      expect(limiter.allowFrame('peer-b'), isTrue);

      // Advance 100ms at 10 frames/sec -> 1 frame refilled.
      clock.advance(const Duration(milliseconds: 100));
      expect(limiter.allowFrame('peer-a'), isTrue);
      expect(limiter.allowFrame('peer-a'), isFalse);

      // Advance 10 seconds -> refills to full capacity (clamped at 30).
      clock.advance(const Duration(seconds: 10));
      for (var i = 0; i < 30; i++) {
        expect(limiter.allowFrame('peer-a'), isTrue);
      }
      expect(limiter.allowFrame('peer-a'), isFalse);
    });

    test('enforces byte budget atomically without draining frame tokens', () {
      final clock = ManualMeshClock.fromEpochMs(50000);
      final limiter = PeerRateLimiter(
        clock: clock,
        capacity: 10,
        refillPerSecond: 1,
        maxBytesPerSecond: 1000,
      );

      // Spend 600 bytes (1 frame token, 600 byte tokens).
      expect(limiter.allowFrame('peer-1', byteCost: 600), isTrue);

      // 500 bytes exceeds remaining 400 byte budget -> rejected without
      // consuming a frame token.
      expect(limiter.allowFrame('peer-1', byteCost: 500), isFalse);

      // 400 bytes still succeeds.
      expect(limiter.allowFrame('peer-1', byteCost: 400), isTrue);

      // Zero-byte control frame still succeeds since frame tokens remain.
      expect(limiter.allowFrame('peer-1'), isTrue);

      // Advance 500ms -> 500 bytes refilled.
      clock.advance(const Duration(milliseconds: 500));
      expect(limiter.allowFrame('peer-1', byteCost: 500), isTrue);
      expect(limiter.allowFrame('peer-1', byteCost: 1), isFalse);
    });

    test(
      'blocks peer at misbehavior threshold and unblocks after blockDuration',
      () {
        final clock = ManualMeshClock.fromEpochMs(1000000);
        final limiter = PeerRateLimiter(clock: clock);

        expect(limiter.isBlocked('peer-x'), isFalse);
        expect(limiter.scoreOf('peer-x'), 0);
        expect(limiter.blockedUntilEpochMs('peer-x'), isNull);

        limiter.recordMisbehavior('peer-x', 0, reason: 'normal dup');
        expect(limiter.scoreOf('peer-x'), 0);
        expect(limiter.isBlocked('peer-x'), isFalse);

        limiter.recordMisbehavior('peer-x', 50, reason: 'bad hash');
        expect(limiter.scoreOf('peer-x'), 50);
        expect(limiter.lastMisbehaviorReason('peer-x'), 'bad hash');
        expect(limiter.isBlocked('peer-x'), isFalse);
        expect(limiter.allowFrame('peer-x'), isTrue);

        limiter.recordMisbehavior('peer-x', 50, reason: 'second bad hash');
        expect(limiter.scoreOf('peer-x'), 100);
        expect(limiter.isBlocked('peer-x'), isTrue);
        expect(
          limiter.blockedUntilEpochMs('peer-x'),
          1000000 + const Duration(minutes: 15).inMilliseconds,
        );
        expect(limiter.allowFrame('peer-x'), isFalse);

        // Still blocked 1ms before expiry.
        clock.advance(
          const Duration(minutes: 15) - const Duration(milliseconds: 1),
        );
        expect(limiter.isBlocked('peer-x'), isTrue);
        expect(limiter.allowFrame('peer-x'), isFalse);

        // Unblocked at exact expiry; score has decayed by 14 -> 15 points over 15m.
        clock.advance(const Duration(milliseconds: 1));
        expect(limiter.isBlocked('peer-x'), isFalse);
        expect(limiter.blockedUntilEpochMs('peer-x'), isNull);
        expect(limiter.scoreOf('peer-x'), 85);
        expect(limiter.allowFrame('peer-x'), isTrue);
      },
    );

    test(
      'decays misbehavior score passively and preserves partial intervals',
      () {
        final clock = ManualMeshClock.fromEpochMs(0);
        final limiter = PeerRateLimiter(
          clock: clock,
          decayPointsPerInterval: 2,
        )..recordMisbehavior('peer-d', 10);
        expect(limiter.scoreOf('peer-d'), 10);

        // Polling at 30s should not decay yet or reset the 60s timer.
        clock.advance(const Duration(seconds: 30));
        expect(limiter.scoreOf('peer-d'), 10);

        // Another 30s completes 1 full interval -> -2 points.
        clock.advance(const Duration(seconds: 30));
        expect(limiter.scoreOf('peer-d'), 8);

        // Advance 3 minutes -> -6 points -> score 2.
        clock.advance(const Duration(minutes: 3));
        expect(limiter.scoreOf('peer-d'), 2);

        // Advance 5 more minutes -> clamps cleanly at 0.
        clock.advance(const Duration(minutes: 5));
        expect(limiter.scoreOf('peer-d'), 0);
      },
    );

    test('handles backwards clock jumps safely', () {
      final clock = ManualMeshClock.fromEpochMs(50000);
      final limiter = PeerRateLimiter(clock: clock, capacity: 2)
        ..recordMisbehavior('peer-bw', 20);
      expect(limiter.allowFrame('peer-bw'), isTrue);
      expect(limiter.allowFrame('peer-bw'), isTrue);
      expect(limiter.allowFrame('peer-bw'), isFalse);

      // Clock jumps backward by 10 seconds -> no crash, no free tokens.
      clock.setEpochMs(40000);
      expect(limiter.allowFrame('peer-bw'), isFalse);
      expect(limiter.scoreOf('peer-bw'), 20);

      // Moving forward from the new clock baseline refills normally.
      clock.advance(const Duration(seconds: 1));
      expect(limiter.allowFrame('peer-bw'), isTrue);
    });

    test('supports resetPeer, clear, and bounded maxTrackedPeers', () {
      final clock = ManualMeshClock.fromEpochMs(0);
      final limiter = PeerRateLimiter(
        clock: clock,
        maxTrackedPeers: 2,
      )..recordMisbehavior('blocked-peer', 100);
      expect(limiter.isBlocked('blocked-peer'), isTrue);
      expect(limiter.allowFrame('clean-peer'), isTrue);
      expect(limiter.trackedPeerCount, 2);

      // Adding a 3rd peer evicts the unblocked peer, preserving the blocked one.
      expect(limiter.allowFrame('third-peer'), isTrue);
      expect(limiter.trackedPeerCount, 2);
      expect(limiter.isBlocked('blocked-peer'), isTrue);

      limiter.resetPeer('blocked-peer');
      expect(limiter.isBlocked('blocked-peer'), isFalse);
      expect(limiter.scoreOf('blocked-peer'), 0);

      limiter.clear();
      expect(limiter.trackedPeerCount, 0);
    });

    test('rejects invalid constructor and method arguments', () {
      final clock = ManualMeshClock.fromEpochMs(0);
      final limiter = PeerRateLimiter(clock: clock);

      expect(
        () => limiter.allowFrame('p', byteCost: -1),
        throwsArgumentError,
      );
      expect(
        () => limiter.recordMisbehavior('p', -1),
        throwsArgumentError,
      );

      expect(
        () => PeerRateLimiter(clock: clock, capacity: 0),
        throwsArgumentError,
      );
      expect(
        () => PeerRateLimiter(clock: clock, refillPerSecond: 0),
        throwsArgumentError,
      );
      expect(
        () => PeerRateLimiter(clock: clock, refillPerSecond: double.nan),
        throwsArgumentError,
      );
      expect(
        () => PeerRateLimiter(clock: clock, maxBytesPerSecond: 0),
        throwsArgumentError,
      );
      expect(
        () => PeerRateLimiter(clock: clock, byteCapacity: 0),
        throwsArgumentError,
      );
      expect(
        () => PeerRateLimiter(clock: clock, blockThreshold: 0),
        throwsArgumentError,
      );
      expect(
        () => PeerRateLimiter(clock: clock, blockDuration: Duration.zero),
        throwsArgumentError,
      );
      expect(
        () => PeerRateLimiter(clock: clock, decayInterval: Duration.zero),
        throwsArgumentError,
      );
      expect(
        () => PeerRateLimiter(clock: clock, decayPointsPerInterval: -1),
        throwsArgumentError,
      );
      expect(
        () => PeerRateLimiter(clock: clock, maxTrackedPeers: 0),
        throwsArgumentError,
      );
    });
  });
}
