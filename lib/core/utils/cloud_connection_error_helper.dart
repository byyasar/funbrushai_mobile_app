import 'dart:async';
import 'dart:io';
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
    return const CloudConnectionIssue(
      title: 'İnternet Bağlantısı Bulunamadı',
      reason:
          'Çoklu cihaz (Supabase Bulut) moduna bağlanmak için aktif bir internet bağlantısı gerekiyor ancak cihaz şu an ağa erişemiyor.',
      steps: [
        'Wi-Fi veya mobil veri bağlantınızın açık olduğundan emin olun.',
        'Uçak modu veya bağlantıyı engelleyen bir VPN açıksa kapatın.',
        'Bağlantı sağlandıktan sonra "Tekrar Dene" butonuna basın.',
      ],
      canOpenSettings: false,
    );
  }

  static CloudConnectionIssue kvkkRequired() {
    return const CloudConnectionIssue(
      title: 'KVKK Onayı Gerekli',
      reason:
          'Çoklu cihaz (bulut) modunda verileriniz Supabase sunucusuna aktarıldığı için KVKK veri işleme onayı zorunludur.',
      steps: [
        'Bulut modunu kullanmak için "Tekrar Dene" ile KVKK onayını verin.',
        'Verilerin yalnızca bu telefonda kalmasını isterseniz "Çevrimdışı Devam Et" seçeneğini seçin.',
      ],
      canOpenSettings: false,
    );
  }

  static CloudConnectionIssue analyze(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    final lower = raw.toLowerCase();

    // 1. KVKK hatası
    if (lower.contains('kvkk')) {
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
        lower.contains('internet bağlantısı')) {
      return CloudConnectionIssue(
        title: 'Sunucuya Bağlanılamadı',
        reason:
            'İnternet bağlantısı kurulamadı veya Supabase sunucusuna erişilemiyor.',
        steps: const [
          'Wi-Fi veya mobil verinizin aktif olduğundan emin olun.',
          'Varsa VPN, özel DNS veya güvenlik duvarını geçici olarak kapatın.',
          'Özel bir Supabase adresi kullanıyorsanız Bağlantı Ayarları\'ndan URL\'yi kontrol edin.',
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
        title: 'Bağlantı Zaman Aşımına Uğradı',
        reason:
            'Supabase bulut sunucusu beklenen sürede yanıt vermedi.',
        steps: const [
          'İnternet bağlantınızın kararlı olduğunu kontrol edin.',
          'Birkaç saniye bekleyip "Tekrar Dene" butonuna basın.',
          'Sorun sürerse şimdilik "Çevrimdışı Devam Et" ile devam edip daha sonra buluta geçebilirsiniz.',
        ],
        canOpenSettings: true,
        technicalDetail: raw,
      );
    }

    // 4. SSL / Sertifika hatası
    if (error is HandshakeException || lower.contains('handshake')) {
      return CloudConnectionIssue(
        title: 'Güvenli Bağlantı (SSL) Hatası',
        reason:
            'Sunucu ile güvenli bağlantı kurulamadı.',
        steps: const [
          'Cihazınızın tarih ve saat ayarlarının otomatik/doğru olduğunu kontrol edin.',
          'Farklı bir ağ (Wi-Fi / mobil veri) üzerinden tekrar deneyin.',
        ],
        canOpenSettings: true,
        technicalDetail: raw,
      );
    }

    // 5. Eksik / hatalı Supabase URL veya API anahtarı
    if (lower.contains('yapılandırılmamış') ||
        lower.contains('invalid api key') ||
        lower.contains('apikey') ||
        lower.contains('jwt') ||
        lower.contains('401') ||
        lower.contains('403') ||
        lower.contains('unauthorized') ||
        lower.contains('forbidden') ||
        lower.contains('invalid url')) {
      return CloudConnectionIssue(
        title: 'Supabase Yapılandırma / Yetki Hatası',
        reason:
            'Supabase bağlantı adresi (URL) veya API anahtarı eksik ya da geçersiz görünüyor.',
        steps: const [
          '"Bağlantı Ayarları" ekranını açıp Gelişmiş Bağlantı Ayarları bölümüne gidin.',
          'Supabase URL (https://....supabase.co) ve API anahtarını kontrol edin.',
          'Ayarları kaydettikten sonra tekrar deneyin.',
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
        lower.contains('tablosu bulunamadı')) {
      return CloudConnectionIssue(
        title: 'Veritabanı Tabloları Hazır Değil',
        reason:
            'Supabase projenizde gerekli tablolar (cihazlar / dis_fircalari) henüz oluşturulmamış.',
        steps: const [
          'Supabase SQL Editor üzerinde proje içindeki supabase/cihazlar.sql dosyasını çalıştırın.',
          'Tablolar oluşturulduktan sonra "Tekrar Dene" butonuna basın.',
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
        title: 'Bulut Sunucusu Geçici Olarak Erişilemiyor',
        reason:
            'Supabase sunucusu şu an geçici bir sorun yaşıyor.',
        steps: const [
          'Birkaç dakika sonra tekrar deneyin.',
          'Beklemeden kullanmak için "Çevrimdışı Devam Et" seçebilirsiniz; daha sonra verilerinizi buluta aktarabilirsiniz.',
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
        title: 'Giriş Bilgileri Hatalı',
        reason: 'Girdiğiniz e-posta adresi veya şifre yanlış.',
        steps: const [
          'E-posta adresinizi ve şifrenizi tekrar kontrol edin.',
          'Şifrenizi unuttuysanız "Parolamı Unuttum" seçeneğini kullanın.',
          'Hesabınız henüz onaylanmadıysa e-postanızdaki doğrulama bağlantısına tıklayın.',
        ],
        canOpenSettings: false,
        technicalDetail: raw,
      );
    }

    // 9. Diğer bilinen uygulama hataları
    return CloudConnectionIssue(
      title: 'Bulut Bağlantı Sorunu',
      reason: raw.isNotEmpty
          ? raw
          : 'Bulut sunucusuna bağlanırken beklenmeyen bir sorun oluştu.',
      steps: const [
        'İnternet bağlantınızı ve Supabase ayarlarınızı kontrol edin.',
        '"Tekrar Dene" ile yeniden bağlanabilir veya "Çevrimdışı Devam Et" ile yerel modda başlayabilirsiniz.',
      ],
      canOpenSettings: true,
      technicalDetail: raw,
    );
  }
}
