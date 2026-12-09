// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'MeshTalk';

  @override
  String get tagline =>
      'Offline E2EE mesh messaging — no internet, no SIM, no servers';

  @override
  String get galleryTitle => 'Design System Gallery';

  @override
  String get statusQueued => 'Queued';

  @override
  String get statusRelayed => 'Relayed';

  @override
  String get statusDelivered => 'Delivered';

  @override
  String get statusExpired => 'Expired';

  @override
  String get statusFailed => 'Failed';

  @override
  String peersNearby(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count peers nearby',
      one: '1 peer nearby',
      zero: 'No peers nearby',
    );
    return '$_temp0';
  }

  @override
  String get safetyNumberTitle => 'Safety Number';

  @override
  String get verifiedBadge => 'Verified';

  @override
  String get unverifiedBadge => 'Unverified';

  @override
  String get navChats => 'Chats';

  @override
  String get navContacts => 'Contacts';

  @override
  String get navMesh => 'Mesh';

  @override
  String get navSettings => 'Settings';

  @override
  String get onboardingWelcome => 'Welcome to MeshTalk';

  @override
  String get onboardingSubtitle =>
      'Message nearby family and friends with zero internet, zero SIM, zero accounts, and zero servers.';

  @override
  String get onboardingContinue => 'Continue to Permissions';

  @override
  String get meshStatusTitle => 'Mesh Status';

  @override
  String get meshPowerMode => 'Power Mode';

  @override
  String get powerLow => 'Low';

  @override
  String get powerBalanced => 'Balanced';

  @override
  String get powerMax => 'Max';

  @override
  String get meshConnectedPeers => 'Connected Peers';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsSecurityTitle => 'Security & Panic Wipe';

  @override
  String get securityTitle => 'Security & Privacy';

  @override
  String get appLockTitle => 'MeshTalk is Locked';

  @override
  String get appLockSubtitle =>
      'Authenticate with biometrics or your device PIN to access your encrypted messages.';

  @override
  String get appLockUnlockButton => 'Unlock MeshTalk';

  @override
  String get appLockFailedToast => 'Authentication failed. Please try again.';

  @override
  String get backupRestoreTitle => 'Restore Encrypted Backup';

  @override
  String get backupRestoreButton => 'Restore Identity Backup';
}
