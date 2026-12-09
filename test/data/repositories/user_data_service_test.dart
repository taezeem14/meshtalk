import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/core.dart';
import 'package:meshtalk/data/data.dart';

void main() {
  group('UserDataExportService & FullWipeService', () {
    test(
      'exports only user data (NEVER relay blobs or private keys) and round-trips',
      () async {
        final identityRepo = InMemoryIdentityRepository();
        final contactRepo = InMemoryContactRepository();
        final msgRepo = InMemoryMessageRepository();
        final settingsRepo = InMemorySettingsRepository();
        final relayStore = InMemoryRelayStore();

        await identityRepo.saveIdentity(
          LocalIdentityRecord(
            signingPublicKey: Uint8List(32)..[0] = 5,
            encryptionPublicKey: Uint8List(32)..[0] = 6,
            displayName: 'Amina',
            createdAtEpochMs: 1000,
          ),
        );
        await contactRepo.upsert(
          ContactRecord(
            id: 'c1',
            signingPublicKey: Uint8List(32)..[0] = 7,
            encryptionPublicKey: Uint8List(32)..[0] = 8,
            displayName: 'Tariq',
            verified: true,
            receiptsEnabled: true,
            createdAtEpochMs: 1100,
          ),
        );
        await msgRepo.insert(
          MessageRecord(
            id: 'm1',
            conversationId: 'c1',
            msgIdHex: 'ab' * 32,
            senderPublicKeyHex: '05' * 32,
            isOutgoing: true,
            body: 'Safe offline hello',
            status: MessageDeliveryStatus.delivered,
            createdAtEpochMs: 1200,
            expiresAtEpochMs: 999999,
          ),
        );
        await relayStore.put(
          StoredRelayEnvelope(
            msgIdHex: 'cd' * 32,
            rawBytes: Uint8List(180),
            expiresAtEpochMs: 999999,
            hopsLeft: 6,
            copiesLeft: 1,
            priority: RelayPriority.relay,
            firstSeenAtEpochMs: 1200,
          ),
        );

        final exporter = UserDataExportService(
          identityRepo: identityRepo,
          contactRepo: contactRepo,
          messageRepo: msgRepo,
          settingsRepo: settingsRepo,
        );

        final jsonStr = await exporter.exportUserDataJson();
        final parsed = jsonDecode(jsonStr) as Map<String, dynamic>;
        expect(parsed['includesPrivateKeys'], isFalse);
        expect(parsed['includesRelayBlobs'], isFalse);
        // Third-party relay msgId MUST NOT appear in exported JSON!
        expect(jsonStr, isNot(contains('cd' * 32)));

        // Import into fresh repositories
        final c2 = InMemoryContactRepository();
        final m2 = InMemoryMessageRepository();
        final s2 = InMemorySettingsRepository();
        final importer = UserDataExportService(
          identityRepo: InMemoryIdentityRepository(),
          contactRepo: c2,
          messageRepo: m2,
          settingsRepo: s2,
        );

        final res = await importer.importUserDataJson(jsonStr);
        expect(res.isOk, isTrue);
        expect(await c2.getAll(), hasLength(1));
        expect(await m2.getByConversation('c1'), hasLength(1));

        expect((await importer.importUserDataJson('{bad json')).isErr, isTrue);
        expect(
          (await importer.importUserDataJson('{"formatVersion":99}')).isErr,
          isTrue,
        );

        await contactRepo.dispose();
        await msgRepo.dispose();
        await settingsRepo.dispose();
        await c2.dispose();
        await m2.dispose();
        await s2.dispose();
      },
    );

    test(
      'FullWipeService leaves zero keys, contacts, messages, relays, or logs',
      () async {
        final crypto = FakeCryptoService(seed: 99);
        final secureKeys = InMemorySecureKeyStore();
        await secureKeys.loadOrCreateIdentity(crypto);

        final identityRepo = InMemoryIdentityRepository();
        final contactRepo = InMemoryContactRepository();
        final msgRepo = InMemoryMessageRepository();
        final relayStore = InMemoryRelayStore();
        final dedupStore = InMemoryDedupStore();
        final peerStats = InMemoryPeerStatsRepository();
        final settingsRepo = InMemorySettingsRepository();
        final logger = RedactedLogger()..info('Test', 'Sensitive event');
        final notifs = NoopLocalNotificationService();
        await notifs.showIncomingMessageNotification(
          senderDisplayName: 'Tariq',
          conversationId: 'c1',
        );

        await identityRepo.saveIdentity(
          LocalIdentityRecord(
            signingPublicKey: Uint8List(32),
            encryptionPublicKey: Uint8List(32),
            displayName: 'Amina',
            createdAtEpochMs: 1,
          ),
        );
        await contactRepo.upsert(
          ContactRecord(
            id: 'c1',
            signingPublicKey: Uint8List(32),
            encryptionPublicKey: Uint8List(32),
            displayName: 'Tariq',
            verified: true,
            receiptsEnabled: true,
            createdAtEpochMs: 1,
          ),
        );

        final wipe = FullWipeService(
          secureKeyStore: secureKeys,
          identityRepo: identityRepo,
          contactRepo: contactRepo,
          messageRepo: msgRepo,
          relayStore: relayStore,
          dedupStore: dedupStore,
          peerStatsRepo: peerStats,
          settingsRepo: settingsRepo,
          logger: logger,
          notifications: notifs,
        );

        final res = await wipe.wipeEverything();
        expect(res.isOk, isTrue);
        expect((await secureKeys.loadIdentity()).valueOrNull, isNull);
        expect(await identityRepo.getIdentity(), isNull);
        expect(await contactRepo.getAll(), isEmpty);
        expect(await relayStore.count(), 0);
        expect(logger.entries, isEmpty);
        expect(notifs.shown, isEmpty);

        await contactRepo.dispose();
        await msgRepo.dispose();
        await settingsRepo.dispose();
      },
    );
  });
}
