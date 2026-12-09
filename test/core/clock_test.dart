import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/utils/clock.dart';

void main() {
  group('SystemMeshClock', () {
    test('returns UTC timestamps and consistent day number', () {
      const clock = SystemMeshClock();
      final now = clock.nowUtc();
      final epochMs = clock.nowEpochMs();
      final dayNumber = clock.currentDayNumber();

      expect(now.isUtc, isTrue);
      expect((epochMs - now.millisecondsSinceEpoch).abs(), lessThan(5000));
      expect(dayNumber, epochMs ~/ Duration.millisecondsPerDay);
    });
  });

  group('ManualMeshClock', () {
    test('normalizes initial time to UTC and computes exact day number', () {
      final initial = DateTime.utc(2026, 5, 10, 23, 59, 59);
      final clock = ManualMeshClock(initial);

      expect(clock.nowUtc(), initial);
      expect(clock.nowUtc().isUtc, isTrue);
      expect(clock.nowEpochMs(), initial.millisecondsSinceEpoch);

      final expectedDay =
          initial.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
      expect(clock.currentDayNumber(), expectedDay);

      // Crossing midnight rolls currentDayNumber by +1.
      clock.advance(const Duration(seconds: 1));
      expect(clock.nowUtc(), DateTime.utc(2026, 5, 11));
      expect(clock.currentDayNumber(), expectedDay + 1);
    });

    test(
      'fromEpochMs, setNow, and setEpochMs mutate time deterministically',
      () {
        const dayMs = Duration.millisecondsPerDay;
        final clock = ManualMeshClock.fromEpochMs(10 * dayMs);

        expect(clock.nowEpochMs(), 10 * dayMs);
        expect(clock.currentDayNumber(), 10);

        clock.setNow(DateTime.utc(2030));
        expect(clock.nowUtc(), DateTime.utc(2030));

        clock.setEpochMs(25 * dayMs + 1234);
        expect(clock.nowEpochMs(), 25 * dayMs + 1234);
        expect(clock.currentDayNumber(), 25);
      },
    );

    test('advance throws ArgumentError for negative durations', () {
      final clock = ManualMeshClock(DateTime.utc(2026));
      expect(
        () => clock.advance(const Duration(milliseconds: -1)),
        throwsArgumentError,
      );
    });
  });
}
