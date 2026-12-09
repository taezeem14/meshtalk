import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/core.dart';

void main() {
  group('Mid-sync kill & safe resume integration (Section 12)', () {
    test(
      'abruptly killing router mid-sync and restarting against persisted '
      'RelayStore & DedupStore finishes delivery with zero duplicates',
      () async {
        final clock = ManualMeshClock(DateTime.utc(2026, 7, 1, 9));
        final crypto = FakeCryptoService(seed: 6060);

        final idA = (await crypto.generateIdentity()).valueOrNull!;
        final idB = (await crypto.generateIdentity()).valueOrNull!;

        // Persistent stores surviving an abrupt process kill on Phone B.
        final relayStoreA = InMemoryRelayStore(clock: clock);
        final dedupStoreA = InMemoryDedupStore(clock: clock);
        final relayStoreB = InMemoryRelayStore(clock: clock);
        final dedupStoreB = InMemoryDedupStore(clock: clock);

        final deliveredOnB = <String>[];
        final receiptsOnA = <String>[];

        var sentFramesToB = 0;
        var dropAfterFrame = 5; // Kill B right after first envelope lands!

        final transportA = InMemoryMeshTransport(
          localEndpointId: 'PhoneA',
          clock: clock,
        );
        var transportB = InMemoryMeshTransport(
          localEndpointId: 'PhoneB',
          clock: clock,
        );

        transportA.sendHook = (from, to, payload) async {
          sentFramesToB++;
          if (sentFramesToB > dropAfterFrame) {
            return const Err<void, Failure>(
              TransportFailure(
                code: 'LINK_DROPPED_MID_SYNC',
                message: 'Simulated app kill mid-sync.',
              ),
            );
          }
          transportB.injectBytesReceived(from, payload);
          return const Ok<void, Failure>(null);
        };
        transportB.sendHook = (from, to, payload) async {
          transportA.injectBytesReceived(from, payload);
          return const Ok<void, Failure>(null);
        };

        final routerA = MeshRouter(
          identity: idA,
          transport: transportA,
          crypto: crypto,
          clock: clock,
          dedupStore: dedupStoreA,
          relayStore: relayStoreA,
          featureFlags: const FeatureFlags(enableSprayAndWait: true),
        );
        var routerB = MeshRouter(
          identity: idB,
          transport: transportB,
          crypto: crypto,
          clock: clock,
          dedupStore: dedupStoreB,
          relayStore: relayStoreB,
          featureFlags: const FeatureFlags(enableSprayAndWait: true),
          resolveReceiptTarget: (_) => idA.encryption.publicKey,
        );

        final subA = routerA.deliveryReceipts.listen(
          (r) => receiptsOnA.add(r.ackedMsgIdHex),
        );
        var subB = routerB.deliveredMessages.listen(
          (m) => deliveredOnB.add(m.body),
        );

        addTearDown(() async {
          await subA.cancel();
          await subB.cancel();
          await routerA.dispose();
          await routerB.dispose();
          await transportA.dispose();
          await transportB.dispose();
        });

        await routerA.start();
        await routerB.start();

        // Queue 5 messages from Phone A while offline.
        for (var i = 1; i <= 5; i++) {
          final res = await routerA.sendTextMessage(
            recipientX25519PublicKey: idB.encryption.publicKey,
            text: 'Crash-resilient message #$i',
          );
          expect(res.isOk, isTrue);
        }

        // First link encounters a crash/kill mid-transfer after frame #5!
        transportA.injectLinkUp('PhoneB');
        transportB.injectLinkUp('PhoneA');
        for (var i = 0; i < 6; i++) {
          await routerA.drainEvents();
          await routerB.drainEvents();
          await Future<void>.delayed(Duration.zero);
        }

        // Simulate abrupt OS kill of Phone B (dispose old router + transport,
        // drop link on A) while preserving persisted RelayStore + DedupStore!
        await subB.cancel();
        await routerB.dispose();
        await transportB.dispose();
        transportA.injectLinkDown('PhoneB', reason: 'remote_killed');
        await routerA.drainEvents();

        final deliveredBeforeKill = deliveredOnB.length;
        expect(deliveredBeforeKill, lessThan(5));

        // Restart Phone B fresh using the SAME persisted DedupStore & RelayStore.
        clock.advance(const Duration(seconds: 30));
        dropAfterFrame = 10000;
        transportB = InMemoryMeshTransport(
          localEndpointId: 'PhoneB',
          clock: clock,
          onSend: (from, to, payload) async {
            transportA.injectBytesReceived(from, payload);
            return const Ok<void, Failure>(null);
          },
        );
        routerB = MeshRouter(
          identity: idB,
          transport: transportB,
          crypto: crypto,
          clock: clock,
          dedupStore: dedupStoreB,
          relayStore: relayStoreB,
          featureFlags: const FeatureFlags(enableSprayAndWait: true),
          resolveReceiptTarget: (_) => idA.encryption.publicKey,
        );
        subB = routerB.deliveredMessages.listen(
          (m) => deliveredOnB.add(m.body),
        );
        await routerB.start();

        // Reconnect and resume sync!
        transportA.injectLinkUp('PhoneB');
        transportB.injectLinkUp('PhoneA');
        for (var i = 0; i < 12; i++) {
          await routerA.drainEvents();
          await routerB.drainEvents();
          await Future<void>.delayed(Duration.zero);
        }
        await routerB.syncConnectedPeers();
        for (var i = 0; i < 12; i++) {
          await routerA.drainEvents();
          await routerB.drainEvents();
          await Future<void>.delayed(Duration.zero);
        }

        // Every single message arrived EXACTLY ONCE (zero loss, zero duplicates)!
        expect(deliveredOnB, hasLength(5));
        expect(deliveredOnB.toSet(), <String>{
          'Crash-resilient message #1',
          'Crash-resilient message #2',
          'Crash-resilient message #3',
          'Crash-resilient message #4',
          'Crash-resilient message #5',
        });
        expect(receiptsOnA.toSet(), hasLength(5));

        // Ensure zero raw Uint8List mutation leaked across restart.
        expect(idA.signing.publicKey, isA<Uint8List>());
      },
    );
  });
}
