import 'dart:async';
import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Bulut (Supabase) bağlantı hatalarını kullanıcı dostu Türkçe neden + çözüm adımlarına çevirir.
class CloudConnectionIssue {
  final String title;
  final String reason;
  final List<String> steps;
  final bool canOpenSettings;
  final String? technicalDetail;

  const CloudConnectionIssue({
    required this.title,
    required this.reason,
    required this.steps,
    this.canOpenSettings = false,
    this.technicalDetail,
  });

  /// Tek satır/kutu içi özet mesaj (ör. giriş diyalogu hata kutusu için).
  String toInlineMessage() {
    if (steps.isEmpty) return reason;
    return '$reason\n• ${steps.first}';
  }
}

class CloudConnectionErrorHelper {
  static CloudConnectionIssue noInternet() {
    return CloudConnectionIssue(
      title: 'errors.cloud_no_internet_title'.tr(),
      reason: 'errors.cloud_no_internet_reason'.tr(),
      steps: [
        'errors.cloud_no_internet_step_1'.tr(),
        'errors.cloud_no_internet_step_2'.tr(),
        'errors.cloud_no_internet_step_3'.tr(),
      ],
      canOpenSettings: false,
    );
  }

  static CloudConnectionIssue kvkkRequired() {
    return CloudConnectionIssue(
      title: 'errors.cloud_kvkk_title'.tr(),
      reason: 'errors.cloud_kvkk_reason'.tr(),
      steps: [
        'errors.cloud_kvkk_step_1'.tr(),
        'errors.cloud_kvkk_step_2'.tr(),
      ],
      canOpenSettings: false,
    );
  }

  static CloudConnectionIssue analyze(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    final lower = raw.toLowerCase();

    // 1. KVKK hatası
    if (lower.contains('kvkk') ||
        lower.contains('errors.kvkk_write_blocked'.tr().toLowerCase()) ||
        lower.contains('sync.kvkk_required'.tr().toLowerCase())) {
      return kvkkRequired();
    }

    // 2. İnternet / DNS / Socket erişim hatası
    if (error is SocketException ||
        lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('network is unreachable') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('no address associated') ||
        lower.contains('internet bağlantısı') ||
        lower.contains('errors.no_internet'.tr().toLowerCase())) {
      return CloudConnectionIssue(
        title: 'errors.cloud_server_unreachable_title'.tr(),
        reason: 'errors.cloud_server_unreachable_reason'.tr(),
        steps: [
          'errors.cloud_server_unreachable_step_1'.tr(),
          'errors.cloud_server_unreachable_step_2'.tr(),
          'errors.cloud_server_unreachable_step_3'.tr(),
        ],
        canOpenSettings: true,
        technicalDetail: raw,
      );
    }

    // 3. Zaman aşımı
    if (error is TimeoutException ||
        lower.contains('timeout') ||
        lower.contains('timed out')) {
      return CloudConnectionIssue(
        title: 'errors.cloud_timeout_title'.tr(),
        reason: 'errors.cloud_timeout_reason'.tr(),
        steps: [
          'errors.cloud_timeout_step_1'.tr(),
          'errors.cloud_timeout_step_2'.tr(),
          'errors.cloud_timeout_step_3'.tr(),
        ],
        canOpenSettings: true,
        technicalDetail: raw,
      );
    }

    // 4. SSL / Sertifika hatası
    if (error is HandshakeException || lower.contains('handshake')) {
      return CloudConnectionIssue(
        title: 'errors.cloud_ssl_title'.tr(),
        reason: 'errors.cloud_ssl_reason'.tr(),
        steps: [
          'errors.cloud_ssl_step_1'.tr(),
          'errors.cloud_ssl_step_2'.tr(),
        ],
        canOpenSettings: true,
        technicalDetail: raw,
      );
    }

    // 5. Eksik / hatalı Supabase URL veya API anahtarı
    if (lower.contains('yapılandırılmamış') ||
        lower.contains('errors.supabase_not_configured'.tr().toLowerCase()) ||
        lower.contains('invalid api key') ||
        lower.contains('apikey') ||
        lower.contains('jwt') ||
        lower.contains('401') ||
        lower.contains('403') ||
        lower.contains('unauthorized') ||
        lower.contains('forbidden') ||
        lower.contains('invalid url')) {
      return CloudConnectionIssue(
        title: 'errors.cloud_config_title'.tr(),
        reason: 'errors.cloud_config_reason'.tr(),
        steps: [
          'errors.cloud_config_step_1'.tr(),
          'errors.cloud_config_step_2'.tr(),
          'errors.cloud_config_step_3'.tr(),
        ],
        canOpenSettings: true,
        technicalDetail: raw,
      );
    }

    // 6. Veritabanı tablosu eksik (PostgrestException 42P01 / PGRST205)
    if (error is PostgrestException &&
            (error.code == '42P01' || error.code == 'PGRST205') ||
        lower.contains('42p01') ||
        lower.contains('pgrst205') ||
        lower.contains('tablosu bulunamadı') ||
        lower.contains('errors.devices_table_missing'.tr().toLowerCase())) {
      return CloudConnectionIssue(
        title: 'errors.cloud_tables_missing_title'.tr(),
        reason: 'errors.cloud_tables_missing_reason'.tr(),
        steps: [
          'errors.cloud_tables_missing_step_1'.tr(),
          'errors.cloud_tables_missing_step_2'.tr(),
        ],
        canOpenSettings: true,
        technicalDetail: raw,
      );
    }

    // 7. Sunucu 5xx hatası
    if (lower.contains('500') ||
        lower.contains('502') ||
        lower.contains('503') ||
        lower.contains('504')) {
      return CloudConnectionIssue(
        title: 'errors.cloud_server_5xx_title'.tr(),
        reason: 'errors.cloud_server_5xx_reason'.tr(),
        steps: [
          'errors.cloud_server_5xx_step_1'.tr(),
          'errors.cloud_server_5xx_step_2'.tr(),
        ],
        canOpenSettings: false,
        technicalDetail: raw,
      );
    }

    // 8. Geçersiz kimlik bilgileri (hatalı e-posta/şifre)
    if (lower.contains('invalid_credentials') ||
        lower.contains('invalid login credentials') ||
        lower.contains('invalid email or password') ||
        lower.contains('wrong password') ||
        lower.contains('user not found') ||
        lower.contains('email not confirmed') ||
        lower.contains('geçersiz kimlik') ||
        lower.contains('hatalı parola') ||
        lower.contains('kullanıcı bulunamadı') ||
        lower.contains('e-posta onaylanmamış')) {
      return CloudConnectionIssue(
        title: 'errors.cloud_invalid_credentials_title'.tr(),
        reason: 'errors.cloud_invalid_credentials_reason'.tr(),
        steps: [
          'errors.cloud_invalid_credentials_step_1'.tr(),
          'errors.cloud_invalid_credentials_step_2'.tr(),
          'errors.cloud_invalid_credentials_step_3'.tr(),
        ],
        canOpenSettings: false,
        technicalDetail: raw,
      );
    }

    // 9. Diğer bilinen uygulama hataları
    return CloudConnectionIssue(
      title: 'errors.cloud_generic_title'.tr(),
      reason: raw.isNotEmpty ? raw : 'errors.cloud_generic_reason'.tr(),
      steps: [
        'errors.cloud_generic_step_1'.tr(),
        'errors.cloud_generic_step_2'.tr(),
      ],
      canOpenSettings: true,
      technicalDetail: raw,
    );
  }
}
