// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'मेशटॉक';

  @override
  String get tagline =>
      'ऑफ़लाइन एन्क्रिप्टेड मेश मैसेजिंग — बिना इंटरनेट, बिना सिम, बिना सर्वर';

  @override
  String get galleryTitle => 'डिज़ाइन सिस्टम गैलरी';

  @override
  String get statusQueued => 'कतार में';

  @override
  String get statusRelayed => 'आगे भेजा गया';

  @override
  String get statusDelivered => 'पहुँच गया';

  @override
  String get statusExpired => 'समय समाप्त';

  @override
  String get statusFailed => 'विफल';

  @override
  String peersNearby(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count साथी पास हैं',
      one: '1 साथी पास है',
      zero: 'आस-पास कोई नहीं',
    );
    return '$_temp0';
  }

  @override
  String get safetyNumberTitle => 'सुरक्षा संख्या';

  @override
  String get verifiedBadge => 'सत्यापित';

  @override
  String get unverifiedBadge => 'असत्यापित';
}
