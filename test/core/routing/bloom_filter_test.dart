import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/routing/bloom_filter.dart';

/// Deterministic, fast 32-byte non-cryptographic test mixer producing uniform
/// 256-bit outputs for Bloom filter statistical testing.
Uint8List _testHash32(Uint8List input) {
  final out = Uint8List(32);
  final view = ByteData.sublistView(out);

  for (var lane = 0; lane < 8; lane++) {
    var acc = (0x811c9dc5 ^ ((lane + 1) * 0x01010101)) & 0xffffffff;
    for (var i = 0; i < input.length; i++) {
      acc = (acc ^ (input[i] + ((i + lane) * 0x9e3779b1))) & 0xffffffff;
      acc = (acc * 0x01000193) & 0xffffffff;
      acc = (acc ^ (acc >> 13)) & 0xffffffff;
    }
    acc = (acc ^ (acc >> 16)) & 0xffffffff;
    acc = (acc * 0x7feb352d) & 0xffffffff;
    acc = (acc ^ (acc >> 15)) & 0xffffffff;
    acc = (acc * 0x846ca68b) & 0xffffffff;
    acc = (acc ^ (acc >> 16)) & 0xffffffff;

    view.setUint32(lane * 4, acc);
  }
  return out;
}

Uint8List _makeSalt(int seed) =>
    Uint8List.fromList(List<int>.generate(16, (i) => (seed * 31 + i) & 0xff));

Uint8List _makeItemId(int index, {int prefix = 0}) {
  final id = Uint8List(32);
  ByteData.sublistView(id)
    ..setUint32(0, prefix)
    ..setUint32(4, index)
    ..setUint32(8, index ^ 0x5a5a5a5a)
    ..setUint32(12, (index * 17) & 0xffffffff);
  return id;
}

