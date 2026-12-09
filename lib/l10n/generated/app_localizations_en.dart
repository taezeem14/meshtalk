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
}
