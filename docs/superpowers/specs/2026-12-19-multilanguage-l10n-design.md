# Çok Dilli Destek (10 Dil) Tasarım Dokümanı

**Tarih:** 2026-12-19
**Proje:** FunBrush AI (`fun_brush_ai_mobile_app`)
**Durum:** Taslak — Onay Bekliyor

## 1. Amaç ve Gerekçe
FunBrush AI uygulamasının uluslararası pazara açılabilmesi ve App Store'da farklı ülkelerdeki aileler tarafından eksiksiz kullanılabilmesi için **tam kapsamlı 10 dilli lokalizasyon** eklenecektir.

## 2. Desteklenen Diller (10 Locale)
| # | Dil | Locale Kodu | JSON Dosyası | TTS Kodu |
|---|---|---|---|---|
| 1 | Türkçe | `tr_TR` | `tr-TR.json` | `tr-TR` |
| 2 | İngilizce (fallback) | `en_US` | `en-US.json` | `en-US` |
| 3 | Japonca | `ja_JP` | `ja-JP.json` | `ja-JP` |
| 4 | Almanca | `de_DE` | `de-DE.json` | `de-DE` |
| 5 | Fransızca | `fr_FR` | `fr-FR.json` | `fr-FR` |
| 6 | İspanyolca | `es_ES` | `es-ES.json` | `es-ES` |
| 7 | Korece | `ko_KR` | `ko-KR.json` | `ko-KR` |
| 8 | Basitleştirilmiş Çince | `zh_CN` | `zh-CN.json` | `zh-CN` |
| 9 | Geleneksel Çince | `zh_TW` | `zh-TW.json` | `zh-TW` |
| 10 | Brezilya Portekizcesi | `pt_BR` | `pt-BR.json` | `pt-BR` |

- **Fallback dili:** `en_US` (İngilizce).
- **Varsayılan davranış:** İlk açılışta cihaz dili otomatik algılanır; desteklenen 10 dilden biri değilse `en_US` seçilir.
- **Manuel seçim:** Uygulama içinde (Ayarlar / Drawer + isteğe bağlı Onboarding) dil seçici sunulur; **"Sistem Varsayılanı"** dahil 11 seçenek yer alır. Seçim `SharedPreferences` ile kalıcı olarak saklanır ve uygulama yeniden başlatılmadan anlık değişir.

## 3. Kapsam (Tam Kapsam)
1. **Arayüz metinleri:** Tüm ekranlar (`lib/ui/screens/*`), widget'lar (`lib/ui/widgets/*`), avatar editörü (`lib/features/avatar_editor/*`), onboarding, diyaloglar, hata mesajları ve gizlilik/KVKK metinleri.
2. **Tarih / saat formatları ve seçiciler:** `intl` (`initializeDateFormatting`) ve tüm `showDatePicker` / `showTimePicker` çağrıları aktif `locale` değerini kullanır.
3. **Platform izin metinleri:**
   - **iOS:** `ios/Runner/Info.plist` (`CFBundleLocalizations`) ve her dil için `ios/Runner/<lang>.lproj/InfoPlist.strings`.
   - **Android:** `android/app/src/main/res/values-<qualifier>/strings.xml`.
4. **Sesli yönlendirme (TTS):** `flutter_tts` ve `TtsSaveService` / `AudioMixerService` / `MusicConfigService` içindeki sabit `'tr-TR'` değerleri aktif dilin TTS koduna (`AppLocaleHelper.ttsLanguageFor(locale)`) bağlanır.
5. **PDF raporları:** `BrushingReportPdfService` içindeki başlıklar, tablo etiketleri, gün/ay adları ve dosya adı varsayılanları aktif dile göre üretilir. CJK dilleri (JA/KO/ZH-CN/ZH-TW) için özel font yükleme stratejisi uygulanır.

### Kapsam Dışı (Non-Goals)
- Sağdan-sola (RTL) diller (Arapça, İbranice vb.) — desteklenen 10 dilin tamamı LTR'dir.
- Sunucu tarafı (Supabase DB) verilerinin otomatik çevrilmesi; kullanıcının girdiği özel isimler/notlar olduğu gibi korunur.
- Mevcut iş mantığı, veritabanı şeması veya uygulama içi satın alma/analitik ekleme.