void main() {
  group('MeshBloomFilter', () {
    test('sizes optimally for zero, small, medium, and large item counts', () {
      final salt = _makeSalt(1);

      final empty = MeshBloomFilter.forItemCount(
        0,
        salt: salt,
        hashFn: _testHash32,
      );
      expect(empty.byteLength, MeshBloomFilter.minFilterBytes);
      expect(empty.bitLength, 16);
      expect(empty.hashCount, MeshBloomFilter.defaultHashCount);
      expect(empty.setBitCount, 0);

      final medium = MeshBloomFilter.forItemCount(
        500,
        salt: salt,
        hashFn: _testHash32,
      );
      // 500 * ~9.585 bits = 4793 bits -> 600 bytes (4800 bits), k = 7.
      expect(medium.byteLength, 600);
      expect(medium.bitLength, 4800);
      expect(medium.hashCount, 7);

      final clampedLarge = MeshBloomFilter.forItemCount(
        100000,
        salt: salt,
        hashFn: _testHash32,
        maxBytes: 1024,
      );
      expect(clampedLarge.byteLength, 1024);
      expect(clampedLarge.bitLength, 8192);
      expect(
        clampedLarge.hashCount,
        inInclusiveRange(
          MeshBloomFilter.minHashCount,
          MeshBloomFilter.maxHashCount,
        ),
      );
    });

    test(
      'has 0% false negatives and <= 3% false positives on 500 items',
      () {
        const insertedCount = 500;
        const unseenCount = 5000;
        final filter = MeshBloomFilter.forItemCount(
          insertedCount,
          salt: _makeSalt(42),
          hashFn: _testHash32,
        );

        final inserted = List<Uint8List>.generate(
          insertedCount,
          (i) => _makeItemId(i, prefix: 1),
        )..forEach(filter.add);

        // Strict 0% false negatives.
        for (final item in inserted) {
          expect(filter.mightContain(item), isTrue);
        }
        expect(filter.setBitCount, greaterThan(0));

        // Measure empirical false-positive rate over 5,000 unseen items.
        var falsePositives = 0;
        for (var i = 0; i < unseenCount; i++) {
          if (filter.mightContain(_makeItemId(i, prefix: 2))) {
            falsePositives++;
          }
        }
        final fpr = falsePositives / unseenCount;
        expect(fpr, lessThanOrEqualTo(0.03));
      },
    );

    test('round-trips cleanly via bytes, hashCount, and salt', () {
      final salt = _makeSalt(7);
      final original = MeshBloomFilter.forItemCount(
        128,
        salt: salt,
        hashFn: _testHash32,
      );

      for (var i = 0; i < 128; i++) {
        original.add(_makeItemId(i, prefix: 10));
      }

      final restored = MeshBloomFilter.fromBytes(
        bytes: original.bytes,
        hashCount: original.hashCount,
        salt: original.salt,
        hashFn: _testHash32,
      );

      expect(restored.bytes, equals(original.bytes));
      expect(restored.hashCount, equals(original.hashCount));
      expect(restored.salt, equals(original.salt));
      expect(restored.setBitCount, equals(original.setBitCount));

      for (var i = 0; i < 128; i++) {
        expect(restored.mightContain(_makeItemId(i, prefix: 10)), isTrue);
      }
      for (var i = 0; i < 128; i++) {
        final probe = _makeItemId(i, prefix: 99);
        expect(
          restored.mightContain(probe),
          equals(original.mightContain(probe)),
        );
      }
    });

    test('uses session salt so distinct salts produce independent bitmaps', () {
      final filterA = MeshBloomFilter.forItemCount(
        100,
        salt: _makeSalt(1),
        hashFn: _testHash32,
      );
      final filterB = MeshBloomFilter.forItemCount(
        100,
        salt: _makeSalt(2),
        hashFn: _testHash32,
      );

      for (var i = 0; i < 50; i++) {
        final item = _makeItemId(i);
        filterA.add(item);
        filterB.add(item);
      }

      expect(filterA.bytes, isNot(equals(filterB.bytes)));
    });

    test('defensively copies salt and bytes buffers', () {
      final inputSalt = _makeSalt(9);
      final filter = MeshBloomFilter.forItemCount(
        32,
        salt: inputSalt,
        hashFn: _testHash32,
      );
      final item = _makeItemId(5);
      filter.add(item);

      // Mutate original salt and returned views.
      inputSalt.fillRange(0, inputSalt.length, 0xff);
      final exportedBytes = filter.bytes..fillRange(0, filter.byteLength, 0);
      final exportedSalt = filter.salt..fillRange(0, 16, 0);

      expect(exportedBytes.every((b) => b == 0), isTrue);
      expect(exportedSalt.every((b) => b == 0), isTrue);
      expect(filter.mightContain(item), isTrue);
    });

    test('validates bounds strictly in forItemCount and fromBytes', () {
      final validSalt = _makeSalt(3);
      final badSalt = Uint8List(15);

      expect(
        () => MeshBloomFilter.forItemCount(
          -1,
          salt: validSalt,
          hashFn: _testHash32,
        ),
        throwsArgumentError,
      );
      expect(
        () => MeshBloomFilter.forItemCount(
          10,
          salt: badSalt,
          hashFn: _testHash32,
        ),
        throwsArgumentError,
      );
      expect(
        () => MeshBloomFilter.forItemCount(
          10,
          salt: validSalt,
          hashFn: _testHash32,
          maxBytes: 1,
        ),
        throwsArgumentError,
      );
      expect(
        () => MeshBloomFilter.forItemCount(
          10,
          salt: validSalt,
          hashFn: _testHash32,
          targetFalsePositiveRate: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => MeshBloomFilter.forItemCount(
          10,
          salt: validSalt,
          hashFn: _testHash32,
          targetFalsePositiveRate: 1,
        ),
        throwsArgumentError,
      );
      expect(
        () => MeshBloomFilter.forItemCount(
          10,
          salt: validSalt,
          hashFn: _testHash32,
          targetFalsePositiveRate: double.nan,
        ),
        throwsArgumentError,
      );

      // fromBytes bounds checks.
      expect(
        () => MeshBloomFilter.fromBytes(
          bytes: Uint8List(1),
          hashCount: 7,
          salt: validSalt,
          hashFn: _testHash32,
        ),
        throwsArgumentError,
      );
      expect(
        () => MeshBloomFilter.fromBytes(
          bytes: Uint8List(8193),
          hashCount: 7,
          salt: validSalt,
          hashFn: _testHash32,
        ),
        throwsArgumentError,
      );
      expect(
        () => MeshBloomFilter.fromBytes(
          bytes: Uint8List(16),
          hashCount: 0,
          salt: validSalt,
          hashFn: _testHash32,
        ),
        throwsArgumentError,
      );
      expect(
        () => MeshBloomFilter.fromBytes(
          bytes: Uint8List(16),
          hashCount: 17,
          salt: validSalt,
          hashFn: _testHash32,
        ),
        throwsArgumentError,
      );
      expect(
        () => MeshBloomFilter.fromBytes(
          bytes: Uint8List(16),
          hashCount: 7,
          salt: badSalt,
          hashFn: _testHash32,
        ),
        throwsArgumentError,
      );
      expect(
        () => MeshBloomFilter.fromBytes(
          bytes: Uint8List(16),
          hashCount: 7,
          salt: validSalt,
          hashFn: _testHash32,
          maxBytes: 1,
        ),
        throwsArgumentError,
      );
    });

    test('throws StateError when hashFn does not return 32 bytes', () {
      final filter = MeshBloomFilter.forItemCount(
        16,
        salt: _makeSalt(5),
        hashFn: (_) => Uint8List(16),
      );
      expect(() => filter.add(_makeItemId(1)), throwsStateError);
      expect(() => filter.mightContain(_makeItemId(1)), throwsStateError);
    });
  });
}
