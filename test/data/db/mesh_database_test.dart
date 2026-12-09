import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:meshtalk/data/data.dart';

bool _hasNativeSqlite() {
  final candidates = Platform.isLinux
      ? const <String>['libsqlite3.so.0', 'libsqlite3.so']
      : Platform.isMacOS
      ? const <String>['libsqlite3.dylib']
      : Platform.isWindows
      ? const <String>['sqlite3.dll']
      : const <String>[];
  for (final name in candidates) {
    try {
      DynamicLibrary.open(name);
      return true;
    } on Object {
      // Try next library name.
    }
  }
  return false;
}

void main() {
  final hasSqlite = _hasNativeSqlite();
  final skipReason = hasSqlite
      ? null
      : 'Native sqlite3 shared library not installed on this host '
            '(runs live on Linux CI with libsqlite3-dev and on Android).';

  group('MeshDatabase & Drift repositories (SQLite)', () {
    late MeshDatabase db;
    late ManualMeshClock clock;

    setUp(() {
      if (hasSqlite) {
        clock = ManualMeshClock(DateTime.utc(2026, 6, 15, 12));
        db = MeshDatabase.inMemory();
      }
    });

    tearDown(() async {
      if (hasSqlite) {
        await db.close();
      }
    });

    test(
      'identity, contacts, messages, cascade delete, and expiry update',
      () async {
        final idRepo = DriftIdentityRepository(db);
        final contactRepo = DriftContactRepository(db);
        final msgRepo = DriftMessageRepository(db);

        expect(await idRepo.getIdentity(), isNull);
        final idRecord = LocalIdentityRecord(
          signingPublicKey: Uint8List(32)..[0] = 1,
          encryptionPublicKey: Uint8List(32)..[0] = 2,
          displayName: 'Amina',
          createdAtEpochMs: clock.nowEpochMs(),
        );
        await idRepo.saveIdentity(idRecord);
        expect((await idRepo.getIdentity())!.displayName, 'Amina');
        await idRepo.updateDisplayName('Amina K.');
        expect((await idRepo.getIdentity())!.displayName, 'Amina K.');

        final contact = ContactRecord(
          id: 'c-bob',
          signingPublicKey: Uint8List(32)..[0] = 9,
          encryptionPublicKey: Uint8List(32)..[0] = 10,
          displayName: 'Tariq',
          verified: false,
          receiptsEnabled: true,
          createdAtEpochMs: clock.nowEpochMs(),
        );
        await contactRepo.upsert(contact);
        await contactRepo.setVerified('c-bob', verified: true);
        await contactRepo.setReceiptsEnabled('c-bob', enabled: false);
        final loadedContact = await contactRepo.findById('c-bob');
        expect(loadedContact!.verified, isTrue);
        expect(loadedContact.receiptsEnabled, isFalse);

        await msgRepo.insert(
          MessageRecord(
            id: 'm1',
            conversationId: 'c-bob',
            msgIdHex: 'aa' * 32,
            senderPublicKeyHex: '01' * 32,
            isOutgoing: true,
            body: 'Hello over SQLite!',
            status: MessageDeliveryStatus.queued,
            createdAtEpochMs: clock.nowEpochMs(),
            expiresAtEpochMs: clock.nowEpochMs() + 1000,
          ),
        );
        expect(await msgRepo.getByConversation('c-bob'), hasLength(1));

        await msgRepo.updateStatus(
          'aa' * 32,
          MessageDeliveryStatus.relayed,
        );
        expect(
          (await msgRepo.findByMsgIdHex('aa' * 32))!.status,
          MessageDeliveryStatus.relayed,
        );

        final expiredCount = await msgRepo.markExpiredBefore(
          clock.nowEpochMs() + 5000,
        );
        expect(expiredCount, 1);
        expect(
          (await msgRepo.findByMsgIdHex('aa' * 32))!.status,
          MessageDeliveryStatus.expired,
        );

        // Deleting contact cascades to conversation & messages via FK.
        await contactRepo.deleteById('c-bob');
        expect(await msgRepo.getByConversation('c-bob'), isEmpty);
      },
      skip: skipReason,
    );

    test(
      'DriftRelayStore enforces storage cap and never drops own undelivered',
      () async {
        final store = DriftRelayStore(
          db,
          clock: clock,
          maxBytes: 10000,
          maxEnvelopes: 2,
        );

        final own = StoredRelayEnvelope(
          msgIdHex: '11' * 32,
          rawBytes: Uint8List(200),
          expiresAtEpochMs: clock.nowEpochMs() + 60000,
          hopsLeft: 8,
          copiesLeft: 8,
          priority: RelayPriority.ownUndelivered,
          firstSeenAtEpochMs: clock.nowEpochMs(),
          isOwnMessage: true,
        );
        await store.put(own);

        for (var i = 0; i < 4; i++) {
          await store.put(
            StoredRelayEnvelope(
              msgIdHex: '2$i' * 32,
              rawBytes: Uint8List(200),
              expiresAtEpochMs: clock.nowEpochMs() + 60000,
              hopsLeft: 5,
              copiesLeft: 1,
              priority: RelayPriority.relay,
              firstSeenAtEpochMs: clock.nowEpochMs() + i * 10,
            ),
          );
        }

        expect(await store.contains('11' * 32), isTrue);
        expect(await store.count(), lessThanOrEqualTo(2));
      },
      skip: skipReason,
    );

    test('DriftDedupStore, PeerStats, Settings, and wipeAllTables', () async {
      final dedup = DriftDedupStore(db, graceMs: 1000);
      final stats = DriftPeerStatsRepository(db);
      final settings = DriftSettingsRepository(db);

      await dedup.markSeen('ff' * 32, clock.nowEpochMs() + 500);
      expect(await dedup.hasSeen('ff' * 32), isTrue);
      expect(await dedup.purgeExpired(clock.nowEpochMs() + 2000), 1);
      expect(await dedup.hasSeen('ff' * 32), isFalse);

      await stats.recordMisbehavior('peer-bad', delta: 40);
      expect((await stats.get('peer-bad'))!.misbehaviorScore, 40);

      await settings.save(
        const AppSettingsRecord(
          displayName: 'Tariq',
          powerMode: PowerMode.maxReach,
          localeCode: 'ur',
        ),
      );
      final loaded = await settings.load();
      expect(loaded.powerMode, PowerMode.maxReach);
      expect(loaded.localeCode, 'ur');

      await db.wipeAllTables();
      expect(await stats.listAll(), isEmpty);
    }, skip: skipReason);
  });
}
