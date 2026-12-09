import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/core/routing/adaptive_power_policy.dart';

void main() {
  group('AdaptivePowerPolicy', () {
    const policy = AdaptivePowerPolicy();

    test(
      'PowerMode.low stays low in background and boosts gently in foreground '
      'only when own messages wait with 0 peers',
      () {
        final bg = policy.resolve(
          userPreference: PowerMode.low,
          isAppForeground: false,
          pendingOwnMessages: 3,
          connectedPeerCount: 0,
        );
        expect(bg.effectivePowerMode, PowerMode.low);
        expect(bg.isForegroundBoosted, isFalse);
        expect(bg.dutyRatio, closeTo(5000 / 60000, 1e-6));

        final fgSearching = policy.resolve(
          userPreference: PowerMode.low,
          isAppForeground: true,
          pendingOwnMessages: 1,
          connectedPeerCount: 0,
        );
        expect(fgSearching.effectivePowerMode, PowerMode.balanced);
        expect(fgSearching.isForegroundBoosted, isTrue);

        final fgConnected = policy.resolve(
          userPreference: PowerMode.low,
          isAppForeground: true,
          pendingOwnMessages: 1,
          connectedPeerCount: 2,
        );
        expect(fgConnected.effectivePowerMode, PowerMode.low);
        expect(fgConnected.isForegroundBoosted, isFalse);
      },
    );

    test('PowerMode.balanced boosts to maxReach in foreground with pending own '
        'messages and returns to balanced in background', () {
      final fgPending = policy.resolve(
        userPreference: PowerMode.balanced,
        isAppForeground: true,
        pendingOwnMessages: 2,
        connectedPeerCount: 0,
      );
      expect(fgPending.effectivePowerMode, PowerMode.maxReach);
      expect(fgPending.isForegroundBoosted, isTrue);
      expect(fgPending.dutyRatio, 1.0);

      final bgPending = policy.resolve(
        userPreference: PowerMode.balanced,
        isAppForeground: false,
        pendingOwnMessages: 2,
        connectedPeerCount: 0,
      );
      expect(bgPending.effectivePowerMode, PowerMode.balanced);
      expect(bgPending.isForegroundBoosted, isFalse);
      expect(bgPending.dutyRatio, closeTo(10000 / 30000, 1e-6));
    });

    test('PowerMode.maxReach stays continuous and equality/toString hold', () {
      final a = policy.resolve(
        userPreference: PowerMode.maxReach,
        isAppForeground: false,
        pendingOwnMessages: 0,
        connectedPeerCount: 0,
      );
      final b = policy.resolve(
        userPreference: PowerMode.maxReach,
        isAppForeground: true,
        pendingOwnMessages: 5,
        connectedPeerCount: 3,
      );
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a.effectivePowerMode, PowerMode.maxReach);
      expect(a.toString(), contains('maxReach'));
    });
  });
}
