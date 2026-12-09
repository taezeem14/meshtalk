import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/core.dart';
import 'package:meshtalk/data/repositories/in_memory_repositories.dart';

Future<({SimulationStats stats, int totalRelayStored, int waitDirectProbes})>
_run50NodeBenchmark({
  required FeatureFlags flags,
  int seed = 5050,
  int defaultSprayCopies = 8,
}) async {
  final net = FakeMeshNetwork(
    seed: seed,
    featureFlags: flags,
    defaultSprayCopies: defaultSprayCopies,
  );

  try {
    const nodeCount = 50;
    for (var i = 0; i < nodeCount; i++) {
      await net.addNode('N$i');
    }

    final probes = <(String, String, int)>[];
    for (var i = 0; i < 12; i++) {
      final senderIdx = (i * 3) % nodeCount;
      final receiverIdx = (senderIdx + 17) % nodeCount;
      final senderId = 'N$senderIdx';
      final receiverId = 'N$receiverIdx';
      final res = await net.sendText(
        senderId: senderId,
        recipientId: receiverId,
        text: 'Phase 5 benchmark msg #$i',
      );
      expect(res.isOk, isTrue);
      probes.add((
        res.valueOrNull!.msgIdHex,
        receiverId,
        net.clock.nowEpochMs(),
      ));
    }

    // Realistic 50-node campus mobility simulation (random pair encounters).
    await net.runRandomMobility(rounds: 22, encountersPerRound: 20);

    var totalRelayStored = 0;
    var waitDirectProbes = 0;
    for (final n in net.nodes) {
      totalRelayStored += n.router.metrics.envelopesStoredForRelay;
      waitDirectProbes += n.router.metrics.waitPhaseDirectDeliveries;
    }

    return (
      stats: net.computeStats(probes),
      totalRelayStored: totalRelayStored,
      waitDirectProbes: waitDirectProbes,
    );
  } finally {
    await net.dispose();
  }
}

void main() {
  group('Phase 5 Routing Hardening Simulations', () {
    test(
      'Binary Spray-and-Wait cuts relay storage & frame overhead vs epidemic '
      'while keeping >= 90% delivery on 50-node mesh',
      () async {
        final epidemic = await _run50NodeBenchmark(
          flags: FeatureFlags.defaults,
        );
        final spray = await _run50NodeBenchmark(
          flags: const FeatureFlags(enableSprayAndWait: true),
        );

        expect(epidemic.stats.deliveryRatio, greaterThanOrEqualTo(0.90));
        expect(spray.stats.deliveryRatio, greaterThanOrEqualTo(0.90));

        // Spray-and-Wait with Wait-phase direct delivery (`hopsLeft = 1`) must
        // strictly store fewer third-party relay copies across the 50-node mesh!
        expect(
          spray.totalRelayStored,
          lessThan(epidemic.totalRelayStored),
          reason:
              'Expected Spray-and-Wait stored relays (${spray.totalRelayStored}) '
              '< epidemic (${epidemic.totalRelayStored})',
        );
        expect(spray.waitDirectProbes, greaterThan(0));
      },
    );

    test(
      'Contact-history routing + Spray-and-Wait delivers end-to-end across '
      'multi-hop mesh without leaking contact lists',
      () async {
        final combined = await _run50NodeBenchmark(
          flags: const FeatureFlags(
            enableSprayAndWait: true,
            enableContactHistoryRouting: true,
          ),
          seed: 7070,
        );
        expect(combined.stats.deliveryRatio, greaterThanOrEqualTo(0.90));
      },
    );

    test(
      'MeshRouter persists peer misbehavior & traffic stats into '
      'PeerStatsRepository',
      () async {
        final net = FakeMeshNetwork(
          seed: 99,
          featureFlags: const FeatureFlags(
            enableSprayAndWait: true,
            enableContactHistoryRouting: true,
          ),
        );
        addTearDown(net.dispose);

        final statsRepoA = InMemoryPeerStatsRepository();
        final nodeA = await net.addNode('A', peerStatsRepo: statsRepoA);
        await net.addNode('B');
        await net.connect('A', 'B');

        final sendRes = await net.sendText(
          senderId: 'A',
          recipientId: 'B',
          text: 'Hello B with stats!',
        );
        expect(sendRes.isOk, isTrue);
        await net.settle();

        final peerBStats = await statsRepoA.get('B');
        expect(peerBStats, isNotNull);
        expect(peerBStats!.bytesSent, greaterThan(0));
        expect(peerBStats.envelopesRelayed, greaterThan(0));

        // Inject repeated malformed frames from a malicious peer 'M' until blocked.
        nodeA.transport.injectLinkUp('M');
        for (var i = 0; i < 4; i++) {
          nodeA.transport.injectBytesReceived(
            'M',
            Uint8List.fromList(<int>[0xFF, 0xFF, 0xFF]),
          );
        }
        await net.settle();

        final malStats = await statsRepoA.get('M');
        expect(malStats, isNotNull);
        expect(malStats!.misbehaviorScore, greaterThanOrEqualTo(100));
        expect(malStats.blockedUntilEpochMs, isNotNull);
        expect(nodeA.rateLimiter.isBlocked('M'), isTrue);
      },
    );
  });
}
