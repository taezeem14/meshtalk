import 'dart:collection';

import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:meshtalk/core/utils/result.dart';

/// Numeric priority weight for [RelayPriority] tiers.
///
/// Higher values indicate higher transmission and retention priority:
/// `ownUndelivered (3) > receipt (2) > relay (1)`.
extension RelayPriorityLevel on RelayPriority {
  /// Integer priority level (`3` for own undelivered, `2` for receipt, `1` for
  /// relay).
  int get level => switch (this) {
    RelayPriority.ownUndelivered => 3,
    RelayPriority.receipt => 2,
    RelayPriority.relay => 1,
  };
}

/// Bounded in-memory [RelayStore] enforcing MeshTalk's priority ordering and
/// non-destructive own-message retention invariant.
///
/// Storage caps default to `50 MB` ([maxBytes]) and `5,000` envelopes
/// ([maxEnvelopes]). When inserting an envelope would exceed either cap:
/// 1. Expired envelopes (`expiresAtEpochMs <= nowEpochMs`) are purged first.
/// 2. Non-own envelopes are evicted in strict order: exhausted relays
///    (`hopsLeft == 0`), then `relay`, then `receipt`, oldest
///    `firstSeenAtEpochMs` first.
/// 3. Own undelivered envelopes (`isOwnMessage == true` or
///    `priority == RelayPriority.ownUndelivered`) are **NEVER** silently
///    dropped. If space cannot be freed without evicting an own undelivered
///    envelope, [put] rejects the incoming envelope with `Err(StorageFailure)`
///    while leaving all stored own undelivered messages intact.
final class InMemoryRelayStore implements RelayStore {
  InMemoryRelayStore({
    MeshClock? clock,
    this.maxBytes = defaultMaxBytes,
    this.maxEnvelopes = defaultMaxEnvelopes,
  }) : _clock = clock ?? const SystemMeshClock() {
    if (maxBytes < 1) {
      throw ArgumentError.value(
        maxBytes,
        'maxBytes',
        'maxBytes must be at least 1.',
      );
    }
    if (maxEnvelopes < 1) {
      throw ArgumentError.value(
        maxEnvelopes,
        'maxEnvelopes',
        'maxEnvelopes must be at least 1.',
      );
    }
  }

  /// Default maximum total wire bytes held in the relay store (50 MB).
  static const int defaultMaxBytes =
      AppSettingsRecord.defaultRelayStorageCapBytes;

  /// Default maximum number of envelopes held in the relay store (5,000).
  static const int defaultMaxEnvelopes =
      AppSettingsRecord.defaultRelayMaxEnvelopes;

  /// Hard byte budget enforced across stored envelopes.
  final int maxBytes;

  /// Hard envelope count budget enforced across stored envelopes.
  final int maxEnvelopes;

  final MeshClock _clock;
  final Map<String, StoredRelayEnvelope> _envelopes =
      HashMap<String, StoredRelayEnvelope>();
  final Map<String, int> _forwardCounts = HashMap<String, int>();
  int _totalBytes = 0;

  /// Synchronous snapshot of total wire bytes currently stored.
  int get currentTotalBytes => _totalBytes;

  /// Synchronous snapshot of the number of envelopes currently stored.
  int get currentCount => _envelopes.length;

  /// Synchronous lookup by [msgIdHex], or `null` if absent.
  StoredRelayEnvelope? getById(String msgIdHex) => _envelopes[msgIdHex];

  /// Returns whether [msgIdHex] has been forwarded at least once.
  bool isForwarded(String msgIdHex) => (_forwardCounts[msgIdHex] ?? 0) > 0;

  /// Returns how many times [msgIdHex] has been marked forwarded.
  int forwardCount(String msgIdHex) => _forwardCounts[msgIdHex] ?? 0;

