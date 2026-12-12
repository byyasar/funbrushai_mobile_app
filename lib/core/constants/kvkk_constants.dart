/// KVKK ve Çocuk Verisi Gizliliği onay metinleri
class KvkkConstants {
  /// Ana onay başlığı
  static const String title = 'KVKK ve Çocuk Verisi Gizliliği Onayı';

  /// Kısa açıklama (dialog başlığında kullanılır)
  static const String shortDescription =
      'Uygulamamız, KVKK ve Çocuk Verisi Gizliliği kapsamında kişisel verilerinizi korur.';

  /// Çevrimiçi Gizlilik Politikası URL'si
  static const String privacyPolicyUrl =
      'https://byyasar.github.io/funbrushai_mobile_app/privacy.html';

  /// Destek e-posta adresi
  static const String supportEmail = 'byyasar80@gmail.com';

  /// Tam onay metni
  static const String fullText = '''
KVKK VE ÇOCUK VERİSİ GİZLİLİĞİ AYDINLATMA VE RIZA METNİ

1. VERİ SORUMLUSU
FunBrush AI Mobil Uygulaması ("Uygulama"), veri sorumlusu olarak kişisel verilerinizi Kanun'un 10. maddesi uyarınca aydınlatmak ve rıza almak amacıyla bu metni hazırlamıştır.

2. İŞLENEN KİŞİSEL VERİLER
Uygulama kapsamında aşağıdaki kişisel verileriniz işlenebilir:
- Kimlik bilgileri (ad, soyad, e-posta)
- İletişim bilgileri
- Çocuğunuzun kimlik ve sağlık verileri (diş sağlığı, fırçalama alışkanlıkları)
- Cihaz bilgileri (IP adresi, cihaz modeli, işletim sistemi)
- Kullanım verileri (uygulama içi aktiviteler, fırçalama kayıtları)

3. VERİ İŞLEME AMAÇLARI
Kişisel verileriniz aşağıdaki amaçlarla işlenir:
- Uygulama hizmetlerinin sunulması ve yönetilmesi
- Çocuğunuzun diş sağlığı takibi ve raporlanması
- Hizmet kalitesinin iyileştirilmesi
- Yasal yükümlülüklerin yerine getirilmesi
- Güvenlik ve dolandırıcılık önleme

4. ÇOCUK VERİSİ GİZLİLİĞİ (KVKK Madde 6/3)
15 yaş altındaki çocukların kişisel verileri, veli rızası olmadan işlenemez. Bu uygulama çocuklarınızın diş sağlığını takip etmek amacıyla kullanıldığı için, veli olarak sizden açık rıza alınmaktadır. Çocuğunuzun verileri sadece diş sağlığı takibi amacıyla, güvenli ortamda işlenir.

5. VERİ PAYLAŞIMI
Kişisel verileriniz; yasal zorunluluklar dışında, açık rızanız olmaksızın üçüncü şahıslarla paylaşılmaz. Hizmet sağlayıcılarımız (Supabase, Firebase vb.) veri işleyici olarak sadece bizim adımıza ve talimatlarımızla verileri işler.

6. VERİ SAKLAMA SÜRESİ
Kişisel verileriniz, işleme amacı ortadan kalkana veya yasal saklama süreleri bitene kadar saklanır. Hesap silinme talebinizde verileriniz yasal süreler dışında silinir.

7. HAKLARINIZ (KVKK Madde 11)
Kişisel verilerinizin işlenip işlenmediğini öğrenme, işlenmişse buna erişme, eksik/yatalı ise düzeltme/silme talep etme, işleme itiraz etme, verilerinizin taşınabilirliğini talep etme haklarınız vardır.

8. BAŞVURU YÖNTEMİ VE GİZLİLİK POLİTİKASI
Haklarınızı kullanmak için: byyasar80@gmail.com adresine başvurabilirsiniz.
Güncel Gizlilik Politikası: https://byyasar.github.io/funbrushai_mobile_app/privacy.html

---
"Kabul Ediyorum" butonuna basarak; yukarıdaki aydınlatma metnini okuduğumu, anladığımı ve 15 yaş altı çocuklarımın kişisel verilerinin işlenmesine veli olarak açık rıza verdiğimi, KVKK kapsamında haklarımın bildirildiğini onaylıyorum.
''';

  /// Onay butonu metni
  static const String acceptButtonText = 'Kabul Ediyorum';

  /// Reddet butonu metni
  static const String declineButtonText = 'Reddediyorum';

  /// Onay verildiğinde gösterilecek mesaj
  static const String consentGivenMessage = 'KVKK onayı alındı. Teşekkür ederiz.';

  /// Onay verilmediğinde gösterilecek uyarı
  static const String consentRequiredMessage =
      'KVKK onayı verilmediği için veri kaydetme işlemleri engellenmiştir. Ayarlar menüsünden onay verebilirsiniz.';
}