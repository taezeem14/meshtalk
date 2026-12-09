import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/core/utils/feature_flags.dart';
import 'package:meta/meta.dart';

const ListEquality<int> _recordByteEquality = ListEquality<int>();

/// Delivery lifecycle state of an outgoing or incoming user message.
enum MessageDeliveryStatus {
  queued,
  relayed,
  delivered,
  expired,
  failed,
}

/// Forwarding and eviction priority tier for envelopes in the relay store.
///
/// Ordered from highest priority to lowest priority:
/// `ownUndelivered > receipt > relay`.
enum RelayPriority {
  ownUndelivered,
  receipt,
  relay,
}

/// Public local identity metadata stored in the local database.
///
/// Private keys MUST NEVER be stored in this record; they live exclusively in
/// hardware-backed secure storage.
@immutable
final class LocalIdentityRecord {
  LocalIdentityRecord({
    required Uint8List signingPublicKey,
    required Uint8List encryptionPublicKey,
    required this.displayName,
    required this.createdAtEpochMs,
  }) : signingPublicKey = Uint8List.fromList(signingPublicKey),
       encryptionPublicKey = Uint8List.fromList(encryptionPublicKey);

  final Uint8List signingPublicKey;
  final Uint8List encryptionPublicKey;
  final String displayName;
  final int createdAtEpochMs;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is LocalIdentityRecord &&
        _recordByteEquality.equals(other.signingPublicKey, signingPublicKey) &&
        _recordByteEquality.equals(
          other.encryptionPublicKey,
          encryptionPublicKey,
        ) &&
        other.displayName == displayName &&
        other.createdAtEpochMs == createdAtEpochMs;
  }

  @override
  int get hashCode => Object.hash(
    _recordByteEquality.hash(signingPublicKey),
    _recordByteEquality.hash(encryptionPublicKey),
    displayName,
    createdAtEpochMs,
  );

  @override
  String toString() =>
      'LocalIdentityRecord('
      'signingPublicKey: [REDACTED ${signingPublicKey.length}B], '
      'encryptionPublicKey: [REDACTED ${encryptionPublicKey.length}B], '
      'displayName: $displayName, createdAtEpochMs: $createdAtEpochMs)';
}

/// Known contact paired in person via QR code.
@immutable
final class ContactRecord {
  ContactRecord({
    required this.id,
    required Uint8List signingPublicKey,
    required Uint8List encryptionPublicKey,
    required this.displayName,
    required this.verified,
    required this.receiptsEnabled,
    required this.createdAtEpochMs,
  }) : signingPublicKey = Uint8List.fromList(signingPublicKey),
       encryptionPublicKey = Uint8List.fromList(encryptionPublicKey);

  final String id;
  final Uint8List signingPublicKey;
  final Uint8List encryptionPublicKey;
  final String displayName;
  final bool verified;
  final bool receiptsEnabled;
  final int createdAtEpochMs;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ContactRecord &&
        other.id == id &&
        _recordByteEquality.equals(other.signingPublicKey, signingPublicKey) &&
        _recordByteEquality.equals(
          other.encryptionPublicKey,
          encryptionPublicKey,
        ) &&
        other.displayName == displayName &&
        other.verified == verified &&
        other.receiptsEnabled == receiptsEnabled &&
        other.createdAtEpochMs == createdAtEpochMs;
  }

  @override
  int get hashCode => Object.hash(
    id,
    _recordByteEquality.hash(signingPublicKey),
    _recordByteEquality.hash(encryptionPublicKey),
    displayName,
    verified,
    receiptsEnabled,
    createdAtEpochMs,
  );

  @override
  String toString() =>
      'ContactRecord('
      'id: $id, '
      'signingPublicKey: [REDACTED ${signingPublicKey.length}B], '
      'encryptionPublicKey: [REDACTED ${encryptionPublicKey.length}B], '
      'displayName: $displayName, verified: $verified, '
      'receiptsEnabled: $receiptsEnabled, '
      'createdAtEpochMs: $createdAtEpochMs)';
}

