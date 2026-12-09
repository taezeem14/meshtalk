/// Deterministic UTC clock abstraction used across the pure-Dart core.
///
/// Protocol timestamps, envelope expiry checks, recipient tag day rotation,
/// and simulator schedules depend exclusively on [MeshClock] rather than
/// calling [DateTime.now] directly.
abstract interface class MeshClock {
  /// Returns the current wall-clock time in UTC.
  DateTime nowUtc();

  /// Returns milliseconds since the Unix epoch (UTC).
  int nowEpochMs();

  /// Returns the current UTC day number used for rotating recipient tags:
  /// `nowUtc().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay`.
  int currentDayNumber();
}

/// Production clock backed by the device's system UTC clock.
final class SystemMeshClock implements MeshClock {
  const SystemMeshClock();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();

  @override
  int nowEpochMs() => nowUtc().millisecondsSinceEpoch;

  @override
  int currentDayNumber() => nowEpochMs() ~/ Duration.millisecondsPerDay;
}

/// Mutable deterministic clock for unit tests and the mesh network simulator.
final class ManualMeshClock implements MeshClock {
  ManualMeshClock(DateTime initialTime) : _nowUtc = initialTime.toUtc();

  factory ManualMeshClock.fromEpochMs(int epochMs) => ManualMeshClock(
    DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true),
  );

  DateTime _nowUtc;

  @override
  DateTime nowUtc() => _nowUtc;

  @override
  int nowEpochMs() => _nowUtc.millisecondsSinceEpoch;

  @override
  int currentDayNumber() => nowEpochMs() ~/ Duration.millisecondsPerDay;

  /// Advances the clock forward by a non-negative [delta].
  void advance(Duration delta) {
    if (delta.isNegative) {
      throw ArgumentError.value(
        delta,
        'delta',
        'Duration passed to advance() must be non-negative.',
      );
    }
    _nowUtc = _nowUtc.add(delta);
  }

  /// Sets the clock to an explicit UTC instant (useful for clock-skew tests).
  void setNow(DateTime newTime) {
    _nowUtc = newTime.toUtc();
  }

  /// Sets the clock to an explicit Unix epoch millisecond timestamp (UTC).
  void setEpochMs(int epochMs) {
    _nowUtc = DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true);
  }
}
