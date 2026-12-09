import 'package:sodium_libs/sodium_libs_sumo.dart';

/// Loads and initializes the native libsodium (Sumo) FFI bindings via
/// `sodium_libs`.
///
/// Kept in `lib/data/security/` so `lib/core/` remains 100% pure Dart with
/// zero Flutter plugin imports.
Future<SodiumSumo> loadNativeSodium() => SodiumSumoInit.init();
