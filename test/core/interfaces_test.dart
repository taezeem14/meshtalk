import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/core.dart';
import 'package:meshtalk/transport/transport.dart' as transport_barrel;

void main() {
  final ts = DateTime.utc(2026, 7, 1, 8);

  group('TransportEvent hierarchy', () {
    test('supports equality, hashCode, and safe toString for all variants', () {
      final discovered1 = PeerDiscovered(
        peerId: 'peer-1',
        endpointName: 'ep-1',
        rssi: -55,
        timestampUtc: ts,
      );
      final discovered2 = PeerDiscovered(
        peerId: 'peer-1',
        endpointName: 'ep-1',
        rssi: -55,
        timestampUtc: ts,
      );
      expect(discovered1, equals(discovered1));
      expect(discovered1, equals(discovered2));
      expect(discovered1.hashCode, equals(discovered2.hashCode));
      expect(discovered1.toString(), contains('peer-1'));

      final lost1 = PeerLost(peerId: 'peer-1', timestampUtc: ts);
      final lost2 = PeerLost(peerId: 'peer-1', timestampUtc: ts);
      expect(lost1, equals(lost1));
      expect(lost1, equals(lost2));
      expect(lost1.hashCode, equals(lost2.hashCode));
      expect(lost1.toString(), contains('PeerLost'));

      final up1 = LinkUp(peerId: 'peer-1', timestampUtc: ts);
      final up2 = LinkUp(peerId: 'peer-1', timestampUtc: ts);
      expect(up1, equals(up1));
      expect(up1, equals(up2));
      expect(up1.hashCode, equals(up2.hashCode));
      expect(up1.toString(), contains('LinkUp'));

      final down1 = LinkDown(
        peerId: 'peer-1',
        reason: 'timeout',
        timestampUtc: ts,
      );
      final down2 = LinkDown(
        peerId: 'peer-1',
        reason: 'timeout',
        timestampUtc: ts,
      );
      expect(down1, equals(down1));
      expect(down1, equals(down2));
      expect(down1.hashCode, equals(down2.hashCode));
      expect(down1.toString(), contains('timeout'));

      final payload = Uint8List.fromList(<int>[0xde, 0xad, 0xbe, 0xef]);
      final bytes1 = BytesReceived(
        peerId: 'peer-1',
        payload: payload,
        timestampUtc: ts,
      );
      final bytes2 = BytesReceived(
        peerId: 'peer-1',
        payload: Uint8List.fromList(<int>[0xde, 0xad, 0xbe, 0xef]),
        timestampUtc: ts,
      );
      expect(bytes1, equals(bytes1));
      expect(bytes1, equals(bytes2));
      expect(bytes1.hashCode, equals(bytes2.hashCode));
      expect(bytes1.toString(), contains('bytes: 4'));
      expect(bytes1.toString(), isNot(contains('222')));

      final health1 = HealthChanged(
        health: transport_barrel.TransportHealth.running,
        detail: 'started',
        timestampUtc: ts,
      );
      final health2 = HealthChanged(
        health: TransportHealth.running,
        detail: 'started',
        timestampUtc: ts,
      );
      expect(health1, equals(health1));
      expect(health1, equals(health2));
      expect(health1.hashCode, equals(health2.hashCode));
      expect(health1.toString(), contains('running'));
    });
  });

  group('Repository DTOs', () {
    test('LocalIdentityRecord and ContactRecord redact keys in toString', () {
      final pub1 = Uint8List.fromList(List<int>.filled(32, 0x42));
      final pub2 = Uint8List.fromList(List<int>.filled(32, 0x43));

      final idA = LocalIdentityRecord(
        signingPublicKey: pub1,
        encryptionPublicKey: pub2,
        displayName: 'Amina',
        createdAtEpochMs: 1000,
      );
      final idB = LocalIdentityRecord(
        signingPublicKey: Uint8List.fromList(List<int>.filled(32, 0x42)),
        encryptionPublicKey: Uint8List.fromList(List<int>.filled(32, 0x43)),
        displayName: 'Amina',
        createdAtEpochMs: 1000,
      );
      expect(idA, equals(idA));
      expect(idA, equals(idB));
      expect(idA.hashCode, equals(idB.hashCode));
      expect(idA.toString(), contains('[REDACTED 32B]'));

      final contactA = ContactRecord(
        id: 'c1',
        signingPublicKey: pub1,
        encryptionPublicKey: pub2,
        displayName: 'Zain',
        verified: true,
        receiptsEnabled: true,
        createdAtEpochMs: 2000,
      );
      final contactB = ContactRecord(
        id: 'c1',
        signingPublicKey: Uint8List.fromList(List<int>.filled(32, 0x42)),
        encryptionPublicKey: Uint8List.fromList(List<int>.filled(32, 0x43)),
        displayName: 'Zain',
        verified: true,
        receiptsEnabled: true,
        createdAtEpochMs: 2000,
      );
      expect(contactA, equals(contactA));
      expect(contactA, equals(contactB));
      expect(contactA.hashCode, equals(contactB.hashCode));
      expect(contactA.toString(), contains('[REDACTED 32B]'));
    });

    test('MessageRecord redacts body in toString', () {
      const msg1 = MessageRecord(
        id: 'm1',
        conversationId: 'conv-1',
        msgIdHex: 'abcd',
        senderPublicKeyHex: '1234',
        isOutgoing: true,
        body: 'Top secret offline message',
        status: MessageDeliveryStatus.queued,
        createdAtEpochMs: 100,
        expiresAtEpochMs: 200,
      );
      const msg2 = MessageRecord(
        id: 'm1',
        conversationId: 'conv-1',
        msgIdHex: 'abcd',
        senderPublicKeyHex: '1234',
        isOutgoing: true,
        body: 'Top secret offline message',
        status: MessageDeliveryStatus.queued,
        createdAtEpochMs: 100,
        expiresAtEpochMs: 200,
      );

      expect(msg1, equals(msg1));
      expect(msg1, equals(msg2));
      expect(msg1.hashCode, equals(msg2.hashCode));
      expect(msg1.toString(), isNot(contains('Top secret offline message')));
      expect(msg1.toString(), contains('[REDACTED 26ch]'));
    });

    test(
      'StoredRelayEnvelope, PeerStatRecord, and AppSettingsRecord work cleanly',
      () {
        final env1 = StoredRelayEnvelope(
          msgIdHex: '01020304',
          rawBytes: Uint8List.fromList(<int>[1, 2, 3, 4, 5]),
          expiresAtEpochMs: 9999,
          hopsLeft: 8,
          copiesLeft: 4,
          priority: RelayPriority.ownUndelivered,
          firstSeenAtEpochMs: 100,
          isOwnMessage: true,
        );
        final env2 = StoredRelayEnvelope(
          msgIdHex: '01020304',
          rawBytes: Uint8List.fromList(<int>[1, 2, 3, 4, 5]),
          expiresAtEpochMs: 9999,
          hopsLeft: 8,
          copiesLeft: 4,
          priority: RelayPriority.ownUndelivered,
          firstSeenAtEpochMs: 100,
          isOwnMessage: true,
        );
        expect(env1, equals(env1));
        expect(env1, equals(env2));
        expect(env1.hashCode, equals(env2.hashCode));
        expect(env1.sizeBytes, 5);
        expect(env1.toString(), contains('sizeBytes: 5'));

        const stat1 = PeerStatRecord(
          ephemeralNodeId: 'node-a',
          lastSeenAtEpochMs: 500,
          bytesSent: 120,
          bytesReceived: 240,
          envelopesRelayed: 3,
          misbehaviorScore: 1,
        );
        const stat2 = PeerStatRecord(
          ephemeralNodeId: 'node-a',
          lastSeenAtEpochMs: 500,
          bytesSent: 120,
          bytesReceived: 240,
          envelopesRelayed: 3,
          misbehaviorScore: 1,
        );
        expect(stat1, equals(stat1));
        expect(stat1, equals(stat2));
        expect(stat1.hashCode, equals(stat2.hashCode));
        expect(stat1.toString(), contains('node-a'));

        const settings = AppSettingsRecord();
        final updated = settings.copyWith(
          displayName: 'Tariq',
          powerMode: PowerMode.maxReach,
          localeCode: 'ur',
        );
        final cleared = updated.copyWith(clearLocaleCode: true);

        expect(settings, equals(settings));
        expect(updated.displayName, 'Tariq');
        expect(updated.powerMode, PowerMode.maxReach);
        expect(updated.localeCode, 'ur');
        expect(cleared.localeCode, isNull);
        expect(updated.copyWith(), equals(updated));
        expect(updated.hashCode, equals(updated.copyWith().hashCode));
        expect(updated.toString(), contains('Tariq'));
      },
    );
  });
}
