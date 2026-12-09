import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:meshtalk/core/interfaces/dedup_store.dart';
import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:meshtalk/core/utils/feature_flags.dart';
import 'package:meshtalk/data/db/mesh_database.dart';

String _bytesToHex(Uint8List bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List _hexToBytes(String hex) {
  final out = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

int _priorityToInt(RelayPriority p) => switch (p) {
  RelayPriority.ownUndelivered => 3,
  RelayPriority.receipt => 2,
  RelayPriority.relay => 1,
};

RelayPriority _intToPriority(int v) => switch (v) {
  3 => RelayPriority.ownUndelivered,
  2 => RelayPriority.receipt,
  _ => RelayPriority.relay,
};

/// Drift-backed [IdentityRepository].
final class DriftIdentityRepository implements IdentityRepository {
  DriftIdentityRepository(this._db);

  final MeshDatabase _db;

  @override
  Future<LocalIdentityRecord?> getIdentity() async {
    final row = await (_db.select(
      _db.identityTable,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
    if (row == null) return null;
    return LocalIdentityRecord(
      signingPublicKey: _hexToBytes(row.signingPublicKeyHex),
      encryptionPublicKey: _hexToBytes(row.encryptionPublicKeyHex),
      displayName: row.displayName,
      createdAtEpochMs: row.createdAtEpochMs,
    );
  }

  @override
  Future<void> saveIdentity(LocalIdentityRecord identity) async {
    await _db
        .into(_db.identityTable)
        .insertOnConflictUpdate(
          IdentityTableCompanion.insert(
            id: const Value<int>(1),
            displayName: identity.displayName,
            signingPublicKeyHex: _bytesToHex(identity.signingPublicKey),
            encryptionPublicKeyHex: _bytesToHex(identity.encryptionPublicKey),
            createdAtEpochMs: identity.createdAtEpochMs,
          ),
        );
  }

  @override
  Future<void> updateDisplayName(String displayName) async {
    await (_db.update(_db.identityTable)..where((t) => t.id.equals(1))).write(
      IdentityTableCompanion(displayName: Value<String>(displayName)),
    );
  }

  @override
  Future<void> deleteIdentity() async {
    await _db.delete(_db.identityTable).go();
  }
}

/// Drift-backed [ContactRepository] with automatic conversation creation.
final class DriftContactRepository implements ContactRepository {
  DriftContactRepository(this._db);

  final MeshDatabase _db;

  ContactRecord _map(ContactRow row) => ContactRecord(
    id: row.id,
    signingPublicKey: _hexToBytes(row.signingPublicKeyHex),
    encryptionPublicKey: _hexToBytes(row.encryptionPublicKeyHex),
    displayName: row.displayName,
    verified: row.isVerified,
    receiptsEnabled: row.receiptsEnabled,
    createdAtEpochMs: row.createdAtEpochMs,
  );

  @override
  Future<List<ContactRecord>> getAll() async {
    final rows =
        await (_db.select(
              _db.contactsTable,
            )..orderBy(<OrderingTerm Function(ContactsTable)>[
              (t) => OrderingTerm.asc(t.displayName),
            ]))
            .get();
    return rows.map(_map).toList(growable: false);
  }

  @override
  Stream<List<ContactRecord>> watchAll() {
    return (_db.select(
          _db.contactsTable,
        )..orderBy(<OrderingTerm Function(ContactsTable)>[
          (t) => OrderingTerm.asc(t.displayName),
        ]))
        .watch()
        .map((rows) => rows.map(_map).toList(growable: false));
  }

  @override
  Future<ContactRecord?> findById(String id) async {
    final row = await (_db.select(
      _db.contactsTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<ContactRecord?> findBySigningPublicKey(
    Uint8List signingPublicKey,
  ) async {
    final hex = _bytesToHex(signingPublicKey);
    final row = await (_db.select(
      _db.contactsTable,
    )..where((t) => t.signingPublicKeyHex.equals(hex))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<ContactRecord?> findByEncryptionPublicKey(
    Uint8List encryptionPublicKey,
  ) async {
    final hex = _bytesToHex(encryptionPublicKey);
    final row = await (_db.select(
      _db.contactsTable,
    )..where((t) => t.encryptionPublicKeyHex.equals(hex))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<void> upsert(ContactRecord contact) async {
    await _db.transaction(() async {
      await _db
          .into(_db.contactsTable)
          .insertOnConflictUpdate(
            ContactsTableCompanion.insert(
              id: contact.id,
              displayName: contact.displayName,
              signingPublicKeyHex: _bytesToHex(contact.signingPublicKey),
              encryptionPublicKeyHex: _bytesToHex(contact.encryptionPublicKey),
              isVerified: Value<bool>(contact.verified),
              receiptsEnabled: Value<bool>(contact.receiptsEnabled),
              createdAtEpochMs: contact.createdAtEpochMs,
            ),
          );
      await _db
          .into(_db.conversationsTable)
          .insert(
            ConversationsTableCompanion.insert(
              id: contact.id,
              contactId: contact.id,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    });
  }

  @override
  Future<void> setVerified(String id, {required bool verified}) async {
    await (_db.update(_db.contactsTable)..where((t) => t.id.equals(id))).write(
      ContactsTableCompanion(isVerified: Value<bool>(verified)),
    );
  }

  @override
  Future<void> setReceiptsEnabled(String id, {required bool enabled}) async {
    await (_db.update(_db.contactsTable)..where((t) => t.id.equals(id))).write(
      ContactsTableCompanion(receiptsEnabled: Value<bool>(enabled)),
    );
  }

  @override
  Future<void> deleteById(String id) async {
    await (_db.delete(_db.contactsTable)..where((t) => t.id.equals(id))).go();
  }
}

/// Drift-backed [MessageRepository] with reactive streams and conversation summaries.
final class DriftMessageRepository implements MessageRepository {
  DriftMessageRepository(this._db);

  final MeshDatabase _db;

  MessageRecord _map(MessageRow row) => MessageRecord(
    id: row.id,
    conversationId: row.conversationId,
    msgIdHex: row.msgIdHex,
    senderPublicKeyHex: row.senderPublicKeyHex,
    isOutgoing: row.isOutgoing,
    body: row.body,
    replyToMsgIdHex: row.replyToMsgIdHex,
    status: MessageDeliveryStatus.values.firstWhere(
      (s) => s.name == row.status,
      orElse: () => MessageDeliveryStatus.queued,
    ),
    createdAtEpochMs: row.createdAtEpochMs,
    expiresAtEpochMs: row.expiresAtEpochMs,
    deliveredAtEpochMs: row.deliveredAtEpochMs,
  );

  @override
  Future<List<MessageRecord>> getByConversation(
    String conversationId, {
    int? limit,
    int? offset,
  }) async {
    final query = _db.select(_db.messagesTable)
      ..where((t) => t.conversationId.equals(conversationId))
      ..orderBy(<OrderingTerm Function(MessagesTable)>[
        (t) => OrderingTerm.asc(t.createdAtEpochMs),
      ]);
    if (limit != null) {
      query.limit(limit, offset: offset);
    }
    final rows = await query.get();
    return rows.map(_map).toList(growable: false);
  }

  @override
  Stream<List<MessageRecord>> watchByConversation(String conversationId) {
    final query = _db.select(_db.messagesTable)
      ..where((t) => t.conversationId.equals(conversationId))
      ..orderBy(<OrderingTerm Function(MessagesTable)>[
        (t) => OrderingTerm.asc(t.createdAtEpochMs),
      ]);
    return query.watch().map((rows) => rows.map(_map).toList(growable: false));
  }

  @override
  Future<MessageRecord?> findByMsgIdHex(String msgIdHex) async {
    final row = await (_db.select(
      _db.messagesTable,
    )..where((t) => t.msgIdHex.equals(msgIdHex))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<void> insert(MessageRecord message) async {
    await _db.transaction(() async {
      await _db
          .into(_db.messagesTable)
          .insertOnConflictUpdate(
            MessagesTableCompanion.insert(
              id: message.id,
              conversationId: message.conversationId,
              msgIdHex: message.msgIdHex,
              senderPublicKeyHex: message.senderPublicKeyHex,
              isOutgoing: message.isOutgoing,
              body: message.body,
              replyToMsgIdHex: Value<String?>(message.replyToMsgIdHex),
              status: message.status.name,
              createdAtEpochMs: message.createdAtEpochMs,
              expiresAtEpochMs: message.expiresAtEpochMs,
              deliveredAtEpochMs: Value<int?>(message.deliveredAtEpochMs),
            ),
          );
      final preview = message.body.length > 80
          ? '${message.body.substring(0, 80)}…'
          : message.body;
      await (_db.update(
        _db.conversationsTable,
      )..where((t) => t.id.equals(message.conversationId))).write(
        ConversationsTableCompanion(
          lastMessagePreview: Value<String?>(preview),
          lastMessageAtEpochMs: Value<int?>(message.createdAtEpochMs),
        ),
      );
    });
  }

  @override
  Future<void> updateStatus(
    String msgIdHex,
    MessageDeliveryStatus status, {
    int? deliveredAtEpochMs,
  }) async {
    await (_db.update(
      _db.messagesTable,
    )..where((t) => t.msgIdHex.equals(msgIdHex))).write(
      MessagesTableCompanion(
        status: Value<String>(status.name),
        deliveredAtEpochMs: deliveredAtEpochMs == null
            ? const Value<int?>.absent()
            : Value<int?>(deliveredAtEpochMs),
      ),
    );
  }

  @override
  Future<int> markExpiredBefore(int nowEpochMs) async {
    return (_db.update(_db.messagesTable)..where(
          (t) =>
              t.isOutgoing.equals(true) &
              t.expiresAtEpochMs.isSmallerOrEqualValue(nowEpochMs) &
              t.status.isIn(const <String>['queued', 'relayed']),
        ))
        .write(
          MessagesTableCompanion(
            status: Value<String>(MessageDeliveryStatus.expired.name),
          ),
        );
  }

  @override
  Future<void> deleteByConversation(String conversationId) async {
    await (_db.delete(
      _db.messagesTable,
    )..where((t) => t.conversationId.equals(conversationId))).go();
  }

  @override
  Future<void> deleteAll() async {
    await _db.delete(_db.messagesTable).go();
  }
}

/// Drift-backed [RelayStore] enforcing storage caps without ever silently
/// evicting the local user's own undelivered messages.
final class DriftRelayStore implements RelayStore {
  DriftRelayStore(
    this._db, {
    MeshClock? clock,
    this.maxBytes = AppSettingsRecord.defaultRelayStorageCapBytes,
    this.maxEnvelopes = AppSettingsRecord.defaultRelayMaxEnvelopes,
  }) : _clock = clock ?? const SystemMeshClock();

  final MeshDatabase _db;
  final MeshClock _clock;
  final int maxBytes;
  final int maxEnvelopes;

  StoredRelayEnvelope _map(RelayEnvelopeRow row) => StoredRelayEnvelope(
    msgIdHex: row.msgIdHex,
    rawBytes: row.rawBytes,
    expiresAtEpochMs: row.expiresAtEpochMs,
    hopsLeft: row.hopsLeft,
    copiesLeft: row.copiesLeft,
    priority: _intToPriority(row.priority),
    firstSeenAtEpochMs: row.firstSeenAtEpochMs,
    isOwnMessage: row.isOwnMessage,
  );

  @override
  Future<bool> contains(String msgIdHex) async => (await get(msgIdHex)) != null;

  @override
  Future<StoredRelayEnvelope?> get(String msgIdHex) async {
    final row = await (_db.select(
      _db.relayEnvelopesTable,
    )..where((t) => t.msgIdHex.equals(msgIdHex))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<List<StoredRelayEnvelope>> listAll() async {
    final rows =
        await (_db.select(_db.relayEnvelopesTable)
              ..orderBy(<OrderingTerm Function(RelayEnvelopesTable)>[
                (t) => OrderingTerm.desc(t.priority),
                (t) => OrderingTerm.asc(t.firstSeenAtEpochMs),
              ]))
            .get();
    return rows.map(_map).toList(growable: false);
  }

  @override
  Future<List<StoredRelayEnvelope>> listActive(int nowEpochMs) async {
    final rows =
        await (_db.select(_db.relayEnvelopesTable)
              ..where((t) => t.expiresAtEpochMs.isBiggerThanValue(nowEpochMs))
              ..orderBy(<OrderingTerm Function(RelayEnvelopesTable)>[
                (t) => OrderingTerm.desc(t.priority),
                (t) => OrderingTerm.asc(t.firstSeenAtEpochMs),
              ]))
            .get();
    return rows.map(_map).toList(growable: false);
  }

  @override
  Future<void> put(StoredRelayEnvelope envelope) async {
    await _db.transaction(() async {
      var curBytes = await totalBytes();
      var curCount = await count();

      if (curBytes + envelope.sizeBytes > maxBytes ||
          curCount + 1 > maxEnvelopes) {
        await purgeExpired(_clock.nowEpochMs());
        curBytes = await totalBytes();
        curCount = await count();
      }

      if (curBytes + envelope.sizeBytes > maxBytes ||
          curCount + 1 > maxEnvelopes) {
        // Evict lowest priority, oldest first — NEVER evict own undelivered!
        final candidates =
            await (_db.select(_db.relayEnvelopesTable)
                  ..where((t) => t.isOwnMessage.equals(false))
                  ..orderBy(<OrderingTerm Function(RelayEnvelopesTable)>[
                    (t) => OrderingTerm.asc(t.priority),
                    (t) => OrderingTerm.asc(t.firstSeenAtEpochMs),
                  ]))
                .get();

        for (final victim in candidates) {
          if (curBytes + envelope.sizeBytes <= maxBytes &&
              curCount + 1 <= maxEnvelopes) {
            break;
          }
          await (_db.delete(
            _db.relayEnvelopesTable,
          )..where((t) => t.msgIdHex.equals(victim.msgIdHex))).go();
          curBytes -= victim.sizeBytes;
          curCount -= 1;
        }
      }

      if (curBytes + envelope.sizeBytes > maxBytes ||
          curCount + 1 > maxEnvelopes) {
        // Refuse new relay envelope rather than silently dropping own messages.
        if (!envelope.isOwnMessage) {
          return;
        }
      }

      await _db
          .into(_db.relayEnvelopesTable)
          .insertOnConflictUpdate(
            RelayEnvelopesTableCompanion.insert(
              msgIdHex: envelope.msgIdHex,
              rawBytes: envelope.rawBytes,
              sizeBytes: envelope.sizeBytes,
              expiresAtEpochMs: envelope.expiresAtEpochMs,
              hopsLeft: envelope.hopsLeft,
              copiesLeft: envelope.copiesLeft,
              priority: _priorityToInt(envelope.priority),
              firstSeenAtEpochMs: envelope.firstSeenAtEpochMs,
              isOwnMessage: Value<bool>(envelope.isOwnMessage),
            ),
          );
    });
  }

  @override
  Future<void> updateCopiesLeft(String msgIdHex, int copiesLeft) async {
    await (_db.update(
      _db.relayEnvelopesTable,
    )..where((t) => t.msgIdHex.equals(msgIdHex))).write(
      RelayEnvelopesTableCompanion(copiesLeft: Value<int>(copiesLeft)),
    );
  }

  @override
  Future<void> remove(String msgIdHex) async {
    await (_db.delete(
      _db.relayEnvelopesTable,
    )..where((t) => t.msgIdHex.equals(msgIdHex))).go();
  }

  @override
  Future<int> purgeExpired(int nowEpochMs) {
    return (_db.delete(
      _db.relayEnvelopesTable,
    )..where((t) => t.expiresAtEpochMs.isSmallerOrEqualValue(nowEpochMs))).go();
  }

  @override
  Future<int> totalBytes() async {
    final sumExp = _db.relayEnvelopesTable.sizeBytes.sum();
    final query = _db.selectOnly(_db.relayEnvelopesTable)
      ..addColumns(<Expression<Object>>[sumExp]);
    final row = await query.getSingle();
    return row.read(sumExp) ?? 0;
  }

  @override
  Future<int> count() async {
    final countExp = _db.relayEnvelopesTable.msgIdHex.count();
    final query = _db.selectOnly(_db.relayEnvelopesTable)
      ..addColumns(<Expression<Object>>[countExp]);
    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }

  @override
  Future<void> clear() async {
    await _db.delete(_db.relayEnvelopesTable).go();
  }
}

/// Drift-backed [DedupStore] retaining seen IDs until `expiresAt + grace`.
final class DriftDedupStore implements DedupStore {
  DriftDedupStore(this._db, {this.graceMs = 3600000});

  final MeshDatabase _db;
  final int graceMs;

  @override
  Future<bool> hasSeen(String msgIdHex) async {
    final row = await (_db.select(
      _db.seenIdsTable,
    )..where((t) => t.msgIdHex.equals(msgIdHex))).getSingleOrNull();
    return row != null;
  }

  @override
  Future<void> markSeen(String msgIdHex, int expiresAtEpochMs) async {
    await _db
        .into(_db.seenIdsTable)
        .insertOnConflictUpdate(
          SeenIdsTableCompanion.insert(
            msgIdHex: msgIdHex,
            expiresAtEpochMs: expiresAtEpochMs + graceMs,
          ),
        );
  }

  @override
  Future<int> purgeExpired(int nowEpochMs) {
    return (_db.delete(
      _db.seenIdsTable,
    )..where((t) => t.expiresAtEpochMs.isSmallerOrEqualValue(nowEpochMs))).go();
  }

  @override
  Future<int> count() async {
    final countExp = _db.seenIdsTable.msgIdHex.count();
    final query = _db.selectOnly(_db.seenIdsTable)
      ..addColumns(<Expression<Object>>[countExp]);
    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }
}

/// Drift-backed [PeerStatsRepository].
final class DriftPeerStatsRepository implements PeerStatsRepository {
  DriftPeerStatsRepository(this._db);

  final MeshDatabase _db;

  PeerStatRecord _map(PeerStatRow row) => PeerStatRecord(
    ephemeralNodeId: row.ephemeralNodeId,
    lastSeenAtEpochMs: row.lastSeenAtEpochMs,
    bytesSent: row.bytesSent,
    bytesReceived: row.bytesReceived,
    envelopesRelayed: row.envelopesRelayed,
    misbehaviorScore: row.misbehaviorScore,
  );

  @override
  Future<PeerStatRecord?> get(String ephemeralNodeId) async {
    final row =
        await (_db.select(
              _db.peerStatsTable,
            )..where((t) => t.ephemeralNodeId.equals(ephemeralNodeId)))
            .getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<List<PeerStatRecord>> listAll() async {
    final rows = await _db.select(_db.peerStatsTable).get();
    return rows.map(_map).toList(growable: false);
  }

  @override
  Future<void> upsert(PeerStatRecord record) async {
    await _db
        .into(_db.peerStatsTable)
        .insertOnConflictUpdate(
          PeerStatsTableCompanion.insert(
            ephemeralNodeId: record.ephemeralNodeId,
            lastSeenAtEpochMs: record.lastSeenAtEpochMs,
            bytesSent: Value<int>(record.bytesSent),
            bytesReceived: Value<int>(record.bytesReceived),
            envelopesRelayed: Value<int>(record.envelopesRelayed),
            misbehaviorScore: Value<int>(record.misbehaviorScore),
          ),
        );
  }

  @override
  Future<void> recordMisbehavior(
    String ephemeralNodeId, {
    required int delta,
    int? blockedUntilEpochMs,
  }) async {
    final existing = await get(ephemeralNodeId);
    final nextScore = ((existing?.misbehaviorScore ?? 0) + delta).clamp(
      0,
      100000,
    );
    await upsert(
      PeerStatRecord(
        ephemeralNodeId: ephemeralNodeId,
        lastSeenAtEpochMs: existing?.lastSeenAtEpochMs ?? 0,
        bytesSent: existing?.bytesSent ?? 0,
        bytesReceived: existing?.bytesReceived ?? 0,
        envelopesRelayed: existing?.envelopesRelayed ?? 0,
        misbehaviorScore: nextScore,
        blockedUntilEpochMs: blockedUntilEpochMs,
      ),
    );
  }

  @override
  Future<void> clear() async {
    await _db.delete(_db.peerStatsTable).go();
  }
}

/// Drift-backed [SettingsRepository].
final class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db);

  final MeshDatabase _db;

  AppSettingsRecord _map(SettingsRow? row) {
    if (row == null) return const AppSettingsRecord();
    final mode = PowerMode.values.firstWhere(
      (m) => m.name == row.powerMode,
      orElse: () => PowerMode.balanced,
    );
    var flags = FeatureFlags.defaults;
    try {
      final decoded = jsonDecode(row.featureFlagsJson);
      if (decoded is Map<String, dynamic>) {
        flags = FeatureFlags.fromMap(decoded);
      }
    } on FormatException {
      flags = FeatureFlags.defaults;
    }
    return AppSettingsRecord(
      displayName: row.displayName,
      defaultExpiryHours: row.defaultExpiryHours,
      defaultHopLimit: row.defaultHopLimit,
      relayStorageCapBytes: row.relayStorageCapBytes,
      relayMaxEnvelopes: row.relayMaxEnvelopes,
      powerMode: mode,
      receiptsEnabledByDefault: row.receiptsEnabledByDefault,
      appLockEnabled: row.appLockEnabled,
      localeCode: row.localeCode.isEmpty ? null : row.localeCode,
      featureFlags: flags,
    );
  }

  @override
  Future<AppSettingsRecord> load() async {
    final row = await (_db.select(
      _db.settingsTable,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
    return _map(row);
  }

  @override
  Stream<AppSettingsRecord> watch() {
    return (_db.select(
      _db.settingsTable,
    )..where((t) => t.id.equals(1))).watchSingleOrNull().map(_map);
  }

  @override
  Future<void> save(AppSettingsRecord settings) async {
    await _db
        .into(_db.settingsTable)
        .insertOnConflictUpdate(
          SettingsTableCompanion.insert(
            id: const Value<int>(1),
            displayName: settings.displayName,
            defaultExpiryHours: settings.defaultExpiryHours,
            defaultHopLimit: settings.defaultHopLimit,
            relayStorageCapBytes: settings.relayStorageCapBytes,
            relayMaxEnvelopes: settings.relayMaxEnvelopes,
            powerMode: settings.powerMode.name,
            receiptsEnabledByDefault: settings.receiptsEnabledByDefault,
            appLockEnabled: settings.appLockEnabled,
            localeCode: settings.localeCode ?? '',
            featureFlagsJson: Value<String>(
              jsonEncode(settings.featureFlags.toMap()),
            ),
          ),
        );
  }

  @override
  Future<void> reset() async {
    await _db.delete(_db.settingsTable).go();
  }
}
