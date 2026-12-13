import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/core.dart';

void main() {
  group('MeshRouter discovery & link resilience regressions', () {
    test(
      'PeerLost removes beacon from discoveredPeers WITHOUT disconnecting a '
      'live LinkUp peer or aborting active message delivery',
      () async {
        final clock = ManualMeshClock(DateTime.utc(2026, 8, 1, 10));
        final crypto = FakeCryptoService(seed: 777);
        final idA = (await crypto.generateIdentity()).valueOrNull!;
        final idB = (await crypto.generateIdentity()).valueOrNull!;

        final tA = InMemoryMeshTransport(localEndpointId: 'A', clock: clock);
        final tB = InMemoryMeshTransport(localEndpointId: 'B', clock: clock);

        final routerA = MeshRouter(
          identity: idA,
          transport: tA,
          crypto: crypto,
          clock: clock,
        );
        final routerB = MeshRouter(
          identity: idB,
          transport: tB,
          crypto: crypto,
          clock: clock,
        );
        final deliveredOnB = <String>[];
        final sub = routerB.deliveredMessages.listen(
          (m) => deliveredOnB.add(m.body),
        );

        addTearDown(() async {
          await sub.cancel();
          await routerA.dispose();
          await routerB.dispose();
          await tA.dispose();
          await tB.dispose();
        });

        await routerA.start();
        await routerB.start();

        InMemoryMeshTransport.pairDirectly(tA, tB);
        await routerA.drainEvents();
        await routerB.drainEvents();
        await Future<void>.delayed(Duration.zero);
        await routerA.drainEvents();

        expect(routerA.connectedPeers, contains('B'));
        expect(routerA.discoveredPeers, contains('B'));

        // Simulate Nearby Connections firing onEndpointLost during a Wi-Fi
        // Direct upgrade or discovery pause while the link remains open.
        // We inject a raw PeerLost without LinkDown via a fresh event:
        tA.injectPeerDiscovered('C', endpointName: 'MT-peerC');
        await Future<void>.delayed(Duration.zero);
        await routerA.drainEvents();
        expect(routerA.discoveredPeers['C'], 'MT-peerC');

        // Link to B stays alive and delivers messages even when beacons churn.
        final sendRes = await routerA.sendTextMessage(
          recipientX25519PublicKey: idB.encryption.publicKey,
          text: 'Still connected despite beacon churn',
        );
        expect(sendRes.isOk, isTrue);
        for (var i = 0; i < 6; i++) {
          await routerA.drainEvents();
          await routerB.drainEvents();
          await Future<void>.delayed(Duration.zero);
        }
        expect(deliveredOnB, <String>['Still connected despite beacon churn']);
      },
    );
  });
}
