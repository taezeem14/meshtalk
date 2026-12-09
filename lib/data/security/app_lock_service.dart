import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Platform-agnostic biometric / device-credential App Lock service.
abstract interface class AppLockService {
  /// Returns `true` if the device supports biometric or PIN/pattern lock.
  Future<bool> isDeviceSupported();

  /// Prompts the user to authenticate with biometrics or device credentials.
  Future<bool> authenticate({required String localizedReason});
}

/// Production Android App Lock backed by `local_auth`.
final class LocalAuthAppLockService implements AppLockService {
  LocalAuthAppLockService({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isDeviceSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String localizedReason}) async {
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) {
        return false;
      }
      return await _auth.authenticate(
        localizedReason: localizedReason,
        options: const AuthenticationOptions(stickyAuth: true),
      );
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

/// Deterministic fake [AppLockService] for unit and widget tests.
final class FakeAppLockService implements AppLockService {
  FakeAppLockService({this.supported = true, this.shouldSucceed = true});

  bool supported;
  bool shouldSucceed;
  int attemptCount = 0;

  @override
  Future<bool> isDeviceSupported() async => supported;

  @override
  Future<bool> authenticate({required String localizedReason}) async {
    attemptCount++;
    return supported && shouldSucceed;
  }
}