  /// Returns all stored envelopes sorted by outbound transmission priority:
  /// 1. Priority tier descending (`ownUndelivered > receipt > relay`).
  /// 2. Within `ownUndelivered`: unforwarded (`queued`) before forwarded
  ///    (`relayed`), then oldest `firstSeenAtEpochMs` first.
  /// 3. Within `receipt`: oldest `firstSeenAtEpochMs` first, then soonest
  ///    `expiresAtEpochMs`.
  /// 4. Within `relay`: higher `hopsLeft` first, then oldest
  ///    `firstSeenAtEpochMs` first.
  List<StoredRelayEnvelope> listOrderedByPriority() {
    final items = _envelopes.values.toList()..sort(_compareForTransmission);
    return List<StoredRelayEnvelope>.unmodifiable(items);
  }

  @override
  Future<bool> contains(String msgIdHex) async =>
      _envelopes.containsKey(msgIdHex);

  @override
  Future<StoredRelayEnvelope?> get(String msgIdHex) async =>
      _envelopes[msgIdHex];

  @override
  Future<List<StoredRelayEnvelope>> listAll() async => listOrderedByPriority();

  @override
  Future<List<StoredRelayEnvelope>> listActive(int nowEpochMs) async {
    final active =
        _envelopes.values
            .where((envelope) => envelope.expiresAtEpochMs > nowEpochMs)
            .toList()
          ..sort(_compareForTransmission);
    return List<StoredRelayEnvelope>.unmodifiable(active);
  }

  /// Inserts or updates [envelope] while strictly preserving [maxBytes],
  /// [maxEnvelopes], and the non-eviction invariant for own undelivered
  /// messages.
  ///
  /// Returns `Ok(null)` when stored, or `Err(StorageFailure)` if capacity
  /// cannot be satisfied without dropping an own undelivered message.
  @override
  Future<Result<void, StorageFailure>> put(
    StoredRelayEnvelope envelope, {
    int? nowEpochMs,
  }) async {
    if (envelope.sizeBytes > maxBytes) {
      return Err<void, StorageFailure>(
        StorageFailure(
          code: 'RELAY_STORAGE_FULL',
          message:
              'Envelope size (${envelope.sizeBytes}B) exceeds relay store '
              'cap (${maxBytes}B).',
        ),
      );
    }

    final existing = _envelopes[envelope.msgIdHex];
    final additionalBytes = existing == null
        ? envelope.sizeBytes
        : envelope.sizeBytes - existing.sizeBytes;
    final additionalCount = existing == null ? 1 : 0;

    if (_fitsWithinCaps(additionalBytes, additionalCount)) {
      _storeDirect(envelope, existing);
      return const Ok<void, StorageFailure>(null);
    }

    // Step 1: Purge all expired envelopes first.
    final effectiveNow = nowEpochMs ?? _clock.nowEpochMs();
    _purgeExpiredSync(effectiveNow, excludeMsgIdHex: envelope.msgIdHex);

    final existingAfterPurge = _envelopes[envelope.msgIdHex];
    final bytesNeededAfterPurge = existingAfterPurge == null
        ? envelope.sizeBytes
        : envelope.sizeBytes - existingAfterPurge.sizeBytes;
    final countNeededAfterPurge = existingAfterPurge == null ? 1 : 0;

    if (_fitsWithinCaps(bytesNeededAfterPurge, countNeededAfterPurge)) {
      _storeDirect(envelope, existingAfterPurge);
      return const Ok<void, StorageFailure>(null);
    }

    // Step 2: Plan eviction of lowest-priority non-own envelopes (exhausted
    // relays, then relay, then receipt; oldest firstSeenAtEpochMs first).
    final candidates =
        _envelopes.values
            .where(
              (candidate) =>
                  candidate.msgIdHex != envelope.msgIdHex &&
                  !_isProtectedOwn(candidate),
            )
            .toList()
          ..sort(_compareForEviction);

    var freedBytes = 0;
    var freedCount = 0;
    final toEvict = <String>[];

    for (final candidate in candidates) {
      toEvict.add(candidate.msgIdHex);
      freedBytes += candidate.sizeBytes;
      freedCount++;
      if (_fitsWithinCaps(
        bytesNeededAfterPurge - freedBytes,
        countNeededAfterPurge - freedCount,
      )) {
        break;
      }
    }

    // Step 3: NEVER drop own undelivered envelopes. Reject incoming envelope
    // cleanly without touching existing non-expired messages if space still
    // cannot be satisfied.
    if (!_fitsWithinCaps(
      bytesNeededAfterPurge - freedBytes,
      countNeededAfterPurge - freedCount,
    )) {
      final kind = _isProtectedOwn(envelope) ? 'own' : 'relay';
      return Err<void, StorageFailure>(
        StorageFailure(
          code: 'RELAY_STORAGE_FULL',
          message:
              'Cannot store $kind envelope without evicting protected own '
              'undelivered messages.',
        ),
      );
    }

    toEvict.forEach(_removeDirect);

    _storeDirect(envelope, _envelopes[envelope.msgIdHex]);
    return const Ok<void, StorageFailure>(null);
  }

