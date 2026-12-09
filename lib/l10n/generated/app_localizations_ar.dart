// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'ميش توك';

  @override
  String get tagline => 'مراسلة شبكية مشفرة دون إنترنت — بلا شريحة وبلا خوادم';

  @override
  String get galleryTitle => 'معرض نظام التصميم';

  @override
  String get statusQueued => 'في الانتظار';

  @override
  String get statusRelayed => 'تم التمرير';

  @override
  String get statusDelivered => 'تم التسليم';

  @override
  String get statusExpired => 'منتهي الصلاحية';

  @override
  String get statusFailed => 'فشل';

  @override
  String peersNearby(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أقران قريبون',
      one: 'قرين واحد قريب',
      zero: 'لا يوجد أقران قريبون',
    );
    return '$_temp0';
  }

  @override
  String get safetyNumberTitle => 'رقم الأمان';

  @override
  String get verifiedBadge => 'موثّق';

  @override
  String get unverifiedBadge => 'غير موثّق';

  @override
  String get navChats => 'المحادثات';

  @override
  String get navContacts => 'جهات الاتصال';

  @override
  String get navMesh => 'الشبكة';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get onboardingWelcome => 'مرحبًا بك في ميش توك';

  @override
  String get onboardingSubtitle =>
      'راسل العائلة والأصدقاء القريبين دون إنترنت، ودون شريحة، ودون حسابات أو خوادم.';

  @override
  String get onboardingContinue => 'المتابعة إلى الأذونات';

  @override
  String get meshStatusTitle => 'حالة الشبكة';

  @override
  String get meshPowerMode => 'وضع الطاقة';

  @override
  String get powerLow => 'منخفض';

  @override
  String get powerBalanced => 'متوازن';

  @override
  String get powerMax => 'أقصى مدى';

  @override
  String get meshConnectedPeers => 'الأقران المتصلون';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsTheme => 'المظهر';

  @override
  String get settingsSecurityTitle => 'الأمان والمسح الطارئ';

  @override
  String get securityTitle => 'الأمان والخصوصية';

  @override
  String get appLockTitle => 'تطبيق ميش توك مقفل';

  @override
  String get appLockSubtitle =>
      'تحقق باستخدام البصمة أو رمز الجهاز للوصول إلى رسائلك المشفرة.';

  @override
  String get appLockUnlockButton => 'فتح ميش توك';

  @override
  String get appLockFailedToast => 'فشل التحقق. يرجى المحاولة مرة أخرى.';

  @override
  String get backupRestoreTitle => 'استعادة النسخة المشفرة';

  @override
  String get backupRestoreButton => 'استعادة نسخة الهوية';
}
