import 'package:easy_localization/easy_localization.dart';

/// KVKK ve Çocuk Verisi Gizliliği onay metinleri
class KvkkConstants {
  /// Ana onay başlığı
  static String get title => 'kvkk.title'.tr();

  /// Kısa açıklama (dialog başlığında kullanılır)
  static String get shortDescription => 'kvkk.short_description'.tr();

  /// Çevrimiçi Gizlilik Politikası URL'si
  static const String privacyPolicyUrl =
      'https://byyasar.github.io/funbrushai_mobile_app/privacy.html';

  /// Destek e-posta adresi
  static const String supportEmail = 'byyasar80@gmail.com';

  /// Tam onay metni
  static String get fullText => 'kvkk.full_text'.tr();

  /// Onay butonu metni
  static String get acceptButtonText => 'kvkk.accept'.tr();

  /// Reddet butonu metni
  static String get declineButtonText => 'kvkk.decline'.tr();

  /// Onay verildiğinde gösterilecek mesaj
  static String get consentGivenMessage => 'kvkk.consent_given'.tr();

  /// Onay verilmediğinde gösterilecek uyarı
  static String get consentRequiredMessage => 'kvkk.consent_required'.tr();
}