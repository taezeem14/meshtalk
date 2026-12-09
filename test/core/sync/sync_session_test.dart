import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/fake_crypto_service.dart';
import 'package:meshtalk/core/models/sync_frame.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/sync/sync_session.dart';

void main() {
  late FakeCryptoService crypto;

  setUp(() {
    crypto = FakeCryptoService(seed: 101);
  });

  Uint8List makeId(int n) {
    final data = Uint8List(4);
    ByteData.sublistView(data).setUint32(0, n);
    return crypto.blake2b256(data);
  }

  String toHex(Uint8List bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  group('SyncSession', () {
    test('completes exact-list bidirectional handshake cleanly', () {
      final a = SyncSession(
        peerId: 'b',
        localSessionId: crypto.randomBytes(16),
        hashFn: crypto.blake2b256,
      );
      final b = SyncSession(
        peerId: 'a',
        localSessionId: crypto.randomBytes(16),
        hashFn: crypto.blake2b256,
      );

      final id1 = makeId(1);
      final id2 = makeId(2);
      final id3 = makeId(3);
      final aInv = <Uint8List>[id1, id2];
      final bInv = <Uint8List>[id2, id3];
      final aSet = aInv.map(toHex).toSet();
      final bSet = bInv.map(toHex).toSet();

      // Both start by sending HELLO
      final aHello = a.start(localInventoryCount: aInv.length);
      final bHello = b.start(localInventoryCount: bInv.length);
      expect(a.state, SyncSessionState.helloSent);
      expect(b.state, SyncSessionState.helloSent);

      // Exchange HELLO -> emit INVENTORY
      final aInvStep = a.onFrame(
        bHello.outboundFrames.single,
        localActiveMsgIds: aInv,
        hasLocalOrSeen: aSet.contains,
      );
      final bInvStep = b.onFrame(
        aHello.outboundFrames.single,
        localActiveMsgIds: bInv,
        hasLocalOrSeen: bSet.contains,
      );
      expect(a.state, SyncSessionState.inventoryExchanged);
      expect(b.state, SyncSessionState.inventoryExchanged);
      expect(aInvStep.outboundFrames.single, isA<InventoryFrame>());

      // Exchange INVENTORY -> emit WANT (only missing IDs!)
      final aWantStep = a.onFrame(
        bInvStep.outboundFrames.single,
        localActiveMsgIds: aInv,
        hasLocalOrSeen: aSet.contains,
      );
      final bWantStep = b.onFrame(
        aInvStep.outboundFrames.single,
        localActiveMsgIds: bInv,
        hasLocalOrSeen: bSet.contains,
      );
      final aWant = aWantStep.outboundFrames.single as WantFrame;
      final bWant = bWantStep.outboundFrames.single as WantFrame;
      expect(aWant.msgIds.map(toHex), <String>[toHex(id3)]);
      expect(bWant.msgIds.map(toHex), <String>[toHex(id1)]);

      // Exchange WANT -> peers know what to transmit
      final aSendList = a.onFrame(
        bWant,
        localActiveMsgIds: aInv,
        hasLocalOrSeen: aSet.contains,
      );
      final bSendList = b.onFrame(
        aWant,
        localActiveMsgIds: bInv,
        hasLocalOrSeen: bSet.contains,
      );
      expect(aSendList.requestedByPeerMsgIdHexes, <String>[toHex(id1)]);
      expect(bSendList.requestedByPeerMsgIdHexes, <String>[toHex(id3)]);

      // Complete both sides with DONE
      final aDone = a.markLocalDone();
      final bDone = b.markLocalDone();
      a.onFrame(
        bDone.outboundFrames.single,
        localActiveMsgIds: aInv,
        hasLocalOrSeen: aSet.contains,
      );
      b.onFrame(
        aDone.outboundFrames.single,
        localActiveMsgIds: bInv,
        hasLocalOrSeen: bSet.contains,
      );
      expect(a.state, SyncSessionState.completed);
      expect(b.state, SyncSessionState.completed);
      expect(a.isTerminal, isTrue);
    });

    test('switches to Bloom filter when inventory exceeds 128 items', () {
      final a = SyncSession(
        peerId: 'b',
        localSessionId: crypto.randomBytes(16),
        hashFn: crypto.blake2b256,
      );
      final b = SyncSession(
        peerId: 'a',
        localSessionId: crypto.randomBytes(16),
        hashFn: crypto.blake2b256,
      );

      final bigInv = List<Uint8List>.generate(160, makeId);
      final extraId = makeId(999);
      final aInv = <Uint8List>[extraId, ...bigInv.take(5)];

      final aHello = a.start(localInventoryCount: aInv.length);
      final bHello = b.start(localInventoryCount: bigInv.length);

      final bInvStep = b.onFrame(
        aHello.outboundFrames.single,
        localActiveMsgIds: bigInv,
        hasLocalOrSeen: (_) => false,
      );
      a.onFrame(
        bHello.outboundFrames.single,
        localActiveMsgIds: aInv,
        hasLocalOrSeen: (_) => false,
      );

      final bloomFrame = bInvStep.outboundFrames.single as InventoryFrame;
      expect(bloomFrame.mode, InventoryMode.bloomFilter);

      // Node A tests its inventory against B's Bloom filter and detects extraId
      final aStep = a.onFrame(
        bloomFrame,
        localActiveMsgIds: aInv,
        hasLocalOrSeen: (_) => false,
      );
      expect(aStep.requestedByPeerMsgIdHexes, contains(toHex(extraId)));
    });

    test(
      'aborts and penalizes on unsupported version or out-of-order frames',
      () {
        final session = SyncSession(
          peerId: 'malicious',
          localSessionId: crypto.randomBytes(16),
          hashFn: crypto.blake2b256,
        )..start(localInventoryCount: 0);

        final badVersionStep = session.onFrame(
          HelloFrame(
            protocolVersion: 99,
            sessionId: crypto.randomBytes(16),
            inventoryCount: 0,
            capabilitiesBitmask: 0,
          ),
          localActiveMsgIds: const <Uint8List>[],
          hasLocalOrSeen: (_) => false,
        );
        expect(session.state, SyncSessionState.aborted);
        expect(
          badVersionStep.outboundFrames.single,
          const ErrorFrame(SyncErrorCode.unsupportedVersion),
        );

        // Out-of-order DONE before HELLO
        final s2 = SyncSession(
          peerId: 'bad',
          localSessionId: crypto.randomBytes(16),
          hashFn: crypto.blake2b256,
        )..start(localInventoryCount: 0);
        final earlyDone = s2.onFrame(
          const DoneFrame(),
          localActiveMsgIds: const <Uint8List>[],
          hasLocalOrSeen: (_) => false,
        );
        expect(s2.state, SyncSessionState.aborted);
        expect(earlyDone.misbehaviorPenalty, greaterThan(0));
        expect(
          earlyDone.outboundFrames.single,
          const ErrorFrame(SyncErrorCode.unexpectedFrame),
        );
      },
    );

    test('handles remote ERROR frame and passive responder HELLO cleanly', () {
      final responder = SyncSession(
        peerId: 'initiator',
        localSessionId: crypto.randomBytes(16),
        hashFn: crypto.blake2b256,
      );

      // Responder receives HELLO while still in connected state -> replies with HELLO + INVENTORY
      final step = responder.onFrame(
        HelloFrame(
          protocolVersion: ProtocolConstants.protocolVersion,
          sessionId: crypto.randomBytes(16),
          inventoryCount: 0,
          capabilitiesBitmask: 0,
        ),
        localActiveMsgIds: const <Uint8List>[],
        hasLocalOrSeen: (_) => false,
      );
      expect(step.outboundFrames, hasLength(2));
      expect(step.outboundFrames[0], isA<HelloFrame>());
      expect(step.outboundFrames[1], isA<InventoryFrame>());

      // Receiving remote ERROR aborts cleanly
      final errStep = responder.onFrame(
        const ErrorFrame(SyncErrorCode.rateLimited),
        localActiveMsgIds: const <Uint8List>[],
        hasLocalOrSeen: (_) => false,
      );
      expect(responder.state, SyncSessionState.aborted);
      expect(errStep.abortReason, 'remote_error_rateLimited');
    });
  });
}
