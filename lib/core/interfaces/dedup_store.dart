/// Persistence contract for the seen-envelope deduplication and replay-defense
/// cache.
///
/// Seen message IDs are retained until `expiresAtEpochMs` plus a clock-skew
/// grace window so replayed envelopes are rejected without re-relaying or
/// re-delivering.
abstract interface class DedupStore {
  /// Returns `true` if [msgIdHex] has already been seen and has not been purged.
  Future<bool> hasSeen(String msgIdHex);

  /// Records [msgIdHex] as seen until [expiresAtEpochMs].
  Future<void> markSeen(String msgIdHex, int expiresAtEpochMs);

  /// Deletes all entries whose expiry timestamp is at or before [nowEpochMs]
  /// and returns the number of entries removed.
  Future<int> purgeExpired(int nowEpochMs);

  /// Returns the current number of tracked seen message IDs.
  Future<int> count();
}
