import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/core/routing/relay_queue.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:meshtalk/core/utils/result.dart';

StoredRelayEnvelope _makeEnvelope({
  required String id,
  int sizeBytes = 100,
  int expiresAtEpochMs = 100000,
  int hopsLeft = 8,
  int copiesLeft = 4,
  RelayPriority priority = RelayPriority.relay,
  int firstSeenAtEpochMs = 1000,
  bool isOwnMessage = false,
}) {
  return StoredRelayEnvelope(
    msgIdHex: id,
    rawBytes: Uint8List(sizeBytes),
    expiresAtEpochMs: expiresAtEpochMs,
    hopsLeft: hopsLeft,
    copiesLeft: copiesLeft,
    priority: priority,
    firstSeenAtEpochMs: firstSeenAtEpochMs,
    isOwnMessage: isOwnMessage,
  );
}

void main() {
  group('InMemoryRelayStore', () {
    test('orders envelopes strictly by priority and sub-tier rules', () async {
      final clock = ManualMeshClock.fromEpochMs(5000);
      final store = InMemoryRelayStore(clock: clock);

      expect(RelayPriority.ownUndelivered.level, 3);
      expect(RelayPriority.receipt.level, 2);
      expect(RelayPriority.relay.level, 1);

      await store.put(
        _makeEnvelope(
          id: 'relay-low-hops',
          hopsLeft: 2,
          firstSeenAtEpochMs: 100,
        ),
      );
      await store.put(
        _makeEnvelope(
          id: 'relay-high-hops-newer',
          hopsLeft: 6,
          firstSeenAtEpochMs: 300,
        ),
      );
      await store.put(
        _makeEnvelope(
          id: 'relay-high-hops-older',
          hopsLeft: 6,
          firstSeenAtEpochMs: 200,
        ),
      );
      await store.put(
        _makeEnvelope(
          id: 'receipt-newer',
          priority: RelayPriority.receipt,
          firstSeenAtEpochMs: 400,
        ),
      );
      await store.put(
        _makeEnvelope(
          id: 'receipt-older',
          priority: RelayPriority.receipt,
          firstSeenAtEpochMs: 150,
        ),
      );
      await store.put(
        _makeEnvelope(
          id: 'own-forwarded',
          priority: RelayPriority.ownUndelivered,
          isOwnMessage: true,
          firstSeenAtEpochMs: 50,
        ),
      );
      await store.markForwarded('own-forwarded');
      await store.put(
        _makeEnvelope(
          id: 'own-queued-newer',
          priority: RelayPriority.ownUndelivered,
          isOwnMessage: true,
          firstSeenAtEpochMs: 250,
        ),
      );
      await store.put(
        _makeEnvelope(
          id: 'own-queued-older',
          priority: RelayPriority.ownUndelivered,
          isOwnMessage: true,
          firstSeenAtEpochMs: 120,
        ),
      );

      final ordered = store.listOrderedByPriority();
      expect(
        ordered.map((e) => e.msgIdHex).toList(),
        equals(<String>[
          'own-queued-older',
          'own-queued-newer',
          'own-forwarded',
          'receipt-older',
          'receipt-newer',
          'relay-high-hops-older',
          'relay-high-hops-newer',
          'relay-low-hops',
        ]),
      );

      expect(store.isForwarded('own-forwarded'), isTrue);
      expect(store.forwardCount('own-forwarded'), 1);
      expect(store.isForwarded('own-queued-older'), isFalse);
      expect(await store.listAll(), equals(ordered));
      expect(await store.count(), 8);
      expect(store.currentCount, 8);
      expect(await store.totalBytes(), 800);
      expect(store.currentTotalBytes, 800);
    });

    test(
      'supports get, getById, contains, listActive, remove, clear, and copies updates',
      () async {
        final clock = ManualMeshClock.fromEpochMs(1000);
        final store = InMemoryRelayStore(clock: clock);

        final env1 = _makeEnvelope(
          id: 'env-1',
          sizeBytes: 256,
          expiresAtEpochMs: 2000,
          copiesLeft: 8,
        );
        final env2 = _makeEnvelope(
          id: 'env-2',
          sizeBytes: 128,
          expiresAtEpochMs: 5000,
        );

        expect((await store.put(env1)).isOk, isTrue);
        expect((await store.put(env2)).isOk, isTrue);

        expect(await store.contains('env-1'), isTrue);
        expect(await store.get('env-1'), equals(env1));
        expect(store.getById('env-2'), equals(env2));
        expect(store.getById('missing'), isNull);

        // Active list excludes expired at now=2000.
        final active = await store.listActive(2000);
        expect(active.map((e) => e.msgIdHex), equals(<String>['env-2']));

        // Decrement copies.
        await store.decrementCopies('env-1', 4);
        expect(store.getById('env-1')?.copiesLeft, 4);

        // Invalid decrementCopies calls.
        await expectLater(
          () => store.decrementCopies('env-1', -1),
          throwsArgumentError,
        );
        await expectLater(
          () => store.decrementCopies('env-1', 5),
          throwsArgumentError,
        );
        await expectLater(
          () => store.updateCopiesLeft('env-1', -1),
          throwsArgumentError,
        );

        // Missing IDs are safe no-ops.
        await store.decrementCopies('missing', 1);
        await store.updateCopiesLeft('missing', 1);
        await store.markForwarded('missing');

        await store.remove('env-1');
        expect(await store.contains('env-1'), isFalse);
        expect(await store.totalBytes(), 128);

        await store.clear();
        expect(await store.count(), 0);
        expect(await store.totalBytes(), 0);
      },
    );

    test('evicts expired envelopes before touching live relays', () async {
      final clock = ManualMeshClock.fromEpochMs(1000);
      final store = InMemoryRelayStore(
        clock: clock,
        maxBytes: 300,
        maxEnvelopes: 2,
      );

      await store.put(
        _makeEnvelope(
          id: 'will-expire',
          expiresAtEpochMs: 1500,
          firstSeenAtEpochMs: 900,
        ),
      );
      await store.put(
        _makeEnvelope(
          id: 'live-older',
          expiresAtEpochMs: 9000,
          firstSeenAtEpochMs: 100,
        ),
      );

      // Advance past 'will-expire' deadline.
      clock.setEpochMs(2000);
      final result = await store.put(
        _makeEnvelope(
          id: 'new-arrival',
          expiresAtEpochMs: 9000,
          firstSeenAtEpochMs: 2000,
        ),
      );

      expect(result.isOk, isTrue);
      expect(await store.contains('will-expire'), isFalse);
      expect(await store.contains('live-older'), isTrue);
      expect(await store.contains('new-arrival'), isTrue);
    });

    test(
      'evicts exhausted relays, then oldest relay, then oldest receipt',
      () async {
        final clock = ManualMeshClock.fromEpochMs(1000);
        final store = InMemoryRelayStore(
          clock: clock,
          maxBytes: 1000,
          maxEnvelopes: 4,
        );

        await store.put(
          _makeEnvelope(
            id: 'receipt-1',
            priority: RelayPriority.receipt,
            firstSeenAtEpochMs: 100,
          ),
        );
        await store.put(
          _makeEnvelope(
            id: 'relay-oldest',
            hopsLeft: 4,
            firstSeenAtEpochMs: 200,
          ),
        );
        await store.put(
          _makeEnvelope(
            id: 'relay-exhausted',
            hopsLeft: 0,
            firstSeenAtEpochMs: 500,
          ),
        );
        await store.put(
          _makeEnvelope(
            id: 'relay-newest',
            hopsLeft: 4,
            firstSeenAtEpochMs: 600,
          ),
        );

        // 1st eviction removes exhausted relay (hopsLeft == 0) first.
        expect(
          (await store.put(
            _makeEnvelope(
              id: 'own-1',
              priority: RelayPriority.ownUndelivered,
              isOwnMessage: true,
              firstSeenAtEpochMs: 700,
            ),
          )).isOk,
          isTrue,
        );
        expect(await store.contains('relay-exhausted'), isFalse);

        // 2nd eviction removes oldest remaining relay.
        expect(
          (await store.put(
            _makeEnvelope(
              id: 'own-2',
              priority: RelayPriority.ownUndelivered,
              isOwnMessage: true,
              firstSeenAtEpochMs: 800,
            ),
          )).isOk,
          isTrue,
        );
        expect(await store.contains('relay-oldest'), isFalse);

        // 3rd eviction removes remaining relay.
        expect(
          (await store.put(
            _makeEnvelope(
              id: 'own-3',
              priority: RelayPriority.ownUndelivered,
              isOwnMessage: true,
              firstSeenAtEpochMs: 900,
            ),
          )).isOk,
          isTrue,
        );
        expect(await store.contains('relay-newest'), isFalse);
        expect(await store.contains('receipt-1'), isTrue);

        // 4th eviction removes receipt (only non-own remaining).
        expect(
          (await store.put(
            _makeEnvelope(
              id: 'own-4',
              priority: RelayPriority.ownUndelivered,
              isOwnMessage: true,
              firstSeenAtEpochMs: 950,
            ),
          )).isOk,
          isTrue,
        );
        expect(await store.contains('receipt-1'), isFalse);
        expect(await store.count(), 4);
      },
    );

    test(
      'NEVER drops ownUndelivered under extreme count or byte cap pressure',
      () async {
        final clock = ManualMeshClock.fromEpochMs(1000);
        final store = InMemoryRelayStore(
          clock: clock,
          maxBytes: 300,
          maxEnvelopes: 3,
        );

        // Fill exclusively with protected own messages (both via priority and
        // via isOwnMessage flag).
        expect(
          (await store.put(
            _makeEnvelope(
              id: 'own-a',
              priority: RelayPriority.ownUndelivered,
              isOwnMessage: true,
            ),
          )).isOk,
          isTrue,
        );
        expect(
          (await store.put(
            _makeEnvelope(
              id: 'own-b',
              priority: RelayPriority.ownUndelivered,
            ),
          )).isOk,
          isTrue,
        );
        expect(
          (await store.put(
            _makeEnvelope(
              id: 'own-c',
              isOwnMessage: true,
            ),
          )).isOk,
          isTrue,
        );

        // Incoming relay envelope MUST be rejected cleanly with StorageFailure.
        final relayRes = await store.put(
          _makeEnvelope(id: 'incoming-relay', sizeBytes: 50),
        );
        expect(relayRes, isA<Err<void, StorageFailure>>());
        expect(relayRes.failureOrNull?.code, 'RELAY_STORAGE_FULL');

        // Incoming own message when own-only queue is full MUST ALSO return Err
        // and NEVER silently drop existing own messages.
        final ownRes = await store.put(
          _makeEnvelope(
            id: 'own-d',
            sizeBytes: 50,
            priority: RelayPriority.ownUndelivered,
            isOwnMessage: true,
          ),
        );
        expect(ownRes, isA<Err<void, StorageFailure>>());
        expect(ownRes.failureOrNull?.code, 'RELAY_STORAGE_FULL');

        // Verify ALL original own messages are still intact.
        expect(await store.count(), 3);
        expect(await store.totalBytes(), 300);
        expect(await store.contains('own-a'), isTrue);
        expect(await store.contains('own-b'), isTrue);
        expect(await store.contains('own-c'), isTrue);
      },
    );

    test(
      'does not needlessly evict stored relays if incoming envelope still cannot fit',
      () async {
        final clock = ManualMeshClock.fromEpochMs(1000);
        final store = InMemoryRelayStore(
          clock: clock,
          maxBytes: 250,
          maxEnvelopes: 10,
        );

        await store.put(
          _makeEnvelope(
            id: 'own-big',
            sizeBytes: 200,
            priority: RelayPriority.ownUndelivered,
            isOwnMessage: true,
          ),
        );
        await store.put(
          _makeEnvelope(
            id: 'relay-small',
            sizeBytes: 40,
          ),
        );

        // Incoming 100B relay cannot fit alongside 200B own message even if
        // 40B relay were evicted -> must reject AND preserve 'relay-small'.
        final res = await store.put(
          _makeEnvelope(id: 'relay-too-big'),
        );
        expect(res.isErr, isTrue);
        expect(await store.contains('own-big'), isTrue);
        expect(await store.contains('relay-small'), isTrue);
        expect(await store.totalBytes(), 240);
      },
    );

    test(
      'rejects single envelope larger than maxBytes and supports in-place updates',
      () async {
        final clock = ManualMeshClock.fromEpochMs(1000);
        final store = InMemoryRelayStore(
          clock: clock,
          maxBytes: 200,
          maxEnvelopes: 5,
        );

        final huge = await store.put(_makeEnvelope(id: 'huge', sizeBytes: 201));
        expect(huge.isErr, isTrue);
        expect(huge.failureOrNull?.code, 'RELAY_STORAGE_FULL');

        // In-place update growing size triggers eviction of another relay.
        await store.put(
          _makeEnvelope(id: 'a', firstSeenAtEpochMs: 10),
        );
        await store.put(
          _makeEnvelope(id: 'b', firstSeenAtEpochMs: 20),
        );
        final updated = await store.put(
          _makeEnvelope(id: 'b', sizeBytes: 150, firstSeenAtEpochMs: 20),
        );
        expect(updated.isOk, isTrue);
        expect(await store.contains('a'), isFalse);
        expect(store.getById('b')?.sizeBytes, 150);
        expect(await store.totalBytes(), 150);

        // Explicit purgeExpired cleans up expired envelopes.
        final purged = await store.purgeExpired(200000);
        expect(purged, 1);
        expect(await store.count(), 0);
        expect(await store.totalBytes(), 0);
      },
    );

    test('rejects invalid constructor arguments', () {
      expect(() => InMemoryRelayStore(maxBytes: 0), throwsArgumentError);
      expect(() => InMemoryRelayStore(maxEnvelopes: 0), throwsArgumentError);
    });
  });
}
