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
}
