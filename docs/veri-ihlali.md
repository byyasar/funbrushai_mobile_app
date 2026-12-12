# Veri İhlali Müdahale Planı (72 Saat Akışı)

Son güncelleme: 12 Aralık 2026

## 1. Sorumlular
- **Olay Yöneticisi / Teknik Sorumlu:** Yaşar Baykuş (`byyasar80@gmail.com`)
- **Bildirim Sorumlusu:** Yaşar Baykuş (`byyasar80@gmail.com`)

## 2. Tespit ve İlk Müdahale (0–4 Saat)
1. İhlalin kaynağını ve etkilenen bileşenleri belirle:
   - Supabase veritabanı (`cihazlar`, `dis_fircalari`, `fircalama_kayitlari`, `dis_randevulari`)
   - Supabase Storage (`brush_avatars`)
   - Supabase Edge Functions (`send-device-password`)
   - E-posta servisi (Resend) veya mobil istemci
2. Sızan veya şüpheli anahtarları/kimlik bilgilerini derhal iptal et ve yenile (`SUPABASE_SERVICE_ROLE_KEY`, `RESEND_API_KEY`, veritabanı erişim anahtarları).
3. Supabase erişim/hata logları ile `public.security_audit_logs` kayıtlarının salt okunur yedeğini al.

## 3. Etki Analizi ve Kök Neden Giderme (4–24 Saat)
1. Etkilenen tablo/kayıt sayısını ve veri kategorilerini (e-posta, fırçalama kaydı, profil/avatar, randevu) çıkar.
2. Kök nedeni gider (RLS politikası sıkılaştırma, parola sıfırlama/hash, endpoint kısıtlama).
3. Düzeltmenin üretim ortamında doğrulandığını kaydet.

## 4. Bildirim (En Geç 72 Saat)
1. **Kurum Bildirimi:** Olayın tespitinden itibaren en geç 72 saat içinde teknik bulgular, etkilenen kayıt sayısı ve alınan önlemlerle birlikte ilgili kurum bildirim formunu ilet.
2. **İlgili Kişi Bildirimi:** Etkilenen e-posta adreslerine olay özeti, etkilenen veri türleri, alınan önlemler ve kullanıcının yapması gerekenler (örn. parola değişikliği) hakkında açık bilgilendirme gönder.

## 5. Kapanış ve Kayıt
- Olay zaman çizelgesini, teknik kanıtları, bildirim tarihlerini ve tekrarını önleyecek kalıcı iyileştirmeleri kayıt altına al ve arşivle.
