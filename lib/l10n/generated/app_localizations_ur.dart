// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get appTitle => 'میش ٹاک';

  @override
  String get tagline =>
      'آف لائن خفیہ میش پیغام رسانی — بغیر انٹرنیٹ، بغیر سم، بغیر سرور';

  @override
  String get galleryTitle => 'ڈیزائن سسٹم گیلری';

  @override
  String get statusQueued => 'قطار میں';

  @override
  String get statusRelayed => 'آگے بھیجا گیا';

  @override
  String get statusDelivered => 'پہنچ گیا';

  @override
  String get statusExpired => 'میعاد ختم';

  @override
  String get statusFailed => 'ناکام';

  @override
  String peersNearby(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ساتھی قریب ہیں',
      one: '1 ساتھی قریب ہے',
      zero: 'قریب کوئی ساتھی نہیں',
    );
    return '$_temp0';
  }

  @override
  String get safetyNumberTitle => 'حفاظتی نمبر';

  @override
  String get verifiedBadge => 'تصدیق شدہ';

  @override
  String get unverifiedBadge => 'غیر تصدیق شدہ';

  @override
  String get navChats => 'چیٹس';

  @override
  String get navContacts => 'رابطے';

  @override
  String get navMesh => 'میش';

  @override
  String get navSettings => 'ترتیبات';

  @override
  String get onboardingWelcome => 'میش ٹاک میں خوش آمدید';

  @override
  String get onboardingSubtitle =>
      'بغیر انٹرنیٹ، بغیر سم، بغیر اکاؤنٹ اور بغیر سرور کے قریبی خاندان اور دوستوں کو خفیہ پیغامات بھیجیں۔';

  @override
  String get onboardingContinue => 'اجازتوں کی طرف بڑھیں';

  @override
  String get meshStatusTitle => 'میش کی کیفیت';

  @override
  String get meshPowerMode => 'پاور موڈ';

  @override
  String get powerLow => 'کم';

  @override
  String get powerBalanced => 'متوازن';

  @override
  String get powerMax => 'زیادہ سے زیادہ';

  @override
  String get meshConnectedPeers => 'جڑے ہوئے ساتھی';

  @override
  String get settingsTitle => 'ترتیبات';

  @override
  String get settingsLanguage => 'زبان';

  @override
  String get settingsTheme => 'تھیم';

  @override
  String get settingsSecurityTitle => 'سیکیورٹی اور ہنگامی صفایا';

  @override
  String get securityTitle => 'سیکیورٹی اور رازداری';

  @override
  String get appLockTitle => 'میش ٹاک لاک ہے';

  @override
  String get appLockSubtitle =>
      'اپنے خفیہ پیغامات کھولنے کے لیے بایومیٹرک یا ڈیوائس پن استعمال کریں۔';

  @override
  String get appLockUnlockButton => 'میش ٹاک ان لاک کریں';

  @override
  String get appLockFailedToast => 'تصدیق ناکام رہی۔ دوبارہ کوشش کریں۔';

  @override
  String get backupRestoreTitle => 'خفیہ بیک اپ بحال کریں';

  @override
  String get backupRestoreButton => 'شناخت بیک اپ بحال کریں';
}