/// Persisted decrypted chat message record.
///
/// [toString] redacts [body] so message plaintext is never accidentally logged.
@immutable
final class MessageRecord {
  const MessageRecord({
    required this.id,
    required this.conversationId,
    required this.msgIdHex,
    required this.senderPublicKeyHex,
    required this.isOutgoing,
    required this.body,
    required this.status,
    required this.createdAtEpochMs,
    required this.expiresAtEpochMs,
    this.replyToMsgIdHex,
    this.deliveredAtEpochMs,
  });

  final String id;
  final String conversationId;
  final String msgIdHex;
  final String senderPublicKeyHex;
  final bool isOutgoing;
  final String body;
  final String? replyToMsgIdHex;
  final MessageDeliveryStatus status;
  final int createdAtEpochMs;
  final int expiresAtEpochMs;
  final int? deliveredAtEpochMs;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MessageRecord &&
        other.id == id &&
        other.conversationId == conversationId &&
        other.msgIdHex == msgIdHex &&
        other.senderPublicKeyHex == senderPublicKeyHex &&
        other.isOutgoing == isOutgoing &&
        other.body == body &&
        other.replyToMsgIdHex == replyToMsgIdHex &&
        other.status == status &&
        other.createdAtEpochMs == createdAtEpochMs &&
        other.expiresAtEpochMs == expiresAtEpochMs &&
        other.deliveredAtEpochMs == deliveredAtEpochMs;
  }

  @override
  int get hashCode => Object.hash(
    id,
    conversationId,
    msgIdHex,
    senderPublicKeyHex,
    isOutgoing,
    body,
    replyToMsgIdHex,
    status,
    createdAtEpochMs,
    expiresAtEpochMs,
    deliveredAtEpochMs,
  );

  @override
  String toString() =>
      'MessageRecord('
      'id: $id, conversationId: $conversationId, '
      'isOutgoing: $isOutgoing, body: [REDACTED ${body.length}ch], '
      'status: ${status.name}, createdAtEpochMs: $createdAtEpochMs, '
      'expiresAtEpochMs: $expiresAtEpochMs)';
}

/// Opaque wire envelope stored for store-and-forward relaying and outbox
/// retransmission.
@immutable
final class StoredRelayEnvelope {
  StoredRelayEnvelope({
    required this.msgIdHex,
    required Uint8List rawBytes,
    required this.expiresAtEpochMs,
    required this.hopsLeft,
    required this.copiesLeft,
    required this.priority,
    required this.firstSeenAtEpochMs,
    this.isOwnMessage = false,
  }) : rawBytes = Uint8List.fromList(rawBytes),
       sizeBytes = rawBytes.length;

  final String msgIdHex;
  final Uint8List rawBytes;
  final int sizeBytes;
  final int expiresAtEpochMs;
  final int hopsLeft;
  final int copiesLeft;
  final RelayPriority priority;
  final int firstSeenAtEpochMs;
  final bool isOwnMessage;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is StoredRelayEnvelope &&
        other.msgIdHex == msgIdHex &&
        _recordByteEquality.equals(other.rawBytes, rawBytes) &&
        other.sizeBytes == sizeBytes &&
        other.expiresAtEpochMs == expiresAtEpochMs &&
        other.hopsLeft == hopsLeft &&
        other.copiesLeft == copiesLeft &&
        other.priority == priority &&
        other.firstSeenAtEpochMs == firstSeenAtEpochMs &&
        other.isOwnMessage == isOwnMessage;
  }

  @override
  int get hashCode => Object.hash(
    msgIdHex,
    _recordByteEquality.hash(rawBytes),
    sizeBytes,
    expiresAtEpochMs,
    hopsLeft,
    copiesLeft,
    priority,
    firstSeenAtEpochMs,
    isOwnMessage,
  );

  @override
  String toString() =>
      'StoredRelayEnvelope('
      'sizeBytes: $sizeBytes, expiresAtEpochMs: $expiresAtEpochMs, '
      'hopsLeft: $hopsLeft, copiesLeft: $copiesLeft, '
      'priority: ${priority.name}, isOwnMessage: $isOwnMessage)';
}

/// Per-peer anonymous statistics and abuse tracking record.
@immutable
final class PeerStatRecord {
  const PeerStatRecord({
    required this.ephemeralNodeId,
    required this.lastSeenAtEpochMs,
    this.bytesSent = 0,
    this.bytesReceived = 0,
    this.envelopesRelayed = 0,
    this.misbehaviorScore = 0,
    this.blockedUntilEpochMs,
  });

