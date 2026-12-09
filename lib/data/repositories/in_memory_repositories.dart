import 'dart:async';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';

const ListEquality<int> _eq = ListEquality<int>();

/// Fast in-memory [IdentityRepository] for widget & integration tests.
final class InMemoryIdentityRepository implements IdentityRepository {
  LocalIdentityRecord? _identity;

  @override
  Future<LocalIdentityRecord?> getIdentity() async => _identity;

  @override
  Future<void> saveIdentity(LocalIdentityRecord identity) async {
    _identity = identity;
  }

  @override
  Future<void> updateDisplayName(String displayName) async {
    final current = _identity;
    if (current == null) return;
    _identity = LocalIdentityRecord(
      signingPublicKey: current.signingPublicKey,
      encryptionPublicKey: current.encryptionPublicKey,
      displayName: displayName,
      createdAtEpochMs: current.createdAtEpochMs,
    );
  }

  @override
  Future<void> deleteIdentity() async {
    _identity = null;
  }
}

/// Fast in-memory [ContactRepository] with reactive broadcast streams.
final class InMemoryContactRepository implements ContactRepository {
  final Map<String, ContactRecord> _contacts = <String, ContactRecord>{};
  final StreamController<List<ContactRecord>> _controller =
      StreamController<List<ContactRecord>>.broadcast();

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_sorted());
    }
  }

  List<ContactRecord> _sorted() {
    final list = _contacts.values.toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
    return List<ContactRecord>.unmodifiable(list);
  }

  @override
  Future<List<ContactRecord>> getAll() async => _sorted();

  @override
  Stream<List<ContactRecord>> watchAll() async* {
    yield _sorted();
    yield* _controller.stream;
  }

  @override
  Future<ContactRecord?> findById(String id) async => _contacts[id];

  @override
  Future<ContactRecord?> findBySigningPublicKey(
    Uint8List signingPublicKey,
  ) async {
    for (final c in _contacts.values) {
      if (_eq.equals(c.signingPublicKey, signingPublicKey)) {
        return c;
      }
    }
    return null;
  }

  @override
  Future<ContactRecord?> findByEncryptionPublicKey(
    Uint8List encryptionPublicKey,
  ) async {
    for (final c in _contacts.values) {
      if (_eq.equals(c.encryptionPublicKey, encryptionPublicKey)) {
        return c;
      }
    }
    return null;
  }

  @override
  Future<void> upsert(ContactRecord contact) async {
    _contacts[contact.id] = contact;
    _emit();
  }

  @override
  Future<void> setVerified(String id, {required bool verified}) async {
    final existing = _contacts[id];
    if (existing == null) return;
    _contacts[id] = ContactRecord(
      id: existing.id,
      signingPublicKey: existing.signingPublicKey,
      encryptionPublicKey: existing.encryptionPublicKey,
      displayName: existing.displayName,
      verified: verified,
      receiptsEnabled: existing.receiptsEnabled,
      createdAtEpochMs: existing.createdAtEpochMs,
    );
    _emit();
  }

  @override
  Future<void> setReceiptsEnabled(String id, {required bool enabled}) async {
    final existing = _contacts[id];
    if (existing == null) return;
    _contacts[id] = ContactRecord(
      id: existing.id,
      signingPublicKey: existing.signingPublicKey,
      encryptionPublicKey: existing.encryptionPublicKey,
      displayName: existing.displayName,
      verified: existing.verified,
      receiptsEnabled: enabled,
      createdAtEpochMs: existing.createdAtEpochMs,
    );
    _emit();
  }

  @override
  Future<void> deleteById(String id) async {
    _contacts.remove(id);
    _emit();
  }

  Future<void> clear() async {
    _contacts.clear();
    _emit();
  }

  Future<void> dispose() => _controller.close();
}

/// Fast in-memory [MessageRepository] with reactive conversation streams.
final class InMemoryMessageRepository implements MessageRepository {
  final Map<String, MessageRecord> _byMsgId = <String, MessageRecord>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  void _notify() {
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }

  List<MessageRecord> _forConversation(String conversationId) {
    final list =
        _byMsgId.values
            .where((m) => m.conversationId == conversationId)
            .toList()
          ..sort((a, b) => a.createdAtEpochMs.compareTo(b.createdAtEpochMs));
    return List<MessageRecord>.unmodifiable(list);
  }

  @override
  Future<List<MessageRecord>> getByConversation(
    String conversationId, {
    int? limit,
    int? offset,
  }) async {
    var list = _forConversation(conversationId);
    if (offset != null && offset > 0) {
      list = offset >= list.length
          ? const <MessageRecord>[]
          : list.sublist(offset);
    }
    if (limit != null && limit >= 0 && list.length > limit) {
      list = list.sublist(0, limit);
    }
    return list;
  }

