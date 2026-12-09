import 'package:flutter/services.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meshtalk/transport/android_nearby_transport.dart';
import 'package:meta/meta.dart';

/// Result of checking Android runtime permissions across API 26–36.
@immutable
final class PermissionStatusSnapshot {
  const PermissionStatusSnapshot({
    required this.granted,
    required this.missingPermissions,
    required this.permanentlyDeniedPermissions,
    required this.sdkInt,
  });

  final bool granted;
  final List<String> missingPermissions;
  final List<String> permanentlyDeniedPermissions;
  final int sdkInt;

  bool get hasPermanentlyDenied => permanentlyDeniedPermissions.isNotEmpty;
}

/// Google Play Services availability status (required for Nearby Connections).
@immutable
final class PlayServicesStatus {
  const PlayServicesStatus({
    required this.available,
    required this.statusCode,
    required this.statusMessage,
  });

  final bool available;
  final int statusCode;
  final String statusMessage;
}

/// Dart bridge for Android runtime permissions, Play Services detection,
/// boot auto-start preference, and OEM battery optimization settings.
final class AndroidPermissionBridge {
  AndroidPermissionBridge({MethodChannel? methodChannel})
    : _channel =
          methodChannel ??
          const MethodChannel(MeshTransportChannels.methodChannelName);

  final MethodChannel _channel;

  Future<Result<PermissionStatusSnapshot, Failure>> checkPermissions() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'checkPermissions',
      );
      if (raw == null) {
        return const Err<PermissionStatusSnapshot, Failure>(
          PermissionFailure(
            message: 'Native permission check returned null.',
          ),
        );
      }
      return Ok<PermissionStatusSnapshot, Failure>(
        PermissionStatusSnapshot(
          granted: raw['granted'] == true,
          missingPermissions: _stringList(raw['missing']),
          permanentlyDeniedPermissions: _stringList(raw['permanentlyDenied']),
          sdkInt: (raw['sdkInt'] as int?) ?? 0,
        ),
      );
    } on PlatformException catch (e) {
      return Err<PermissionStatusSnapshot, Failure>(
        PermissionFailure(
          code: e.code,
          message: e.message ?? 'Failed to check Android permissions.',
        ),
      );
    } on MissingPluginException {
      return const Ok<PermissionStatusSnapshot, Failure>(
        PermissionStatusSnapshot(
          granted: true,
          missingPermissions: <String>[],
          permanentlyDeniedPermissions: <String>[],
          sdkInt: 0,
        ),
      );
    }
  }

  Future<Result<PermissionStatusSnapshot, Failure>> requestPermissions() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'requestPermissions',
      );
      if (raw == null) {
        return const Err<PermissionStatusSnapshot, Failure>(
          PermissionFailure(
            message: 'Native permission request returned null.',
          ),
        );
      }
      return Ok<PermissionStatusSnapshot, Failure>(
        PermissionStatusSnapshot(
          granted: raw['granted'] == true,
          missingPermissions: _stringList(raw['missing']),
          permanentlyDeniedPermissions: _stringList(raw['permanentlyDenied']),
          sdkInt: (raw['sdkInt'] as int?) ?? 0,
        ),
      );
    } on PlatformException catch (e) {
      return Err<PermissionStatusSnapshot, Failure>(
        PermissionFailure(
          code: e.code,
          message: e.message ?? 'Failed to request Android permissions.',
        ),
      );
    } on MissingPluginException {
      return const Ok<PermissionStatusSnapshot, Failure>(
        PermissionStatusSnapshot(
          granted: true,
          missingPermissions: <String>[],
          permanentlyDeniedPermissions: <String>[],
          sdkInt: 0,
        ),
      );
    }
  }

  Future<Result<PlayServicesStatus, Failure>> checkPlayServices() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'checkPlayServices',
      );
      if (raw == null) {
        return const Err<PlayServicesStatus, Failure>(
          TransportFailure(
            code: 'PLAY_SERVICES_CHECK_FAILED',
            message: 'Play Services status check returned null.',
          ),
        );
      }
      return Ok<PlayServicesStatus, Failure>(
        PlayServicesStatus(
          available: raw['available'] == true,
          statusCode: (raw['statusCode'] as int?) ?? -1,
          statusMessage: (raw['statusMessage'] as String?) ?? 'Unknown',
        ),
      );
    } on PlatformException catch (e) {
      return Err<PlayServicesStatus, Failure>(
        TransportFailure(
          code: e.code,
          message: e.message ?? 'Failed to check Google Play Services.',
        ),
      );
    } on MissingPluginException {
      return const Ok<PlayServicesStatus, Failure>(
        PlayServicesStatus(
          available: false,
          statusCode: -1,
          statusMessage: 'Not running on Android.',
        ),
      );
    }
  }

  Future<bool> setAutoStartOnBoot({required bool enabled}) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'setAutoStartOnBoot',
        <String, Object>{'enabled': enabled},
      );
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> openBatteryOptimizationSettings() async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'openBatteryOptimizationSettings',
      );
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> openAppSettings() async {
    try {
      final ok = await _channel.invokeMethod<bool>('openAppSettings');
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static List<String> _stringList(dynamic value) {
    if (value is List) {
      return value.whereType<String>().toList(growable: false);
    }
    return const <String>[];
  }
}
