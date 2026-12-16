# ESP32 → Supabase Güvenli Veri Kayıt Rehberi

Bu rehber, ESP32 cihazlarının mobil uygulamanın `auth.uid()` tabanlı RLS güvenliğini bozmadan `public.fircalama_kayitlari` tablosuna nasıl veri kaydedeceğini açıklar.

## 1. Mimari Özet

- **Endpoint:** `POST https://jkxhqticpqrlzkfrppht.supabase.co/functions/v1/esp32-ingest`
- **Kimlik Doğrulama:** Cihaz başına üretilen rastgele bir token (`x-device-token` header). Veritabanında (`public.cihazlar.device_token_hash`) yalnızca bu token'ın **SHA-256 hex özeti** saklanır.
- **Otomatik Kullanıcı Eşleşmesi:** Edge Function, gelen `cihaz_id` üzerinden `public.cihazlar.user_id` değerini bulur ve `fircalama_kayitlari` satırını `user_id` dolu olarak kaydeder. Böylece mobil uygulama ESP32 kayıtlarını anında görür.
- **Güvenlik:** ESP32'ye `service_role` key gömülmez ve `fircalama_kayitlari` tablosuna `anon` INSERT izni açılmaz.

---

## 2. Bir Cihaz İçin Token Oluşturma ve Tanımlama

### A) Rastgele 32 byte (64 hex karakter) token üretin
Terminalde çalıştırın (her ESP32 cihazı için ayrı üretin):

```bash
openssl rand -hex 32
```

Çıkan değeri (ör. `a1b2c3...`) **yalnızca ESP32 firmware/NVS ayarına** yazın.

### B) Token'ın SHA-256 özetini Supabase'e kaydedin
Supabase Dashboard → **SQL Editor**'de aşağıdaki sorguyu ilgili `cihaz_id` ve ürettiğiniz token ile çalıştırın:

```sql
update public.cihazlar
set
  device_token_hash = encode(digest('BURAYA_URETILEN_TOKEN', 'sha256'), 'hex'),
  device_token_rotated_at = now()
where cihaz_id = 'Cihaz1';
```

> **Not:** `pgcrypto` eklentisi veritabanında zaten etkindir. Token'ı yenilemek (rotate) istediğinizde aynı sorguyu yeni token ile çalıştırmanız yeterlidir; eski token anında geçersiz olur.

---

## 3. HTTP İstek / Yanıt Formatı

### İstek
```http
POST https://jkxhqticpqrlzkfrppht.supabase.co/functions/v1/esp32-ingest
Content-Type: application/json
x-device-token: <CIHAZA_OZEL_TOKEN>
```

```json
{
  "cihaz_id": "Cihaz1",
  "firca_id": "Firca1",
  "sure": 120,
  "tarih": "16.12.2026",
  "saat": "19:30:00"
}
```

- `cihaz_id` *(zorunlu)*: `public.cihazlar` tablosundaki cihaz kimliği.
- `firca_id` *(zorunlu)*: Fırça kimliği (ör. `Firca1` .. `Firca5`).
- `sure` *(zorunlu)*: Fırçalama süresi (saniye, `1` ile `1800` arası tam sayı).
- `tarih`, `saat`, `created_at` *(opsiyonel)*: ESP32'de NTP/RTC yoksa göndermeyebilirsiniz; sunucu zamanı (`now()`) kullanılır.

### Yanıt Kodları
- `201 Created`: Kayıt başarıyla eklendi.
- `400 Bad Request`: Eksik veya geçersiz alan (`sure` aralığı vb.).
- `401 Unauthorized`: Geçersiz `cihaz_id` veya `x-device-token`.
- `429 Too Many Requests`: Son 15 dakikada 10+ hatalı token denemesi.
- `500 Internal Server Error`: Sunucu/veritabanı hatası.

---

## 4. ESP32 (Arduino Framework) Örnek Kodu

```cpp
#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>

const char* WIFI_SSID     = "WIFI_ADINIZ";
const char* WIFI_PASSWORD = "WIFI_SIFRENIZ";

const char* INGEST_URL    = "https://jkxhqticpqrlzkfrppht.supabase.co/functions/v1/esp32-ingest";
const char* DEVICE_ID     = "Cihaz1";
const char* DEVICE_TOKEN  = "BURAYA_URETILEN_64_KARAKTER_TOKEN";

bool sendBrushingRecord(const char* fircaId, int sureSeconds) {
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("[ESP32] Wi-Fi bağlı değil.");
    return false;
  }

  WiFiClientSecure client;
  // Üretimde Supabase root CA sertifikasını client.setCACert(ROOT_CA) ile tanımlamanız önerilir.
  client.setInsecure();

  HTTPClient http;
  if (!http.begin(client, INGEST_URL)) {
    Serial.println("[ESP32] HTTPClient başlatılamadı.");
    return false;
  }

  http.setTimeout(10000);
  http.addHeader("Content-Type", "application/json");
  http.addHeader("x-device-token", DEVICE_TOKEN);

  String payload = "{";
  payload += "\"cihaz_id\":\"" + String(DEVICE_ID) + "\",";
  payload += "\"firca_id\":\"" + String(fircaId) + "\",";
  payload += "\"sure\":" + String(sureSeconds);
  payload += "}";

  int httpCode = http.POST(payload);
  String response = http.getString();
  http.end();

  Serial.printf("[ESP32] HTTP %d -> %s\n", httpCode, response.c_str());
  return (httpCode == 201);
}

bool sendWithRetry(const char* fircaId, int sureSeconds, int maxRetries = 3) {
  for (int attempt = 1; attempt <= maxRetries; attempt++) {
    if (sendBrushingRecord(fircaId, sureSeconds)) {
      return true;
    }
    Serial.printf("[ESP32] Deneme %d başarısız, tekrar deneniyor...\n", attempt);
    delay(2000 * attempt);
  }
  return false;
}
```

---

## 5. Edge Function Deploy & Test Komutları

### Deploy
```bash
npx supabase functions deploy esp32-ingest --project-ref jkxhqticpqrlzkfrppht --no-verify-jwt
```

### cURL Testleri
```bash
# 1. Hatalı token testi (401 dönmeli)
curl -i -X POST "https://jkxhqticpqrlzkfrppht.supabase.co/functions/v1/esp32-ingest" \
  -H "Content-Type: application/json" \
  -H "x-device-token: yanlis-token" \
  -d '{"cihaz_id":"Cihaz1","firca_id":"Firca1","sure":120}'

# 2. Geçerli token testi (201 dönmeli)
curl -i -X POST "https://jkxhqticpqrlzkfrppht.supabase.co/functions/v1/esp32-ingest" \
  -H "Content-Type: application/json" \
  -H "x-device-token: BURAYA_URETILEN_TOKEN" \
  -d '{"cihaz_id":"Cihaz1","firca_id":"Firca1","sure":120}'
```