  @override
  Stream<List<MessageRecord>> watchByConversation(
    String conversationId,
  ) async* {
    yield _forConversation(conversationId);
    await for (final _ in _changes.stream) {
      yield _forConversation(conversationId);
    }
  }

  @override
  Future<MessageRecord?> findByMsgIdHex(String msgIdHex) async =>
      _byMsgId[msgIdHex];

  @override
  Future<void> insert(MessageRecord message) async {
    _byMsgId[message.msgIdHex] = message;
    _notify();
  }

  @override
  Future<void> updateStatus(
    String msgIdHex,
    MessageDeliveryStatus status, {
    int? deliveredAtEpochMs,
  }) async {
    final existing = _byMsgId[msgIdHex];
    if (existing == null) return;
    _byMsgId[msgIdHex] = MessageRecord(
      id: existing.id,
      conversationId: existing.conversationId,
      msgIdHex: existing.msgIdHex,
      senderPublicKeyHex: existing.senderPublicKeyHex,
      isOutgoing: existing.isOutgoing,
      body: existing.body,
      replyToMsgIdHex: existing.replyToMsgIdHex,
      status: status,
      createdAtEpochMs: existing.createdAtEpochMs,
      expiresAtEpochMs: existing.expiresAtEpochMs,
      deliveredAtEpochMs: deliveredAtEpochMs ?? existing.deliveredAtEpochMs,
    );
    _notify();
  }

  @override
  Future<int> markExpiredBefore(int nowEpochMs) async {
    var count = 0;
    for (final entry in _byMsgId.entries.toList()) {
      final m = entry.value;
      if (m.isOutgoing &&
          m.expiresAtEpochMs <= nowEpochMs &&
          (m.status == MessageDeliveryStatus.queued ||
              m.status == MessageDeliveryStatus.relayed)) {
        await updateStatus(m.msgIdHex, MessageDeliveryStatus.expired);
        count++;
      }
    }
    return count;
  }

  @override
  Future<void> deleteByConversation(String conversationId) async {
    _byMsgId.removeWhere((_, m) => m.conversationId == conversationId);
    _notify();
  }

  @override
  Future<void> deleteAll() async {
    _byMsgId.clear();
    _notify();
  }

  Future<void> dispose() => _changes.close();
}

/// Fast in-memory [PeerStatsRepository].
final class InMemoryPeerStatsRepository implements PeerStatsRepository {
  final Map<String, PeerStatRecord> _stats = <String, PeerStatRecord>{};

  @override
  Future<PeerStatRecord?> get(String ephemeralNodeId) async =>
      _stats[ephemeralNodeId];

  @override
  Future<List<PeerStatRecord>> listAll() async =>
      List<PeerStatRecord>.unmodifiable(_stats.values);

  @override
  Future<void> upsert(PeerStatRecord record) async {
    _stats[record.ephemeralNodeId] = record;
  }

  @override
  Future<void> recordMisbehavior(
    String ephemeralNodeId, {
    required int delta,
    int? blockedUntilEpochMs,
  }) async {
    final existing = _stats[ephemeralNodeId];
    final currentScore = existing?.misbehaviorScore ?? 0;
    _stats[ephemeralNodeId] = PeerStatRecord(
      ephemeralNodeId: ephemeralNodeId,
      lastSeenAtEpochMs: existing?.lastSeenAtEpochMs ?? 0,
      bytesSent: existing?.bytesSent ?? 0,
      bytesReceived: existing?.bytesReceived ?? 0,
      envelopesRelayed: existing?.envelopesRelayed ?? 0,
      misbehaviorScore: (currentScore + delta).clamp(0, 100000),
      blockedUntilEpochMs: blockedUntilEpochMs ?? existing?.blockedUntilEpochMs,
    );
  }

  @override
  Future<void> clear() async => _stats.clear();
}

/// Fast in-memory [SettingsRepository] with reactive change stream.
final class InMemorySettingsRepository implements SettingsRepository {
  AppSettingsRecord _settings = const AppSettingsRecord();
  final StreamController<AppSettingsRecord> _controller =
      StreamController<AppSettingsRecord>.broadcast();

  @override
  Future<AppSettingsRecord> load() async => _settings;

  @override
  Stream<AppSettingsRecord> watch() async* {
    yield _settings;
    yield* _controller.stream;
  }

  @override
  Future<void> save(AppSettingsRecord settings) async {
    _settings = settings;
    if (!_controller.isClosed) {
      _controller.add(_settings);
    }
  }

  @override
  Future<void> reset() async {
    _settings = const AppSettingsRecord();
    if (!_controller.isClosed) {
      _controller.add(_settings);
    }
  }

  Future<void> dispose() => _controller.close();
}