  final String ephemeralNodeId;
  final int lastSeenAtEpochMs;
  final int bytesSent;
  final int bytesReceived;
  final int envelopesRelayed;
  final int misbehaviorScore;
  final int? blockedUntilEpochMs;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PeerStatRecord &&
        other.ephemeralNodeId == ephemeralNodeId &&
        other.lastSeenAtEpochMs == lastSeenAtEpochMs &&
        other.bytesSent == bytesSent &&
        other.bytesReceived == bytesReceived &&
        other.envelopesRelayed == envelopesRelayed &&
        other.misbehaviorScore == misbehaviorScore &&
        other.blockedUntilEpochMs == blockedUntilEpochMs;
  }

  @override
  int get hashCode => Object.hash(
    ephemeralNodeId,
    lastSeenAtEpochMs,
    bytesSent,
    bytesReceived,
    envelopesRelayed,
    misbehaviorScore,
    blockedUntilEpochMs,
  );

  @override
  String toString() =>
      'PeerStatRecord('
      'ephemeralNodeId: $ephemeralNodeId, '
      'lastSeenAtEpochMs: $lastSeenAtEpochMs, '
      'bytesSent: $bytesSent, bytesReceived: $bytesReceived, '
      'envelopesRelayed: $envelopesRelayed, '
      'misbehaviorScore: $misbehaviorScore, '
      'blockedUntilEpochMs: $blockedUntilEpochMs)';
}

/// Configurable local application and mesh routing preferences.
@immutable
final class AppSettingsRecord {
  const AppSettingsRecord({
    this.displayName = '',
    this.defaultExpiryHours = defaultExpiryHoursValue,
    this.defaultHopLimit = defaultHopLimitValue,
    this.relayStorageCapBytes = defaultRelayStorageCapBytes,
    this.relayMaxEnvelopes = defaultRelayMaxEnvelopes,
    this.powerMode = PowerMode.balanced,
    this.receiptsEnabledByDefault = true,
    this.appLockEnabled = false,
    this.localeCode,
    this.featureFlags = FeatureFlags.defaults,
  });

  static const int defaultExpiryHoursValue = 24;
  static const int defaultHopLimitValue = 8;
  static const int defaultRelayStorageCapBytes = 50 * 1024 * 1024;
  static const int defaultRelayMaxEnvelopes = 5000;

  final String displayName;
  final int defaultExpiryHours;
  final int defaultHopLimit;
  final int relayStorageCapBytes;
  final int relayMaxEnvelopes;
  final PowerMode powerMode;
  final bool receiptsEnabledByDefault;
  final bool appLockEnabled;
  final String? localeCode;
  final FeatureFlags featureFlags;

