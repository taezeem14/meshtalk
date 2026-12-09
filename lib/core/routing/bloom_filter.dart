import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// 32-byte digest callback used by [MeshBloomFilter] (e.g., `crypto.blake2b256`).
typedef BloomHashFunction = Uint8List Function(Uint8List input);

/// Pure-Dart session-salted Bloom filter for compact mesh inventory exchange.
///
/// Uses enhanced double-hashing derived from a pluggable 32-byte hash function
/// combined with a 16-byte per-session [salt]. Salting ensures that if a rare
/// false positive skips an envelope during one sync session, a subsequent
/// encounter with a fresh salt uses independent bit positions and reconciles
/// the straggler.
final class MeshBloomFilter {
  MeshBloomFilter._({
    required Uint8List bytes,
    required this.hashCount,
    required Uint8List salt,
    required BloomHashFunction hashFn,
  }) : _bytes = bytes,
       _salt = salt,
       _hashFn = hashFn;

  /// Creates an empty Bloom filter sized optimally for [itemCount] items at
  /// [targetFalsePositiveRate], clamped to `16..(maxBytes * 8)` bits (multiple
  /// of 8) and `1..16` hash functions.
  factory MeshBloomFilter.forItemCount(
    int itemCount, {
    required Uint8List salt,
    required BloomHashFunction hashFn,
    int maxBytes = defaultMaxBytes,
    double targetFalsePositiveRate = defaultFalsePositiveRate,
  }) {
    if (itemCount < 0) {
      throw ArgumentError.value(
        itemCount,
        'itemCount',
        'itemCount must be non-negative.',
      );
    }
    _validateSalt(salt);
    _validateMaxBytes(maxBytes);
    if (targetFalsePositiveRate.isNaN ||
        targetFalsePositiveRate <= 0.0 ||
        targetFalsePositiveRate >= 1.0) {
      throw ArgumentError.value(
        targetFalsePositiveRate,
        'targetFalsePositiveRate',
        'targetFalsePositiveRate must be strictly between 0 and 1.',
      );
    }

    final int byteCount;
    final int hashCount;
    if (itemCount == 0) {
      byteCount = minFilterBytes;
      hashCount = defaultHashCount;
    } else {
      final rawBits =
          (-itemCount *
                  math.log(targetFalsePositiveRate) /
                  (math.ln2 * math.ln2))
              .ceil();
      byteCount = ((rawBits + 7) ~/ 8).clamp(minFilterBytes, maxBytes);
      final bitCount = byteCount * 8;
      hashCount = ((bitCount / itemCount) * math.ln2).round().clamp(
        minHashCount,
        maxHashCount,
      );
    }

    return MeshBloomFilter._(
      bytes: Uint8List(byteCount),
      hashCount: hashCount,
      salt: Uint8List.fromList(salt),
      hashFn: hashFn,
    );
  }

  /// Reconstructs a [MeshBloomFilter] from wire-received [bytes], strictly
  /// validating byte length, [hashCount], and [salt] bounds.
  factory MeshBloomFilter.fromBytes({
    required Uint8List bytes,
    required int hashCount,
    required Uint8List salt,
    required BloomHashFunction hashFn,
    int maxBytes = defaultMaxBytes,
  }) {
    _validateMaxBytes(maxBytes);
    if (bytes.length < minFilterBytes || bytes.length > maxBytes) {
      throw ArgumentError.value(
        bytes.length,
        'bytes.length',
        'Bloom filter byte length must be between $minFilterBytes and '
            '$maxBytes inclusive.',
      );
    }
    if (hashCount < minHashCount || hashCount > maxHashCount) {
      throw ArgumentError.value(
        hashCount,
        'hashCount',
        'hashCount must be between $minHashCount and $maxHashCount inclusive.',
      );
    }
    _validateSalt(salt);

    return MeshBloomFilter._(
      bytes: Uint8List.fromList(bytes),
      hashCount: hashCount,
      salt: Uint8List.fromList(salt),
      hashFn: hashFn,
    );
  }

  /// Required session salt length in bytes.
  static const int saltBytes = 16;

  /// Minimum filter size in bytes (16 bits).
  static const int minFilterBytes = 2;

  /// Default maximum filter size in bytes (8 KiB).
  static const int defaultMaxBytes = 8192;

