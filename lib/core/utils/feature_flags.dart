import 'package:meta/meta.dart';

/// Immutable compile-time and local runtime feature flag configuration.
///
/// All advanced routing and stretch features default to `false` in Phase 0/1
/// and are enabled incrementally in later phases or via local configuration.
@immutable
final class FeatureFlags {
  const FeatureFlags({
    this.enableSprayAndWait = false,
    this.enableContactHistoryRouting = false,
    this.enableEmergencyBroadcast = false,
    this.enableMediaChunking = false,
    this.enableAlternativeTransports = false,
    this.enableGroupChannels = false,
  });

  factory FeatureFlags.fromMap(Map<String, Object?> map) {
    bool readBool(String key, {bool fallback = false}) {
      final value = map[key];
      return value is bool ? value : fallback;
    }

    return FeatureFlags(
      enableSprayAndWait: readBool('enableSprayAndWait'),
      enableContactHistoryRouting: readBool('enableContactHistoryRouting'),
      enableEmergencyBroadcast: readBool('enableEmergencyBroadcast'),
      enableMediaChunking: readBool('enableMediaChunking'),
      enableAlternativeTransports: readBool('enableAlternativeTransports'),
      enableGroupChannels: readBool('enableGroupChannels'),
    );
  }

  static const FeatureFlags defaults = FeatureFlags();

  /// Enables Spray-and-Wait multi-hop routing (turned on in Phase 5).
  final bool enableSprayAndWait;

  /// Enables contact-history routing heuristics (Phase 5+).
  final bool enableContactHistoryRouting;

  /// Enables signed, unencrypted public emergency broadcast channel (stretch).
  final bool enableEmergencyBroadcast;

  /// Enables image/file chunked transfers (stretch).
  final bool enableMediaChunking;

  /// Enables scaffolded non-Nearby transports such as raw BLE / Wi-Fi Aware (stretch).
  final bool enableAlternativeTransports;

  /// Enables group messaging channels (stretch).
  final bool enableGroupChannels;

  FeatureFlags copyWith({
    bool? enableSprayAndWait,
    bool? enableContactHistoryRouting,
    bool? enableEmergencyBroadcast,
    bool? enableMediaChunking,
    bool? enableAlternativeTransports,
    bool? enableGroupChannels,
  }) {
    return FeatureFlags(
      enableSprayAndWait: enableSprayAndWait ?? this.enableSprayAndWait,
      enableContactHistoryRouting:
          enableContactHistoryRouting ?? this.enableContactHistoryRouting,
      enableEmergencyBroadcast:
          enableEmergencyBroadcast ?? this.enableEmergencyBroadcast,
      enableMediaChunking: enableMediaChunking ?? this.enableMediaChunking,
      enableAlternativeTransports:
          enableAlternativeTransports ?? this.enableAlternativeTransports,
      enableGroupChannels: enableGroupChannels ?? this.enableGroupChannels,
    );
  }

  Map<String, bool> toMap() => <String, bool>{
    'enableSprayAndWait': enableSprayAndWait,
    'enableContactHistoryRouting': enableContactHistoryRouting,
    'enableEmergencyBroadcast': enableEmergencyBroadcast,
    'enableMediaChunking': enableMediaChunking,
    'enableAlternativeTransports': enableAlternativeTransports,
    'enableGroupChannels': enableGroupChannels,
  };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is FeatureFlags &&
        other.enableSprayAndWait == enableSprayAndWait &&
        other.enableContactHistoryRouting == enableContactHistoryRouting &&
        other.enableEmergencyBroadcast == enableEmergencyBroadcast &&
        other.enableMediaChunking == enableMediaChunking &&
        other.enableAlternativeTransports == enableAlternativeTransports &&
        other.enableGroupChannels == enableGroupChannels;
  }

  @override
  int get hashCode => Object.hash(
    enableSprayAndWait,
    enableContactHistoryRouting,
    enableEmergencyBroadcast,
    enableMediaChunking,
    enableAlternativeTransports,
    enableGroupChannels,
  );

  @override
  String toString() =>
      'FeatureFlags('
      'enableSprayAndWait: $enableSprayAndWait, '
      'enableContactHistoryRouting: $enableContactHistoryRouting, '
      'enableEmergencyBroadcast: $enableEmergencyBroadcast, '
      'enableMediaChunking: $enableMediaChunking, '
      'enableAlternativeTransports: $enableAlternativeTransports, '
      'enableGroupChannels: $enableGroupChannels)';
}
