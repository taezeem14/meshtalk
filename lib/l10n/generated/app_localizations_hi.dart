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

  @override
  String get navChats => 'चैट्स';

  @override
  String get navContacts => 'संपर्क';

  @override
  String get navMesh => 'मेश';

  @override
  String get navSettings => 'सेटिंग्स';

  @override
  String get onboardingWelcome => 'मेशटॉक में आपका स्वागत है';

  @override
  String get onboardingSubtitle =>
      'बिना इंटरनेट, बिना सिम, बिना अकाउंट और बिना सर्वर के आस-पास के परिवार और दोस्तों को सुरक्षित संदेश भेजें।';

  @override
  String get onboardingContinue => 'अनुमतियों पर जाएं';

  @override
  String get meshStatusTitle => 'मेश स्थिति';

  @override
  String get meshPowerMode => 'पावर मोड';

  @override
  String get powerLow => 'कम';

  @override
  String get powerBalanced => 'संतुलित';

  @override
  String get powerMax => 'अधिकतम';

  @override
  String get meshConnectedPeers => 'जुड़े हुए साथी';

  @override
  String get settingsTitle => 'सेटिंग्स';

  @override
  String get settingsLanguage => 'भाषा';

  @override
  String get settingsTheme => 'थीम';

  @override
  String get settingsSecurityTitle => 'सुरक्षा और पैनिक वाइप';

  @override
  String get securityTitle => 'सुरक्षा और गोपनीयता';

  @override
  String get appLockTitle => 'मेशटॉक लॉक है';

  @override
  String get appLockSubtitle =>
      'अपने एन्क्रिप्टेड संदेश खोलने के लिए बायोमेट्रिक या डिवाइस पिन से अनलॉक करें।';

  @override
  String get appLockUnlockButton => 'मेशटॉक अनलॉक करें';

  @override
  String get appLockFailedToast =>
      'प्रमाणीकरण विफल रहा। कृपया पुनः प्रयास करें।';

  @override
  String get backupRestoreTitle => 'एन्क्रिप्टेड बैकअप पुनर्स्थापित करें';

  @override
  String get backupRestoreButton => 'पहचान बैकअप पुनर्स्थापित करें';
}