  /// Default target false-positive probability (1%).
  static const double defaultFalsePositiveRate = 0.01;

  /// Minimum permitted number of hash probes.
  static const int minHashCount = 1;

  /// Maximum permitted number of hash probes.
  static const int maxHashCount = 16;

  /// Default number of hash probes for an empty filter (~7 for 1% FPR).
  static const int defaultHashCount = 7;

  /// Expected byte length returned by [BloomHashFunction].
  static const int expectedHashOutputBytes = 32;

  static final Uint8List _domainSeparator = Uint8List.fromList(
    utf8.encode('meshtalk-v1-bloom'),
  );

  final Uint8List _bytes;
  final Uint8List _salt;
  final BloomHashFunction _hashFn;

  /// Number of hash probe functions `k` (`1..16`).
  final int hashCount;

  /// Returns a defensive copy of the underlying bitset bytes.
  Uint8List get bytes => Uint8List.fromList(_bytes);

  /// Returns a defensive copy of the 16-byte session salt.
  Uint8List get salt => Uint8List.fromList(_salt);

  /// Total number of bits `m` in the filter (`bytes.length * 8`).
  int get bitLength => _bytes.length * 8;

  /// Total number of bytes in the filter.
  int get byteLength => _bytes.length;

  /// Counts the number of bits currently set to `1`.
  int get setBitCount {
    var count = 0;
    for (final byte in _bytes) {
      var b = byte;
      while (b != 0) {
        b &= b - 1;
        count++;
      }
    }
    return count;
  }

  /// Inserts [item] into the Bloom filter.
  void add(Uint8List item) {
    final digest = _digestFor(item);
    final view = ByteData.sublistView(digest);
    final h1 = view.getUint32(0);
    final h2 = view.getUint32(4);
    final m = bitLength;

    for (var i = 0; i < hashCount; i++) {
      final bitIndex = _probeIndex(h1, h2, i, m);
      _bytes[bitIndex >> 3] |= 1 << (bitIndex & 7);
    }
  }

  /// Returns `true` if [item] may be present in the filter, or `false` if it
  /// is definitely absent (0% false negatives).
  bool mightContain(Uint8List item) {
    final digest = _digestFor(item);
    final view = ByteData.sublistView(digest);
    final h1 = view.getUint32(0);
    final h2 = view.getUint32(4);
    final m = bitLength;

    for (var i = 0; i < hashCount; i++) {
      final bitIndex = _probeIndex(h1, h2, i, m);
      if ((_bytes[bitIndex >> 3] & (1 << (bitIndex & 7))) == 0) {
        return false;
      }
    }
    return true;
  }

  Uint8List _digestFor(Uint8List item) {
    final input =
        Uint8List(_domainSeparator.length + _salt.length + item.length)
          ..setRange(0, _domainSeparator.length, _domainSeparator)
          ..setRange(
            _domainSeparator.length,
            _domainSeparator.length + _salt.length,
            _salt,
          )
          ..setRange(
            _domainSeparator.length + _salt.length,
            _domainSeparator.length + _salt.length + item.length,
            item,
          );

    final digest = _hashFn(input);
    if (digest.length != expectedHashOutputBytes) {
      throw StateError(
        'Bloom hash function must return exactly $expectedHashOutputBytes '
        'bytes, got ${digest.length}.',
      );
    }
    return digest;
  }

  /// Enhanced double hashing (`h1 + i * h2 + i*(i-1)/2 mod m`) to avoid
  /// degenerate cycles even when `gcd(h2, m) > 1`.
  static int _probeIndex(int h1, int h2, int i, int bitCount) {
    final quadratic = (i * (i - 1)) >> 1;
    return (h1 + i * h2 + quadratic) % bitCount;
  }

  static void _validateSalt(Uint8List salt) {
    if (salt.length != saltBytes) {
      throw ArgumentError.value(
        salt.length,
        'salt.length',
        'Session salt must be exactly $saltBytes bytes.',
      );
    }
  }

  static void _validateMaxBytes(int maxBytes) {
    if (maxBytes < minFilterBytes) {
      throw ArgumentError.value(
        maxBytes,
        'maxBytes',
        'maxBytes must be at least $minFilterBytes.',
      );
    }
  }
}
