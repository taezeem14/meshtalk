import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/core/sim/in_memory_transport.dart';

void main() {
  group('InMemoryMeshTransport', () {
    test('supports direct pairing, message delivery, and disconnect', () async {
      final a = InMemoryMeshTransport(localEndpointId: 'node-a');
      final b = InMemoryMeshTransport(localEndpointId: 'node-b');
      addTearDown(() async {
        await a.dispose();
        await b.dispose();
      });

      final bEvents = <TransportEvent>[];
      final sub = b.events.listen(bEvents.add);
      addTearDown(sub.cancel);

      expect((await a.start(powerMode: PowerMode.balanced)).isOk, isTrue);
      expect((await b.start(powerMode: PowerMode.maxReach)).isOk, isTrue);
      expect(a.health, TransportHealth.running);
      expect(b.powerMode, PowerMode.maxReach);

      InMemoryMeshTransport.pairDirectly(a, b);
      expect(a.connectedPeers, contains('node-b'));
      expect(b.connectedPeers, contains('node-a'));

      final sendRes = await a.sendBytes(
        'node-b',
        Uint8List.fromList(<int>[1, 2, 3, 4]),
      );
      expect(sendRes.isOk, isTrue);
      await Future<void>.delayed(Duration.zero);

      final received = bEvents.whereType<BytesReceived>().toList();
      expect(received, hasLength(1));
      expect(received.first.peerId, 'node-a');
      expect(received.first.payload, Uint8List.fromList(<int>[1, 2, 3, 4]));

      await a.disconnectPeer('node-b');
      expect(a.connectedPeers, isEmpty);
      expect(b.connectedPeers, isEmpty);
    });

    test('fails cleanly when stopped, disconnected, or disposed', () async {
      final t = InMemoryMeshTransport(localEndpointId: 'node-x');
      final sendStopped = await t.sendBytes('node-y', Uint8List(4));
      expect(sendStopped.isErr, isTrue);

      await t.start(powerMode: PowerMode.low);
      expect((await t.setPowerMode(PowerMode.balanced)).isOk, isTrue);

      final sendDisconnected = await t.sendBytes('node-y', Uint8List(4));
      expect(sendDisconnected.isErr, isTrue);

      t
        ..injectPeerDiscovered('node-y')
        ..injectLinkUp('node-y')
        ..injectHealth(TransportHealth.bluetoothOff, detail: 'off');
      expect(t.health, TransportHealth.bluetoothOff);

      t.injectPeerLost('node-y');
      expect(t.discoveredPeers, isEmpty);

      await t.dispose();
      expect((await t.start(powerMode: PowerMode.low)).isErr, isTrue);
      expect((await t.setPowerMode(PowerMode.low)).isErr, isTrue);
    });
  });
}
