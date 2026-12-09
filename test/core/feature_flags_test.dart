import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/utils/feature_flags.dart';

void main() {
  group('FeatureFlags', () {
    test('defaults have all advanced and stretch flags disabled', () {
      const flags = FeatureFlags.defaults;

      expect(flags.enableSprayAndWait, isFalse);
      expect(flags.enableContactHistoryRouting, isFalse);
      expect(flags.enableEmergencyBroadcast, isFalse);
      expect(flags.enableMediaChunking, isFalse);
      expect(flags.enableAlternativeTransports, isFalse);
      expect(flags.enableGroupChannels, isFalse);
    });

    test('copyWith updates only specified flags', () {
      final updated = FeatureFlags.defaults.copyWith(
        enableSprayAndWait: true,
        enableEmergencyBroadcast: true,
      );

      expect(updated.enableSprayAndWait, isTrue);
      expect(updated.enableEmergencyBroadcast, isTrue);
      expect(updated.enableContactHistoryRouting, isFalse);
      expect(updated.enableMediaChunking, isFalse);
      expect(updated.enableAlternativeTransports, isFalse);
      expect(updated.enableGroupChannels, isFalse);

      // Calling copyWith with no args preserves values.
      expect(updated.copyWith(), equals(updated));
    });

    test(
      'toMap and fromMap round-trip and tolerate missing/invalid entries',
      () {
        const original = FeatureFlags(
          enableSprayAndWait: true,
          enableContactHistoryRouting: true,
          enableMediaChunking: true,
          enableGroupChannels: true,
        );

        final roundTripped = FeatureFlags.fromMap(original.toMap());
        expect(roundTripped, equals(original));
        expect(roundTripped.hashCode, equals(original.hashCode));
        expect(roundTripped.toString(), contains('enableSprayAndWait: true'));

        final safeFallback = FeatureFlags.fromMap(const <String, Object?>{
          'enableSprayAndWait': 'not-a-bool',
          'enableAlternativeTransports': true,
        });
        expect(safeFallback.enableSprayAndWait, isFalse);
        expect(safeFallback.enableAlternativeTransports, isTrue);
        expect(safeFallback.enableGroupChannels, isFalse);
      },
    );
  });
}