## 4. Değerlendirilen Yaklaşımlar
| Yaklaşım | Avantajlar | Dezavantajlar | Karar |
|---|---|---|---|
| **A. Flutter `gen-l10n` (ARB)** | Sıfır ek paket, derleme zamanı tip güvenliği, eksik anahtar kontrolü | `BuildContext` olmayan yerlerde `lookupAppLocalizations` geçmek gerekir | Önerildi |
| **B. `easy_localization` (JSON + `.tr()`)** | `BuildContext` olmadan da kolay `.tr()`, hızlı kurulum, esnek JSON yapısı | Yeni paket bağımlılığı; string anahtarlarda yazım hatası/eksik anahtar riski | **Kullanıcı Seçimi** |

**Seçilen Yaklaşım:** **B (`easy_localization`)**. Eksik anahtar/yazım hatası riskini azaltmak için uygulama genelinde otomatik bir **çeviri tutarlılık testi** (tüm 10 JSON dosyasının `tr-TR.json` / `en-US.json` ile aynı anahtar kümesine sahip olduğunu doğrulayan `flutter test`) eklenecektir.

## 5. Mimari Kararlar (Benim Önerim — Değiştirilebilir)
- **PDF CJK Font Stratejisi:** Uygulama boyutunu +25–40 MB büyütmemek için **`PdfGoogleFonts` önbellekleme** (`printing` paketi zaten kurulu) + gömülü `Poppins` (Latin/Türkçe/AB dilleri) fallback kullanılır.
  - Latin dilleri (`tr`, `en`, `de`, `fr`, `es`, `pt_BR`): tamamen çevrimdışı gömülü `Poppins` ile üretilir.
  - CJK dilleri (`ja`, `ko`, `zh_CN`, `zh_TW`): `PdfGoogleFonts` üzerinden ilk PDF üretiminde indirilir ve önbelleğe alınır; internet yoksa kullanıcıya açıklayıcı hata/uyarı verilir ve Latin fallback ile çökmeden devam edilir.
  - *(Alternatif: %100 çevrimdışı CJK PDF istenirse NotoSans CJK fontları `assets/fonts/` içine gömülür, IPA/APK boyutu ~25–40 MB artar.)*
- **Anahtar adlandırma:** Modül bazlı noktalı hiyerarşi (`common.*`, `onboarding.*`, `home.*`, `brushing.*`, `toothbrush.*`, `appointments.*`, `settings.*`, `device.*`, `cloud.*`, `account.*`, `music.*`, `avatar.*`, `mascot.*`, `social.*`, `pdf.*`, `kvkk.*`, `tts.*`, `errors.*`).
- **Tek kaynak doğruluk:** Tüm JSON dosyaları `assets/translations/` altında tutulur; `pubspec.yaml` assets listesine eklenir.
- **TTS & Servis Entegrasyonu:** `AppLocaleHelper` yardımcı sınıfı aktif `Locale` değerini `intl` locale string'ine, `flutter_tts` dil koduna ve `pdf` font profiline dönüştürür.
- **Dil Seçici UI:** `AppDrawer` ve `SettingsScreen` içinde sade bir **Dil / Language** kartı/satırı (ve isteğe bağlı `OnboardingScreen` üst köşesinde kompakt dil butonu). Seçim değiştiğinde `context.setLocale(...)` / `context.resetLocale()` çağrılır ve `SharedPreferences`'a kaydedilir.

## 6. Uygulamacıya (Plan Aşamasına) Bırakılan Detaylar
- Ekranlardaki mevcut sabit Türkçe metinlerin anahtar çıkarım sırası ve büyük ekran dosyalarının (`device_settings_screen.dart`, `brushing_session_screen.dart`, `onboarding_screen.dart` vb.) parça parça taşınması.
- Çeviri JSON dosyalarının oluşturulması ve anahtar tutarlılık testinin yazılması.
- iOS Xcode projesine (`project.pbxproj`) yeni `.lproj` varyant gruplarının bağlanması.

## 7. Riskler ve Dikkat Edilecekler
- `easy_localization` + `MaterialApp` entegrasyonunda `saveLocale: true` ayarı `Locale` değişimini otomatik saklar; "Sistem Varsayılanı"na dönüş `context.resetLocale()` ile sağlanır ve ayrıca bir `use_system_locale` tercihi gerekip gerekmediği test edilir.
- Uzun Almanca/Fransızca/İspanyolca metinler ile CJK satır yüksekliklerinde taşma (`RenderFlex overflow`) olmaması için `Flexible` / `Expanded` / `maxLines` / `ellipsis` kontrolleri yapılır.
- `buildSafeFileName` ve `intl` tarih biçimlendirmelerinin tüm 10 dilde çökmeden çalıştığı doğrulanır.
- `GoogleFonts.config.allowRuntimeFetching = false` ayarının `PdfGoogleFonts` üzerinde etkisi olup olmadığı kontrol edilir.
