import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/routing/in_memory_dedup_store.dart';
import 'package:meshtalk/core/utils/clock.dart';

void main() {
  group('InMemoryDedupStore', () {
    test('retains seen IDs until expiresAtEpochMs + default graceMs', () async {
      final store = InMemoryDedupStore();
      expect(store.graceMs, InMemoryDedupStore.defaultGraceMs);
      expect(store.maxEntries, InMemoryDedupStore.defaultMaxEntries);

      const expiresAt = 10000;
      await store.markSeen('msg-1', expiresAt);

      expect(await store.hasSeen('msg-1'), isTrue);
      expect(await store.hasSeen('msg-unknown'), isFalse);
      expect(await store.count(), 1);
      expect(store.retainedUntil('msg-1'), expiresAt + 3600000);

      // Still retained 1ms before deadline.
      expect(
        await store.hasSeen('msg-1', nowEpochMs: expiresAt + 3600000 - 1),
        isTrue,
      );
      // Expired at exact deadline.
      expect(
        await store.hasSeen('msg-1', nowEpochMs: expiresAt + 3600000),
        isFalse,
      );

      // purgeExpired before deadline removes nothing.
      expect(await store.purgeExpired(expiresAt + 3599999), 0);
      expect(await store.count(), 1);

      // purgeExpired at exact deadline removes the entry.
      expect(await store.purgeExpired(expiresAt + 3600000), 1);
      expect(await store.count(), 0);
      expect(await store.hasSeen('msg-1'), isFalse);
    });

    test('uses injected ManualMeshClock for hasSeen expiry checks', () async {
      final clock = ManualMeshClock.fromEpochMs(1000);
      final store = InMemoryDedupStore(graceMs: 500, clock: clock);

      await store.markSeen('msg-clock', 2000); // retained until 2500
      expect(await store.hasSeen('msg-clock'), isTrue);

      clock.setEpochMs(2499);
      expect(await store.hasSeen('msg-clock'), isTrue);

      clock.setEpochMs(2500);
      expect(await store.hasSeen('msg-clock'), isFalse);

      // Explicit nowEpochMs overrides clock.
      expect(await store.hasSeen('msg-clock', nowEpochMs: 2400), isTrue);

      expect(await store.purgeExpired(clock.nowEpochMs()), 1);
      expect(await store.count(), 0);
    });

    test(
      'extends retention deadline on duplicate markSeen and never shortens',
      () async {
        final store = InMemoryDedupStore(graceMs: 100);

        await store.markSeen('dup', 1000); // retained until 1100
        await store.markSeen('dup', 800); // earlier -> ignored
        expect(store.retainedUntil('dup'), 1100);

        await store.markSeen('dup', 2000); // later -> extended to 2100
        expect(store.retainedUntil('dup'), 2100);
        expect(await store.count(), 1);

        // Purging at 1500 should NOT remove 'dup' (stale heap node must be ignored).
        expect(await store.purgeExpired(1500), 0);
        expect(await store.hasSeen('dup'), isTrue);

        // Purging at 2100 removes it once.
        expect(await store.purgeExpired(2100), 1);
        expect(await store.count(), 0);
      },
    );

    test(
      'evicts oldest-expiry entry first when maxEntries is exceeded',
      () async {
        final store = InMemoryDedupStore(graceMs: 0, maxEntries: 3);

        await store.markSeen('late', 5000);
        await store.markSeen('earliest', 1000);
        await store.markSeen('mid', 3000);
        expect(await store.count(), 3);

        // Inserting 4th entry evicts 'earliest' (1000).
        await store.markSeen('new-1', 4000);
        expect(await store.count(), 3);
        expect(await store.hasSeen('earliest'), isFalse);
        expect(await store.hasSeen('mid'), isTrue);
        expect(await store.hasSeen('late'), isTrue);
        expect(await store.hasSeen('new-1'), isTrue);

        // Inserting 5th entry evicts 'mid' (3000).
        await store.markSeen('new-2', 6000);
        expect(await store.count(), 3);
        expect(await store.hasSeen('mid'), isFalse);
        expect(await store.hasSeen('new-2'), isTrue);
      },
    );

    test(
      'purges expired entries before evicting live entries when clock is set',
      () async {
        final clock = ManualMeshClock.fromEpochMs(0);
        final store = InMemoryDedupStore(
          graceMs: 0,
          maxEntries: 2,
          clock: clock,
        );

        await store.markSeen('expiring', 100);
        await store.markSeen('live', 500);

        clock.setEpochMs(200);
        await store.markSeen('fresh', 600);

        expect(await store.count(), 2);
        expect(await store.hasSeen('expiring'), isFalse);
        expect(await store.hasSeen('live'), isTrue);
        expect(await store.hasSeen('fresh'), isTrue);
      },
    );

    test(
      'handles flood and repeated deadline updates with bounded memory',
      () async {
        final store = InMemoryDedupStore(graceMs: 100, maxEntries: 50);

        // Repeatedly extend the same ID to trigger heap compaction.
        for (var i = 0; i < 250; i++) {
          await store.markSeen('hot-key', 1000 + i * 10);
        }
        expect(await store.count(), 1);
        expect(store.retainedUntil('hot-key'), 1000 + 249 * 10 + 100);

        // Flood 500 distinct IDs into a cap-50 store.
        for (var i = 0; i < 500; i++) {
          await store.markSeen('flood-$i', 5000 + i);
        }
        expect(await store.count(), 50);
        expect(await store.hasSeen('flood-499'), isTrue);
        expect(await store.hasSeen('flood-0'), isFalse);

        await store.clear();
        expect(await store.count(), 0);
        expect(store.retainedUntil('flood-499'), isNull);
      },
    );

    test('tie-breaks equal expiry by insertion order on eviction', () async {
      final store = InMemoryDedupStore(graceMs: 0, maxEntries: 2);

      await store.markSeen('first', 1000);
      await store.markSeen('second', 1000);
      await store.markSeen('third', 1000);

      expect(await store.hasSeen('first'), isFalse);
      expect(await store.hasSeen('second'), isTrue);
      expect(await store.hasSeen('third'), isTrue);
    });

    test('rejects invalid constructor arguments', () {
      expect(() => InMemoryDedupStore(graceMs: -1), throwsArgumentError);
      expect(() => InMemoryDedupStore(maxEntries: 0), throwsArgumentError);
      expect(() => InMemoryDedupStore(maxEntries: -5), throwsArgumentError);
    });
  });
}
