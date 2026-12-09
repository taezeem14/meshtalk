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
}
