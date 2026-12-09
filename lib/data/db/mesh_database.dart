import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

part 'mesh_database.g.dart';

/// Local user public identity table (private keys live ONLY in SecureKeyStore).
@DataClassName('IdentityRow')
class IdentityTable extends Table {
  @override
  String get tableName => 'identity';

  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get displayName => text()();
  TextColumn get signingPublicKeyHex => text()();
  TextColumn get encryptionPublicKeyHex => text()();
  IntColumn get createdAtEpochMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// QR-paired contacts and verification/receipt preferences.
@DataClassName('ContactRow')
@TableIndex(name: 'idx_contacts_signing_pub', columns: {#signingPublicKeyHex})
@TableIndex(
  name: 'idx_contacts_encryption_pub',
  columns: {#encryptionPublicKeyHex},
)
class ContactsTable extends Table {
  @override
  String get tableName => 'contacts';

  TextColumn get id => text()();
  TextColumn get displayName => text()();
  TextColumn get signingPublicKeyHex => text().unique()();
  TextColumn get encryptionPublicKeyHex => text().unique()();
  BoolColumn get isVerified => boolean().withDefault(const Constant(false))();
  BoolColumn get receiptsEnabled =>
      boolean().withDefault(const Constant(true))();
  IntColumn get createdAtEpochMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// 1:1 conversation threads linked to a contact.
@DataClassName('ConversationRow')
@TableIndex(
  name: 'idx_conversations_last_msg',
  columns: {#lastMessageAtEpochMs},
)
class ConversationsTable extends Table {
  @override
  String get tableName => 'conversations';

  TextColumn get id => text()();
  TextColumn get contactId =>
      text().references(ContactsTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get lastMessagePreview => text().nullable()();
  IntColumn get lastMessageAtEpochMs => integer().nullable()();
  IntColumn get unreadCount => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Decrypted local messages sent or received by the device owner.
@DataClassName('MessageRow')
@TableIndex(
  name: 'idx_messages_conv_created',
  columns: {#conversationId, #createdAtEpochMs},
)
@TableIndex(name: 'idx_messages_expires', columns: {#expiresAtEpochMs})
class MessagesTable extends Table {
  @override
  String get tableName => 'messages';

  TextColumn get id => text()();
  TextColumn get conversationId => text().references(
    ConversationsTable,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get msgIdHex => text().unique()();
  TextColumn get senderPublicKeyHex => text()();
  BoolColumn get isOutgoing => boolean()();
  TextColumn get body => text()();
  TextColumn get replyToMsgIdHex => text().nullable()();
  TextColumn get status => text()();
  IntColumn get createdAtEpochMs => integer()();
  IntColumn get expiresAtEpochMs => integer()();
  IntColumn get deliveredAtEpochMs => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Opaque encrypted wire envelopes stored for store-and-forward relaying.
@DataClassName('RelayEnvelopeRow')
@TableIndex(
  name: 'idx_relay_priority_seen',
  columns: {#priority, #firstSeenAtEpochMs},
)
@TableIndex(name: 'idx_relay_expires', columns: {#expiresAtEpochMs})
class RelayEnvelopesTable extends Table {
  @override
  String get tableName => 'relay_envelopes';

  TextColumn get msgIdHex => text()();
  BlobColumn get rawBytes => blob()();
  IntColumn get sizeBytes => integer()();
  IntColumn get expiresAtEpochMs => integer()();
  IntColumn get hopsLeft => integer()();
  IntColumn get copiesLeft => integer()();
  IntColumn get priority => integer()();
  IntColumn get firstSeenAtEpochMs => integer()();
  BoolColumn get isOwnMessage => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{msgIdHex};
}

/// Replay-protection tombstone set retained until `expiresAt + grace`.
@DataClassName('SeenIdRow')
@TableIndex(name: 'idx_seen_expires', columns: {#expiresAtEpochMs})
class SeenIdsTable extends Table {
  @override
  String get tableName => 'seen_ids';

  TextColumn get msgIdHex => text()();
  IntColumn get expiresAtEpochMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{msgIdHex};
}

/// Outbox tracking delivery lifecycle for envelopes originated by this device.
@DataClassName('OutboxRow')
@TableIndex(name: 'idx_outbox_status', columns: {#status})
class OutboxTable extends Table {
  @override
  String get tableName => 'outbox';

  TextColumn get msgIdHex => text()();
  TextColumn get conversationId => text()();
  TextColumn get recipientPublicKeyHex => text()();
  TextColumn get status => text()();
  IntColumn get createdAtEpochMs => integer()();
  IntColumn get expiresAtEpochMs => integer()();
  IntColumn get lastAttemptAtEpochMs => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{msgIdHex};
}

/// Anonymous per-peer transfer metrics and misbehavior scores.
@DataClassName('PeerStatRow')
class PeerStatsTable extends Table {
  @override
  String get tableName => 'peer_stats';

  TextColumn get ephemeralNodeId => text()();
  IntColumn get lastSeenAtEpochMs => integer()();
  IntColumn get bytesSent => integer().withDefault(const Constant(0))();
  IntColumn get bytesReceived => integer().withDefault(const Constant(0))();
  IntColumn get envelopesRelayed => integer().withDefault(const Constant(0))();
  IntColumn get misbehaviorScore => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{ephemeralNodeId};
}

/// Single-row local device preferences and feature flags.
@DataClassName('SettingsRow')
class SettingsTable extends Table {
  @override
  String get tableName => 'settings';

  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get displayName => text()();
  IntColumn get defaultExpiryHours => integer()();
  IntColumn get defaultHopLimit => integer()();
  IntColumn get relayStorageCapBytes => integer()();
  IntColumn get relayMaxEnvelopes => integer()();
  TextColumn get powerMode => text()();
  BoolColumn get receiptsEnabledByDefault => boolean()();
  BoolColumn get appLockEnabled => boolean()();
  TextColumn get localeCode => text()();
  TextColumn get themeMode => text().withDefault(const Constant('dark'))();
  BoolColumn get autoStartOnBoot =>
      boolean().withDefault(const Constant(false))();
  TextColumn get featureFlagsJson => text().withDefault(const Constant('{}'))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// MeshTalk's local SQLite database built on Drift with WAL mode, foreign key
/// enforcement, indexes, and explicit schema migrations.
@DriftDatabase(
  tables: <Type>[
    IdentityTable,
    ContactsTable,
    ConversationsTable,
    MessagesTable,
    RelayEnvelopesTable,
    SeenIdsTable,
    OutboxTable,
    PeerStatsTable,
    SettingsTable,
  ],
)
class MeshDatabase extends _$MeshDatabase {
  MeshDatabase(super.e);

  /// Opens a persistent file-backed SQLite database on a background isolate.
  factory MeshDatabase.openFile(File file) {
    return MeshDatabase(
      NativeDatabase.createInBackground(
        file,
        setup: (db) {
          db
            ..execute('PRAGMA journal_mode = WAL;')
            ..execute('PRAGMA synchronous = NORMAL;')
            ..execute('PRAGMA foreign_keys = ON;')
            ..execute('PRAGMA temp_store = MEMORY;');
        },
      ),
    );
  }

  /// Opens an in-memory SQLite database for deterministic tests.
  factory MeshDatabase.inMemory() {
    return MeshDatabase(
      NativeDatabase.memory(
        setup: (db) {
          db.execute('PRAGMA foreign_keys = ON;');
        },
      ),
    );
  }

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      // Reserved for future additive migrations (v1 -> v2+).
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Destroys all rows across every table atomically (used by Panic Wipe).
  Future<void> wipeAllTables() async {
    await transaction(() async {
      await delete(messagesTable).go();
      await delete(conversationsTable).go();
      await delete(outboxTable).go();
      await delete(relayEnvelopesTable).go();
      await delete(seenIdsTable).go();
      await delete(peerStatsTable).go();
      await delete(contactsTable).go();
      await delete(identityTable).go();
      await delete(settingsTable).go();
    });
  }
}