  /// Marks [msgIdHex] as having been forwarded to at least one peer.
  Future<void> markForwarded(String msgIdHex) async {
    if (!_envelopes.containsKey(msgIdHex)) {
      return;
    }
    _forwardCounts[msgIdHex] = (_forwardCounts[msgIdHex] ?? 0) + 1;
  }

  /// Decrements the remaining Spray-and-Wait copy budget for [msgIdHex] to
  /// [newCopiesLeft].
  Future<void> decrementCopies(String msgIdHex, int newCopiesLeft) async {
    if (newCopiesLeft < 0) {
      throw ArgumentError.value(
        newCopiesLeft,
        'newCopiesLeft',
        'newCopiesLeft must be non-negative.',
      );
    }
    final existing = _envelopes[msgIdHex];
    if (existing == null) {
      return;
    }
    if (newCopiesLeft > existing.copiesLeft) {
      throw ArgumentError.value(
        newCopiesLeft,
        'newCopiesLeft',
        'newCopiesLeft ($newCopiesLeft) cannot exceed current copiesLeft '
            '(${existing.copiesLeft}).',
      );
    }
    await updateCopiesLeft(msgIdHex, newCopiesLeft);
  }

  @override
  Future<void> updateCopiesLeft(String msgIdHex, int copiesLeft) async {
    if (copiesLeft < 0) {
      throw ArgumentError.value(
        copiesLeft,
        'copiesLeft',
        'copiesLeft must be non-negative.',
      );
    }
    final existing = _envelopes[msgIdHex];
    if (existing == null) {
      return;
    }
    _envelopes[msgIdHex] = StoredRelayEnvelope(
      msgIdHex: existing.msgIdHex,
      rawBytes: existing.rawBytes,
      expiresAtEpochMs: existing.expiresAtEpochMs,
      hopsLeft: existing.hopsLeft,
      copiesLeft: copiesLeft,
      priority: existing.priority,
      firstSeenAtEpochMs: existing.firstSeenAtEpochMs,
      isOwnMessage: existing.isOwnMessage,
    );
  }

  @override
  Future<void> remove(String msgIdHex) async {
    _removeDirect(msgIdHex);
  }

  @override
  Future<int> purgeExpired(int nowEpochMs) async =>
      _purgeExpiredSync(nowEpochMs);

  @override
  Future<int> totalBytes() async => _totalBytes;

  @override
  Future<int> count() async => _envelopes.length;

  @override
  Future<void> clear() async {
    _envelopes.clear();
    _forwardCounts.clear();
    _totalBytes = 0;
  }

  bool _fitsWithinCaps(int deltaBytes, int deltaCount) =>
      _totalBytes + deltaBytes <= maxBytes &&
      _envelopes.length + deltaCount <= maxEnvelopes;

  void _storeDirect(
    StoredRelayEnvelope envelope,
    StoredRelayEnvelope? existing,
  ) {
    if (existing != null) {
      _totalBytes -= existing.sizeBytes;
    }
    _envelopes[envelope.msgIdHex] = envelope;
    _totalBytes += envelope.sizeBytes;
  }

