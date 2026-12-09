import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/core/routing/contact_history_router.dart';

StoredRelayEnvelope _relayEnv(
  String id, {
  required RelayPriority priority,
  int hopsLeft = 5,
  int firstSeen = 1000,
  int expiresAt = 100000,
}) {
  return StoredRelayEnvelope(
    msgIdHex: id.padRight(64, '0'),
    rawBytes: Uint8List.fromList(<int>[1, 2, 3]),
    expiresAtEpochMs: expiresAt,
    hopsLeft: hopsLeft,
    copiesLeft: 4,
    priority: priority,
    firstSeenAtEpochMs: firstSeen,
    isOwnMessage: priority == RelayPriority.ownUndelivered,
  );
}

void main() {
  group('ContactHistoryRouter', () {
    test('records encounters, boosts on exchanges, and ages over time', () {
      final router = ContactHistoryRouter();
      const t0 = 1_700_000_000_000;

      expect(router.scoreForPeer('peerA', nowEpochMs: t0), 0.0);
      expect(router.statsForPeer('peerA'), isNull);

      final first = router.recordEncounter(
        'peerA',
        nowEpochMs: t0,
        envelopesExchanged: 3,
      );
      expect(first.encounterCount, 1);
      expect(first.successfulExchanges, 3);
      expect(first.predictability, greaterThan(0.45));

      final second = router.recordEncounter(
        'peerA',
        nowEpochMs: t0 + 60_000,
        envelopesExchanged: 2,
      );
      expect(second.encounterCount, 2);
      expect(second.successfulExchanges, 5);
      expect(second.predictability, greaterThan(first.predictability));

      // Exponential decay after 24 hours with no encounters.
      final aged = router.scoreForPeer(
        'peerA',
        nowEpochMs: t0 + const Duration(hours: 24).inMilliseconds,
      );
      expect(aged, lessThan(second.predictability));
      expect(aged, greaterThan(0.0));
    });

    test('ranks peers descending by aged encounter utility', () {
      final router = ContactHistoryRouter();
      const t0 = 1_700_000_000_000;

      router
        ..recordEncounter('cold', nowEpochMs: t0)
        ..recordEncounter('hot', nowEpochMs: t0, envelopesExchanged: 5)
        ..recordEncounter('hot', nowEpochMs: t0 + 1000, envelopesExchanged: 5);

      final ranked = router.rankPeers(<String>[
        'unseen',
        'cold',
        'hot',
      ], nowEpochMs: t0 + 2000);
      expect(ranked, <String>['hot', 'cold', 'unseen']);
    });

    test(
      'selectOutboundBatch always keeps ownUndelivered > receipt > relay',
      () {
        final router = ContactHistoryRouter();
        const t0 = 1_700_000_000_000;
        router
          ..recordEncounter('hub', nowEpochMs: t0, envelopesExchanged: 8)
          ..recordEncounter(
            'hub',
            nowEpochMs: t0 + 1000,
            envelopesExchanged: 8,
          );

        final own = _relayEnv('11', priority: RelayPriority.ownUndelivered);
        final receipt = _relayEnv('22', priority: RelayPriority.receipt);
        final relayHighHop = _relayEnv(
          '33',
          priority: RelayPriority.relay,
          hopsLeft: 7,
          expiresAt: 900000,
        );
        final relayUrgent = _relayEnv(
          '44',
          priority: RelayPriority.relay,
          hopsLeft: 2,
          expiresAt: 20000,
        );

        // High-utility peer prioritizes higher hopsLeft among relays.
        final forHub = router.selectOutboundBatch(
          <StoredRelayEnvelope>[relayUrgent, receipt, relayHighHop, own],
          peerId: 'hub',
          maxBatchSize: 3,
          nowEpochMs: t0 + 2000,
        );
        expect(forHub, <StoredRelayEnvelope>[own, receipt, relayHighHop]);

        // Low-utility/unseen peer prioritizes soonest-expiring relay.
        final forCold = router.selectOutboundBatch(
          <StoredRelayEnvelope>[relayHighHop, receipt, relayUrgent, own],
          peerId: 'unseen',
          maxBatchSize: 3,
          nowEpochMs: t0 + 2000,
        );
        expect(forCold, <StoredRelayEnvelope>[own, receipt, relayUrgent]);

        expect(
          router.selectOutboundBatch(
            <StoredRelayEnvelope>[own],
            peerId: 'hub',
            maxBatchSize: 0,
            nowEpochMs: t0,
          ),
          isEmpty,
        );
      },
    );

    test('enforces LRU maxTrackedPeers cap and clear()', () {
      final router = ContactHistoryRouter(maxTrackedPeers: 2);
      const t0 = 1_700_000_000_000;

      router
        ..recordEncounter('p1', nowEpochMs: t0)
        ..recordEncounter('p2', nowEpochMs: t0 + 1)
        ..recordEncounter('p3', nowEpochMs: t0 + 2);

      expect(router.trackedPeerCount, 2);
      expect(router.statsForPeer('p1'), isNull);
      expect(router.statsForPeer('p2'), isNotNull);
      expect(router.statsForPeer('p3'), isNotNull);

      router.clear();
      expect(router.trackedPeerCount, 0);
    });
  });
}