  AppSettingsRecord copyWith({
    String? displayName,
    int? defaultExpiryHours,
    int? defaultHopLimit,
    int? relayStorageCapBytes,
    int? relayMaxEnvelopes,
    PowerMode? powerMode,
    bool? receiptsEnabledByDefault,
    bool? appLockEnabled,
    String? localeCode,
    bool clearLocaleCode = false,
    FeatureFlags? featureFlags,
  }) {
    return AppSettingsRecord(
      displayName: displayName ?? this.displayName,
      defaultExpiryHours: defaultExpiryHours ?? this.defaultExpiryHours,
      defaultHopLimit: defaultHopLimit ?? this.defaultHopLimit,
      relayStorageCapBytes: relayStorageCapBytes ?? this.relayStorageCapBytes,
      relayMaxEnvelopes: relayMaxEnvelopes ?? this.relayMaxEnvelopes,
      powerMode: powerMode ?? this.powerMode,
      receiptsEnabledByDefault:
          receiptsEnabledByDefault ?? this.receiptsEnabledByDefault,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      localeCode: clearLocaleCode ? null : (localeCode ?? this.localeCode),
      featureFlags: featureFlags ?? this.featureFlags,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AppSettingsRecord &&
        other.displayName == displayName &&
        other.defaultExpiryHours == defaultExpiryHours &&
        other.defaultHopLimit == defaultHopLimit &&
        other.relayStorageCapBytes == relayStorageCapBytes &&
        other.relayMaxEnvelopes == relayMaxEnvelopes &&
        other.powerMode == powerMode &&
        other.receiptsEnabledByDefault == receiptsEnabledByDefault &&
        other.appLockEnabled == appLockEnabled &&
        other.localeCode == localeCode &&
        other.featureFlags == featureFlags;
  }

  @override
  int get hashCode => Object.hash(
    displayName,
    defaultExpiryHours,
    defaultHopLimit,
    relayStorageCapBytes,
    relayMaxEnvelopes,
    powerMode,
    receiptsEnabledByDefault,
    appLockEnabled,
    localeCode,
    featureFlags,
  );

  @override
  String toString() =>
      'AppSettingsRecord('
      'displayName: $displayName, '
      'defaultExpiryHours: $defaultExpiryHours, '
      'defaultHopLimit: $defaultHopLimit, '
      'relayStorageCapBytes: $relayStorageCapBytes, '
      'relayMaxEnvelopes: $relayMaxEnvelopes, '
      'powerMode: ${powerMode.name}, '
      'receiptsEnabledByDefault: $receiptsEnabledByDefault, '
      'appLockEnabled: $appLockEnabled, '
      'localeCode: $localeCode, '
      'featureFlags: $featureFlags)';
}

/// Repository for the local device's public identity record.
abstract interface class IdentityRepository {
  Future<LocalIdentityRecord?> getIdentity();
  Future<void> saveIdentity(LocalIdentityRecord identity);
  Future<void> updateDisplayName(String displayName);
  Future<void> deleteIdentity();
}

/// Repository for QR-paired contacts and verification metadata.
abstract interface class ContactRepository {
  Future<List<ContactRecord>> getAll();
  Stream<List<ContactRecord>> watchAll();
  Future<ContactRecord?> findById(String id);
  Future<ContactRecord?> findBySigningPublicKey(Uint8List signingPublicKey);
  Future<ContactRecord?> findByEncryptionPublicKey(
    Uint8List encryptionPublicKey,
  );
  Future<void> upsert(ContactRecord contact);
  Future<void> setVerified(String id, {required bool verified});
  Future<void> setReceiptsEnabled(String id, {required bool enabled});
  Future<void> deleteById(String id);
}

/// Repository for local decrypted user messages and delivery statuses.
abstract interface class MessageRepository {
  Future<List<MessageRecord>> getByConversation(
    String conversationId, {
    int? limit,
    int? offset,
  });
  Stream<List<MessageRecord>> watchByConversation(String conversationId);
  Future<MessageRecord?> findByMsgIdHex(String msgIdHex);
  Future<void> insert(MessageRecord message);
  Future<void> updateStatus(
    String msgIdHex,
    MessageDeliveryStatus status, {
    int? deliveredAtEpochMs,
  });
  Future<int> markExpiredBefore(int nowEpochMs);
  Future<void> deleteByConversation(String conversationId);
  Future<void> deleteAll();
}

/// Store for opaque relay envelopes awaiting multi-hop forwarding.
abstract interface class RelayStore {
  Future<bool> contains(String msgIdHex);
  Future<StoredRelayEnvelope?> get(String msgIdHex);
  Future<List<StoredRelayEnvelope>> listAll();
  Future<List<StoredRelayEnvelope>> listActive(int nowEpochMs);
  Future<void> put(StoredRelayEnvelope envelope);
  Future<void> updateCopiesLeft(String msgIdHex, int copiesLeft);
  Future<void> remove(String msgIdHex);
  Future<int> purgeExpired(int nowEpochMs);
  Future<int> totalBytes();
  Future<int> count();
  Future<void> clear();
}

/// Repository for per-peer anonymous statistics and misbehavior scores.
abstract interface class PeerStatsRepository {
  Future<PeerStatRecord?> get(String ephemeralNodeId);
  Future<List<PeerStatRecord>> listAll();
  Future<void> upsert(PeerStatRecord record);
  Future<void> recordMisbehavior(
    String ephemeralNodeId, {
    required int delta,
    int? blockedUntilEpochMs,
  });
  Future<void> clear();
}

/// Repository for persistent application and mesh settings.
abstract interface class SettingsRepository {
  Future<AppSettingsRecord> load();
  Stream<AppSettingsRecord> watch();
  Future<void> save(AppSettingsRecord settings);
  Future<void> reset();
}