  void _removeDirect(String msgIdHex) {
    final removed = _envelopes.remove(msgIdHex);
    if (removed != null) {
      _totalBytes -= removed.sizeBytes;
      _forwardCounts.remove(msgIdHex);
    }
  }

  int _purgeExpiredSync(int nowEpochMs, {String? excludeMsgIdHex}) {
    final expiredIds = <String>[];
    for (final entry in _envelopes.entries) {
      if (entry.key == excludeMsgIdHex) {
        continue;
      }
      if (entry.value.expiresAtEpochMs <= nowEpochMs) {
        expiredIds.add(entry.key);
      }
    }
    expiredIds.forEach(_removeDirect);
    return expiredIds.length;
  }

  static bool _isProtectedOwn(StoredRelayEnvelope envelope) =>
      envelope.isOwnMessage ||
      envelope.priority == RelayPriority.ownUndelivered;

  static int _effectivePriorityLevel(StoredRelayEnvelope envelope) =>
      _isProtectedOwn(envelope)
      ? RelayPriority.ownUndelivered.level
      : envelope.priority.level;

  int _compareForTransmission(StoredRelayEnvelope a, StoredRelayEnvelope b) {
    final priorityCmp = _effectivePriorityLevel(b).compareTo(
      _effectivePriorityLevel(a),
    );
    if (priorityCmp != 0) {
      return priorityCmp;
    }

    if (_isProtectedOwn(a)) {
      final aForwarded = isForwarded(a.msgIdHex) ? 1 : 0;
      final bForwarded = isForwarded(b.msgIdHex) ? 1 : 0;
      final forwardCmp = aForwarded.compareTo(bForwarded);
      if (forwardCmp != 0) {
        return forwardCmp;
      }
      final seenCmp = a.firstSeenAtEpochMs.compareTo(b.firstSeenAtEpochMs);
      if (seenCmp != 0) {
        return seenCmp;
      }
      return a.msgIdHex.compareTo(b.msgIdHex);
    }

    if (a.priority == RelayPriority.relay) {
      final hopsCmp = b.hopsLeft.compareTo(a.hopsLeft);
      if (hopsCmp != 0) {
        return hopsCmp;
      }
    }

    final seenCmp = a.firstSeenAtEpochMs.compareTo(b.firstSeenAtEpochMs);
    if (seenCmp != 0) {
      return seenCmp;
    }
    final expiryCmp = a.expiresAtEpochMs.compareTo(b.expiresAtEpochMs);
    if (expiryCmp != 0) {
      return expiryCmp;
    }
    return a.msgIdHex.compareTo(b.msgIdHex);
  }

  static int _compareForEviction(StoredRelayEnvelope a, StoredRelayEnvelope b) {
    // Exhausted relay envelopes (hopsLeft == 0) are evicted first.
    final aExhaustedRelay = a.priority == RelayPriority.relay && a.hopsLeft == 0
        ? 0
        : 1;
    final bExhaustedRelay = b.priority == RelayPriority.relay && b.hopsLeft == 0
        ? 0
        : 1;
    final exhaustedCmp = aExhaustedRelay.compareTo(bExhaustedRelay);
    if (exhaustedCmp != 0) {
      return exhaustedCmp;
    }

    // Lower priority tier evicted first (relay < receipt).
    final priorityCmp = _effectivePriorityLevel(a).compareTo(
      _effectivePriorityLevel(b),
    );
    if (priorityCmp != 0) {
      return priorityCmp;
    }

    // Oldest firstSeenAtEpochMs evicted first.
    final seenCmp = a.firstSeenAtEpochMs.compareTo(b.firstSeenAtEpochMs);
    if (seenCmp != 0) {
      return seenCmp;
    }

    // Soonest expiry evicted first.
    final expiryCmp = a.expiresAtEpochMs.compareTo(b.expiresAtEpochMs);
    if (expiryCmp != 0) {
      return expiryCmp;
    }

    return a.msgIdHex.compareTo(b.msgIdHex);
  }
}
