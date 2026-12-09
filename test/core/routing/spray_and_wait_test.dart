import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/core/routing/spray_and_wait.dart';

StoredRelayEnvelope _env({
  int copiesLeft = 8,
  RelayPriority priority = RelayPriority.relay,
  bool isOwnMessage = false,
}) {
  return StoredRelayEnvelope(
    msgIdHex: 'aa' * 32,
    rawBytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
    expiresAtEpochMs: 1000000,
    hopsLeft: 6,
    copiesLeft: copiesLeft,
    priority: priority,
    firstSeenAtEpochMs: 1000,
    isOwnMessage: isOwnMessage,
  );
}

void main() {
  group('SprayAndWaitPolicy', () {
    const policy = SprayAndWaitPolicy();

    test('binarySplit splits even, odd, and wait-phase budgets accurately', () {
      expect(
        policy.binarySplit(8),
        const CopySplitResult(retainedCopies: 4, handedOffCopies: 4),
      );
      expect(
        policy.binarySplit(5),
        const CopySplitResult(retainedCopies: 3, handedOffCopies: 2),
      );
      expect(
        policy.binarySplit(3),
        const CopySplitResult(retainedCopies: 2, handedOffCopies: 1),
      );
      expect(
        policy.binarySplit(2),
        const CopySplitResult(retainedCopies: 1, handedOffCopies: 1),
      );
      expect(
        policy.binarySplit(1),
        const CopySplitResult(retainedCopies: 1, handedOffCopies: 0),
      );
      expect(
        policy.binarySplit(0),
        const CopySplitResult(retainedCopies: 1, handedOffCopies: 0),
      );
    });

    test('CopySplitResult value equality, hashCode, and toString work', () {
      const a = CopySplitResult(retainedCopies: 4, handedOffCopies: 4);
      const b = CopySplitResult(retainedCopies: 4, handedOffCopies: 4);
      const c = CopySplitResult(retainedCopies: 2, handedOffCopies: 2);
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect(a.toString(), contains('retained: 4'));
    });

    test('initialCopiesForRelayedEnvelope halves budget per hop safely', () {
      expect(
        policy.initialCopiesForRelayedEnvelope(hopsLeft: 7, maxHops: 8),
        4,
      );
      expect(
        policy.initialCopiesForRelayedEnvelope(hopsLeft: 6, maxHops: 8),
        2,
      );
      expect(
        policy.initialCopiesForRelayedEnvelope(hopsLeft: 5, maxHops: 8),
        1,
      );
      expect(
        policy.initialCopiesForRelayedEnvelope(hopsLeft: 0, maxHops: 8),
        1,
      );
      expect(
        policy.initialCopiesForRelayedEnvelope(hopsLeft: 8, maxHops: 8),
        4,
      );
    });

    test(
      'shouldTransmit distinguishes Spray phase, Wait phase, and receipts',
      () {
        expect(policy.shouldTransmit(_env(copiesLeft: 4)), isTrue);
        expect(policy.shouldTransmit(_env(copiesLeft: 1)), isFalse);
        expect(
          policy.shouldTransmit(_env(copiesLeft: 1), peerIsLikelyTarget: true),
          isTrue,
        );
        expect(
          policy.shouldTransmit(
            _env(copiesLeft: 1, priority: RelayPriority.receipt),
          ),
          isTrue,
        );
        expect(
          policy.shouldTransmit(
            _env(
              copiesLeft: 1,
              priority: RelayPriority.ownUndelivered,
              isOwnMessage: true,
            ),
          ),
          isTrue,
        );
        expect(
          policy.shouldTransmit(
            _env(
              copiesLeft: 1,
              priority: RelayPriority.ownUndelivered,
              isOwnMessage: true,
            ),
            allowWaitPhaseDirectDelivery: false,
          ),
          isFalse,
        );
      },
    );
  });
}
