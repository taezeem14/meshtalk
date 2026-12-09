import 'dart:collection';

import 'package:collection/collection.dart';
import 'package:meshtalk/core/interfaces/dedup_store.dart';
import 'package:meshtalk/core/utils/clock.dart';

/// In-memory bounded deduplication and replay-defense cache.
///
/// Retains each seen `msgIdHex` until `expiresAtEpochMs + graceMs` (default
/// 1 hour grace window) so replayed or delayed envelopes are ignored without
/// re-relaying or re-delivering.
///
/// Enforces a hard [maxEntries] cap with oldest-expiry eviction so an envelope
/// flood cannot exhaust device memory.
final class InMemoryDedupStore implements DedupStore {
  InMemoryDedupStore({
    this.graceMs = defaultGraceMs,
    this.maxEntries = defaultMaxEntries,
    MeshClock? clock,
  }) : _clock = clock {
    if (graceMs < 0) {
      throw ArgumentError.value(
        graceMs,
        'graceMs',
        'graceMs must be non-negative.',
      );
    }
    if (maxEntries < 1) {
      throw ArgumentError.value(
        maxEntries,
        'maxEntries',
        'maxEntries must be at least 1.',
      );
    }
  }

  /// Default clock-skew grace window added to each envelope expiry (1 hour).
  static const int defaultGraceMs = 3600000;

  /// Default maximum number of tracked seen message IDs.
  static const int defaultMaxEntries = 50000;

  /// Additional milliseconds retained past `expiresAtEpochMs`.
  final int graceMs;

  /// Hard upper bound on tracked entries before oldest-expiry eviction occurs.
  final int maxEntries;

  final MeshClock? _clock;
  final Map<String, int> _entries = HashMap<String, int>();
  final HeapPriorityQueue<_DedupHeapNode> _expiryHeap =
      HeapPriorityQueue<_DedupHeapNode>(_compareNodes);
  int _sequence = 0;

  static int _compareNodes(_DedupHeapNode a, _DedupHeapNode b) {
    final cmp = a.retainUntilEpochMs.compareTo(b.retainUntilEpochMs);
    if (cmp != 0) {
      return cmp;
    }
    return a.sequence.compareTo(b.sequence);
  }

  /// Returns `true` if [msgIdHex] has been seen and is still retained.
  ///
  /// When [nowEpochMs] is provided (or a [MeshClock] was supplied to the
  /// constructor), entries whose retention deadline is at or before that
  /// timestamp are treated as expired (`false`).
  @override
  Future<bool> hasSeen(String msgIdHex, {int? nowEpochMs}) async {
    final retainUntil = _entries[msgIdHex];
    if (retainUntil == null) {
      return false;
    }
    final effectiveNow = nowEpochMs ?? _clock?.nowEpochMs();
    if (effectiveNow != null && retainUntil <= effectiveNow) {
      return false;
    }
    return true;
  }

  /// Records [msgIdHex] as seen until `expiresAtEpochMs + graceMs`.
  ///
  /// If [msgIdHex] is already present, its retention deadline is extended if
  /// the new deadline is later (never shortened). If inserting a new entry
  /// would exceed [maxEntries], expired entries (when a clock is available)
  /// and then the oldest-expiry entries are evicted to stay within budget.
  @override
  Future<void> markSeen(String msgIdHex, int expiresAtEpochMs) async {
    final retainUntil = expiresAtEpochMs + graceMs;
    final existing = _entries[msgIdHex];
    if (existing != null) {
      if (retainUntil > existing) {
        _entries[msgIdHex] = retainUntil;
        _expiryHeap.add(
          _DedupHeapNode(
            msgIdHex: msgIdHex,
            retainUntilEpochMs: retainUntil,
            sequence: _sequence++,
          ),
        );
        _compactHeapIfNeeded();
      }
      return;
    }

    if (_entries.length >= maxEntries) {
      if (_clock != null) {
        _purgeExpiredSync(_clock.nowEpochMs());
      }
      _evictOldestUntilUnderCap();
    }

    _entries[msgIdHex] = retainUntil;
    _expiryHeap.add(
      _DedupHeapNode(
        msgIdHex: msgIdHex,
        retainUntilEpochMs: retainUntil,
        sequence: _sequence++,
      ),
    );
    _compactHeapIfNeeded();
  }

  /// Deletes all entries whose retention deadline (`expiresAtEpochMs + graceMs`)
  /// is at or before [nowEpochMs], returning the number of removed entries.
  @override
  Future<int> purgeExpired(int nowEpochMs) async {
    return _purgeExpiredSync(nowEpochMs);
  }

  @override
  Future<int> count() async => _entries.length;

  /// Returns the retention deadline (`expiresAtEpochMs + graceMs`) for
  /// [msgIdHex], or `null` if not currently tracked.
  int? retainedUntil(String msgIdHex) => _entries[msgIdHex];

  /// Removes all tracked entries from the cache.
  Future<void> clear() async {
    _entries.clear();
    _expiryHeap.clear();
    _sequence = 0;
  }

  int _purgeExpiredSync(int nowEpochMs) {
    var removed = 0;
    while (_expiryHeap.isNotEmpty &&
        _expiryHeap.first.retainUntilEpochMs <= nowEpochMs) {
      final node = _expiryHeap.removeFirst();
      final currentDeadline = _entries[node.msgIdHex];
      if (currentDeadline != null &&
          currentDeadline == node.retainUntilEpochMs) {
        _entries.remove(node.msgIdHex);
        removed++;
      }
    }
    return removed;
  }

  void _evictOldestUntilUnderCap() {
    while (_entries.length >= maxEntries && _expiryHeap.isNotEmpty) {
      final node = _expiryHeap.removeFirst();
      final currentDeadline = _entries[node.msgIdHex];
      if (currentDeadline != null &&
          currentDeadline == node.retainUntilEpochMs) {
        _entries.remove(node.msgIdHex);
      }
    }
  }

  void _compactHeapIfNeeded() {
    if (_expiryHeap.length > maxEntries * 2 &&
        _expiryHeap.length > _entries.length * 2) {
      _expiryHeap.clear();
      for (final entry in _entries.entries) {
        _expiryHeap.add(
          _DedupHeapNode(
            msgIdHex: entry.key,
            retainUntilEpochMs: entry.value,
            sequence: _sequence++,
          ),
        );
      }
    }
  }
}

final class _DedupHeapNode {
  const _DedupHeapNode({
    required this.msgIdHex,
    required this.retainUntilEpochMs,
    required this.sequence,
  });

  final String msgIdHex;
  final int retainUntilEpochMs;
  final int sequence;
}
