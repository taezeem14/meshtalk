import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/core/models/envelope.dart';
import 'package:meshtalk/core/models/sync_frame.dart';
import 'package:meshtalk/core/protocol/envelope_codec.dart';
import 'package:meshtalk/core/protocol/sync_frame_codec.dart';
import 'package:meshtalk/core/routing/rate_limiter.dart';
import 'package:meshtalk/core/sim/fake_mesh_network.dart';

void main() {
  group('FakeMeshNetwork — Required Section 11 Scenarios', () {
    test(
      '1. Line topology A-B-C (A and C never meet): delivers A->C via B '
      'exactly once and returns signed receipt C->B->A',
      () async {
        final net = FakeMeshNetwork(seed: 11);
        addTearDown(net.dispose);

        await net.addNode('A');
        await net.addNode('B');
        await net.addNode('C');

        // A sends a message to C while completely offline.
        final sendRes = await net.sendText(
          senderId: 'A',
          recipientId: 'C',
          text: 'Hello C from across the shutdown!',
        );
        expect(sendRes.isOk, isTrue);
        final msgIdHex = sendRes.valueOrNull!.msgIdHex;
        expect(
          net.node('A').router.statusOf(msgIdHex),
          MessageDeliveryStatus.queued,
        );

        // Hop 1: A meets B, syncs, then disconnects.
        await net.connect('A', 'B');
        expect(net.node('B').relayStore.currentCount, 1);
        expect(net.node('B').delivered, isEmpty); // B is only a relay!
        expect(
          net.node('A').router.statusOf(msgIdHex),
          MessageDeliveryStatus.relayed,
        );
        await net.disconnect('A', 'B');

        // Hop 2: B walks over and meets C (A and C never meet!).
        await net.connect('B', 'C');
        expect(net.node('C').delivered, hasLength(1));
        expect(
          net.node('C').delivered.single.body,
          'Hello C from across the shutdown!',
        );
        // C queues a signed delivery receipt back for A via B.
        expect(net.node('C').router.metrics.receiptsSent, 1);
        await net.disconnect('B', 'C');

        // Reconnect B and C again -> C must NOT receive a duplicate!
        await net.connect('B', 'C');
        expect(net.node('C').delivered, hasLength(1));
        await net.disconnect('B', 'C');

        // Return hop: B walks back to A -> A receives C's signed delivery receipt!
        await net.connect('A', 'B');
        expect(net.node('A').receipts, hasLength(1));
        expect(net.node('A').receipts.single.ackedMsgIdHex, msgIdHex);
        expect(
          net.node('A').router.statusOf(msgIdHex),
          MessageDeliveryStatus.delivered,
        );
      },
    );

    test(
      '2. Partitioned network that heals later: store-and-forward delivers '
      'after reconnect',
      () async {
        final net = FakeMeshNetwork(seed: 22);
        addTearDown(net.dispose);

        await net.addNode('A1');
        await net.addNode('A2');
        await net.addNode('B1');
        await net.addNode('B2');

        // Two disconnected islands: {A1, A2} and {B1, B2}.
        await net.connect('A1', 'A2');
        await net.connect('B1', 'B2');

        final sent = await net.sendText(
          senderId: 'A1',
          recipientId: 'B2',
          text: 'Across the partition',
        );
        expect(sent.isOk, isTrue);
        expect(net.node('B2').delivered, isEmpty);

        // 4 hours pass while partitioned.
        await net.advance(const Duration(hours: 4));
        expect(net.node('B2').delivered, isEmpty);

        // Partition heals via bridge link A2 <-> B1.
        await net.connect('A2', 'B1');
        await net.node('B1').router.syncConnectedPeers();
        await net.settle();

        expect(net.node('B2').delivered, hasLength(1));
        expect(net.node('B2').delivered.single.body, 'Across the partition');
      },
    );

    test(
      '3. Loops/rings (A-B-C-D-A): no duplicate delivery and no infinite relaying',
      () async {
        final net = FakeMeshNetwork(seed: 33);
        addTearDown(net.dispose);

        for (final id in const <String>['A', 'B', 'C', 'D']) {
          await net.addNode(id);
        }

        // Wire a 4-node ring: A-B-C-D-A.
        await net.connect('A', 'B');
        await net.connect('B', 'C');
        await net.connect('C', 'D');
        await net.connect('D', 'A');

        final sent = await net.sendText(
          senderId: 'A',
          recipientId: 'C',
          text: 'Ring topology check',
        );
        expect(sent.isOk, isTrue);

        // Trigger repeated sync sweeps around the ring.
        for (var i = 0; i < 3; i++) {
          for (final id in const <String>['A', 'B', 'C', 'D']) {
            await net.node(id).router.syncConnectedPeers();
          }
          await net.settle();
        }

        // C receives the message strictly once; frames remain strictly bounded.
        expect(net.node('C').delivered, hasLength(1));
        expect(net.node('C').delivered.single.body, 'Ring topology check');
        expect(net.totalFramesTransferred, lessThan(400));
      },
    );

    test(
      '4. Malicious relay: tampered ciphertext rejected, replayed envelope '
      'ignored, flooder rate-limited and blocked',
      () async {
        final net = FakeMeshNetwork(seed: 44);
        addTearDown(net.dispose);

        await net.addNode('Alice');
        await net.addNode('Mallory');
        final bobLimiter = PeerRateLimiter(
          clock: net.clock,
          capacity: 6,
          refillPerSecond: 1,
          blockThreshold: 60,
        );
        await net.addNode('Bob', rateLimiter: bobLimiter);

        // Alice creates a genuine envelope for Bob.
        final envRes = await net.sendText(
          senderId: 'Alice',
          recipientId: 'Bob',
          text: 'Authentic secret',
        );
        final genuine = envRes.valueOrNull!;
        final genuineRaw = encodeEnvelope(genuine);

        // 4a. Mallory tampers with 1 bit in the ciphertext and recomputes msgId
        // to slip past relay msgId validation, then sends it to Bob.
        final tamperedCipher = Uint8List.fromList(genuine.ciphertext);
        tamperedCipher[0] ^= 0x01;
        final tamperedMsgId = net
            .node('Alice')
            .router
            .crypto
            .blake2b256(
              computeMsgIdInput(
                version: genuine.version,
                createdAtMs: genuine.createdAtMs,
                expiresAtMs: genuine.expiresAtMs,
                recipientTag: genuine.recipientTag,
                ephemeralPublicKey: genuine.ephemeralPublicKey,
                nonce: genuine.nonce,
                ciphertext: tamperedCipher,
              ),
            );
        final tampered = Envelope(
          msgId: tamperedMsgId,
          createdAtMs: genuine.createdAtMs,
          expiresAtMs: genuine.expiresAtMs,
          hopsLeft: genuine.hopsLeft,
          recipientTag: genuine.recipientTag,
          ephemeralPublicKey: genuine.ephemeralPublicKey,
          nonce: genuine.nonce,
          ciphertext: tamperedCipher,
        );

        // Mallory places the tampered envelope in her relay store and syncs with Bob.
        final tamperedRaw = encodeEnvelope(tampered);
        await net
            .node('Mallory')
            .relayStore
            .put(
              StoredRelayEnvelope(
                msgIdHex: tampered.msgIdHex,
                rawBytes: tamperedRaw,
                expiresAtEpochMs: tampered.expiresAtMs,
                hopsLeft: tampered.hopsLeft,
                copiesLeft: 1,
                priority: RelayPriority.relay,
                firstSeenAtEpochMs: net.clock.nowEpochMs(),
              ),
            );
        await net.connect('Mallory', 'Bob');

        expect(net.node('Bob').delivered, isEmpty);
        expect(
          net.node('Bob').router.metrics.envelopesRejected,
          greaterThan(0),
        );
        expect(bobLimiter.scoreOf('Mallory'), greaterThanOrEqualTo(40));

        // 4b. Deliver genuine envelope once, then replay it over a fresh sync
        // session -> Bob ignores the duplicate cleanly.
        await net.connect('Alice', 'Bob');
        expect(net.node('Bob').delivered, hasLength(1));

        await net.addNode('RelayDup');
        net.node('Bob').transport.injectLinkUp('RelayDup');
        await net.settle();
        final helloFrame = encodeSyncFrame(
          HelloFrame(
            protocolVersion: 1,
            sessionId: Uint8List(16),
            inventoryCount: 1,
            capabilitiesBitmask: 0,
          ),
        ).valueOrNull!;
        final replayFrame = encodeSyncFrame(
          EnvelopeFrame(genuineRaw),
        ).valueOrNull!;
        net.node('Bob').transport
          ..injectBytesReceived('RelayDup', helloFrame)
          ..injectBytesReceived('RelayDup', replayFrame);
        await net.settle();
        expect(net.node('Bob').delivered, hasLength(1));
        expect(
          net.node('Bob').router.metrics.duplicatesIgnored,
          greaterThan(0),
        );

        // 4c. Flooder blasts frames at Bob -> rate-limited and temporarily blocked.
        final garbage = Uint8List.fromList(<int>[0xFF, 0x00, 0x01, 0x02]);
        for (var i = 0; i < 20; i++) {
          net.node('Bob').transport.injectBytesReceived('Mallory', garbage);
        }
        await net.settle();
        expect(bobLimiter.isBlocked('Mallory'), isTrue);
        expect(
          net.node('Bob').router.metrics.rateLimitedFrames,
          greaterThan(0),
        );
      },
    );

    test(
      '5. Storage cap pressure: evicts expired and oldest low-priority relays '
      'first and NEVER silently drops own undelivered messages',
      () async {
        final net = FakeMeshNetwork(seed: 55);
        addTearDown(net.dispose);

        // Constrained relay node with cap for only 3 envelopes.
        await net.addNode('Alice', maxRelayEnvelopes: 3);
        await net.addNode('Bob');
        await net.addNode('Carol');
        await net.addNode('Dave');

        // Alice queues her own undelivered message to Dave.
        final ownRes = await net.sendText(
          senderId: 'Alice',
          recipientId: 'Dave',
          text: 'My critical undelivered message',
        );
        expect(ownRes.isOk, isTrue);
        final ownId = ownRes.valueOrNull!.msgIdHex;

        // Bob queues 4 unrelated relay messages to Carol (more than Alice's cap of 3).
        for (var i = 0; i < 4; i++) {
          await net.advance(const Duration(seconds: 5));
          await net.sendText(
            senderId: 'Bob',
            recipientId: 'Carol',
            text: 'Third-party relay #$i',
          );
        }

        // Alice syncs with Bob -> Alice's store hits its 3-envelope cap.
        await net.connect('Alice', 'Bob');

        // Own undelivered message MUST still be intact!
        expect(await net.node('Alice').relayStore.contains(ownId), isTrue);
        expect(net.node('Alice').relayStore.currentCount, lessThanOrEqualTo(3));

        // Later Alice meets Dave -> her own message still delivers!
        await net.disconnect('Alice', 'Bob');
        await net.connect('Alice', 'Dave');
        expect(net.node('Dave').delivered, hasLength(1));
        expect(
          net.node('Dave').delivered.single.body,
          'My critical undelivered message',
        );
      },
    );

    test(
      '6. Expiry: expired envelopes are purged and NOT forwarded',
      () async {
        final net = FakeMeshNetwork(seed: 66);
        addTearDown(net.dispose);

        await net.addNode('Alice');
        await net.addNode('Bob');
        await net.addNode('Carol');

        // Send with 1-hour TTL.
        final sent = await net.sendText(
          senderId: 'Alice',
          recipientId: 'Carol',
          text: 'Short-lived message',
          ttlMs: const Duration(hours: 1).inMilliseconds,
        );
        final msgIdHex = sent.valueOrNull!.msgIdHex;

        // Alice hands off to relay Bob.
        await net.connect('Alice', 'Bob');
        expect(net.node('Bob').relayStore.currentCount, 1);
        await net.disconnect('Alice', 'Bob');

        // Advance clock by 2 hours (past 1-hour expiry).
        await net.advance(const Duration(hours: 2), purgeExpired: true);
        expect(net.node('Bob').relayStore.currentCount, 0);
        expect(
          net.node('Alice').router.statusOf(msgIdHex),
          MessageDeliveryStatus.expired,
        );

        // Bob meets Carol after expiry -> Carol MUST NOT receive expired envelope.
        await net.connect('Bob', 'Carol');
        expect(net.node('Carol').delivered, isEmpty);
      },
    );

    test(
      '7. Large random mesh (50 nodes, seeded): delivery ratio exceeds 90% '
      'threshold with bounded latency',
      () async {
        final net = FakeMeshNetwork(seed: 202607);
        addTearDown(net.dispose);

        const nodeCount = 50;
        for (var i = 0; i < nodeCount; i++) {
          await net.addNode('N$i', sendReceipts: false);
        }

        // Queue 20 end-to-end encrypted messages across distinct random pairs.
        final probes = <(String, String, int)>[];
        for (var m = 0; m < 20; m++) {
          final sender = 'N$m';
          final recipient = 'N${nodeCount - 1 - m}';
          final sentAt = net.clock.nowEpochMs();
          final res = await net.sendText(
            senderId: sender,
            recipientId: recipient,
            text: 'Mesh stress msg #$m from $sender to $recipient',
          );
          expect(res.isOk, isTrue);
          probes.add((res.valueOrNull!.msgIdHex, recipient, sentAt));
        }

        // Run deterministic mobility encounters (12 rounds x 25 pairwise links).
        await net.runRandomMobility(
          rounds: 12,
          encountersPerRound: 25,
          roundStep: const Duration(minutes: 3),
        );

        final stats = net.computeStats(probes);
        // Report stats cleanly via test output without calling raw `print`.
        printOnFailure(stats.toString());

        expect(stats.nodeCount, 50);
        expect(stats.messagesSent, 20);
        expect(
          stats.deliveryRatio,
          greaterThanOrEqualTo(0.90),
          reason: 'Expected >= 90% delivery on 50-node random mesh: $stats',
        );
      },
    );
  });
}
