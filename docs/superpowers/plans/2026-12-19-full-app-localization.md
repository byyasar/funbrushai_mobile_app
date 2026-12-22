# Tüm Ekranlarda 10 Dilli Lokalizasyon Tamamlama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** FunBrush AI uygulamasındaki tüm ekranlar, widget'lar, diyaloglar, modeller, PDF raporları, TTS yönlendirmeleri ve kullanıcıya gösterilen servis hata mesajlarının tamamında seçili dilin (10 dil) eksiksiz uygulanmasını sağlamak.

**Architecture:** Mevcut `easy_localization` (`assets/translations/<locale>.json` + `.tr()`) altyapısı üzerine tüm 51 dosyadaki (~820+ Türkçe harfli ve ek kısa Türkçe etiketler dahil ~1.100–1.300) sabit metin modüler JSON anahtarlarına taşınır. `static const` / `initState` içinde tutulan metinler (`mascot_item.dart`, `avatar_local_source.dart`, `dental_appointment.dart`, `kvkk_constants.dart` vb.) runtime `.tr()` getter'larına çevrilir, böylece dil değiştiğinde uygulama yeniden başlatılmadan tüm ekranlar anında güncellenir.

**Tech Stack:** Flutter, `easy_localization` (`3.0.8`), `intl`, `flutter_tts`, `pdf`, `printing` (`PdfGoogleFonts`).

**Spec:** `docs/superpowers/specs/2026-12-19-multilanguage-l10n-design.md`

## Global Constraints
- Desteklenen 10 locale: `tr-TR`, `en-US`, `ja-JP`, `de-DE`, `fr-FR`, `es-ES`, `ko-KR`, `zh-CN`, `zh-TW`, `pt-BR`.
- Her görevde eklenen tüm yeni anahtarlar **aynı anda tüm 10 JSON dosyasına** eksiksiz eklenir.
- `const Text('...'.tr())` kullanılmaz; `.tr()` içeren widget'lardan `const` kaldırılır.
- `test/core/l10n/translations_consistency_test.dart` her görev sonunda yeşil (`0 fail`) kalmalıdır.
- Dil değişiminde eski metin kalmaması için `State` alanlarında çevrilmiş metin yerine anahtar veya `build()` içi `.tr()` kullanılır.

## Review Focus
- `initState` veya `static const` listelerde tutulan etiketlerin dil değişiminden sonra eski dilde kalması (hepsi runtime `.tr()` getter'ına çevrilecek).
- Uzun Almanca/Fransızca/İspanyolca/Portekizce metinlerin dar buton ve kartlarda `RenderFlex overflow` oluşturması (`Flexible`, `Expanded`, `maxLines`, `TextOverflow.ellipsis` kontrolü).
- `{}` yer tutuculu metinlerde (`args: [...]`) 10 dilde birebir aynı yer tutucu sayısı ve sırası (`translations_consistency_test.dart` ile garanti altına alınır).
- PDF servisinde (`brushing_report_pdf_service.dart`) tüm tablo/başlık metinlerinin aktif dilde üretilmesi ve CJK font fallback'inin çökmemesi.
- `BuildContext` olmayan servislerde (`SupabaseService`, `SyncService`, `AudioMixerService`, `DeviceCalendarService`) `easy_localization`'ın üst düzey `'key'.tr()` çağrısının aktif dili kullanması.

---

### Task 1: Ana Akış ve Karşılama Ekranları (Onboarding + Home + Temel Diyaloglar)

**Files:**
- Modify: `assets/translations/*.json` (10 dosya — `onboarding.*`, `home.*`, `storage.*`, `day_detail.*`, `common.*` ek anahtarları)
- Modify: `lib/ui/screens/onboarding_screen.dart` (~34 metin)
- Modify: `lib/ui/screens/home_screen.dart` (kalan ~14 metin: internet uyarı diyaloğu, bulut bağlanma/hata mesajları)
- Modify: `lib/ui/widgets/storage_mode_picker_dialog.dart` (~7 metin)
- Modify: `lib/ui/widgets/day_detail_drawer.dart` (~4 metin)
- Modify: `lib/ui/widgets/app_state_view.dart` (~2 metin)
- Modify: `lib/ui/widgets/app_banner.dart` (~1 metin)

**Steps:**
- [ ] İlgili dosyaları oku ve tüm sabit Türkçe metinleri envanterle.
- [ ] Yeni anahtarları 10 JSON dosyasına ekle.
- [ ] Tüm sabit metinleri `.tr()` çağrılarına dönüştür (`const` temizliği dahil).
- [ ] `flutter test` ve `flutter analyze` ile bu 6 dosyayı doğrula.

---

### Task 2: Fırçalama Seansı, Diş Fırçaları ve Geçmiş/Sosyal Ekranlar

**Files:**
- Modify: `assets/translations/*.json` (10 dosya — `brushing.*`, `toothbrush.*`, `history.*`, `social.*`, `leaderboard.*` ek anahtarları)
- Modify: `lib/ui/screens/brushing_session_screen.dart` (~45 metin)
- Modify: `lib/ui/widgets/dental_quadrant_view.dart` (~4 metin)
- Modify: `lib/ui/screens/toothbrush_card_screen.dart` (~36 metin)
- Modify: `lib/ui/screens/friend_history_screen.dart` (~13 metin)
- Modify: `lib/ui/screens/family_leaderboard_screen.dart` (kalan ~7 metin)
- Modify: `lib/ui/screens/social_accountability_screen.dart` (kalan ~4 metin)

**Steps:**
- [ ] Ekranlardaki tüm kalan sabit Türkçe metinleri çıkar.
- [ ] 10 JSON dosyasına çevirileri ekle.
- [ ] Tüm metinleri `.tr()` ile bağla; çeyrek/bölge etiketlerinin ve tarihlerin aktif locale ile güncellendiğini doğrula.
- [ ] `flutter test` ve `flutter analyze` çalıştır.

---

### Task 3: Diş Randevuları Modülü ve Takvim Servisi

**Files:**
- Modify: `assets/translations/*.json` (10 dosya — `appointments.*`, `calendar.*` ek anahtarları)
- Modify: `lib/ui/screens/dental_appointments_screen.dart` (kalan ~7 metin)
- Modify: `lib/ui/screens/dental_appointment_form_screen.dart` (~23 metin)
- Modify: `lib/ui/screens/dental_appointment_detail_screen.dart` (~28 metin)
- Modify: `lib/data/models/dental_appointment.dart` (~15 metin: `countdownLabel` ve durum etiketleri)
- Modify: `lib/core/services/device_calendar_service.dart` (~8 metin)

**Steps:**
- [ ] Randevu ekranları, model getter'ları ve takvim servisindeki tüm Türkçe metinleri çıkar.
- [ ] 10 JSON dosyasına çevirileri ekle.
- [ ] `countdownLabel` gibi model getter'larını `.tr()` kullanan dinamik getter'lara çevir.
- [ ] `flutter test` ve `flutter analyze` çalıştır.

---

### Task 4: Ayarlar, Cihaz Ayarları, Bulut Giriş, Çocuk Kilidi ve Gizlilik (KVKK)

**Files:**
- Modify: `assets/translations/*.json` (10 dosya — `device.*`, `settings.*`, `cloud.*`, `account.*`, `parent_gate.*`, `kvkk.*` ek anahtarları)
- Modify: `lib/ui/screens/device_settings_screen.dart` (~71 metin)
- Modify: `lib/ui/screens/settings_screen.dart` (~43 metin)
- Modify: `lib/ui/widgets/cloud_auth_dialog.dart` (kalan ~23 metin)
- Modify: `lib/ui/widgets/cloud_connection_error_dialog.dart` (~3 metin)
- Modify: `lib/ui/widgets/account_deletion_settings_card.dart` (kalan ~8 metin)
- Modify: `lib/ui/widgets/child_lock_settings_card.dart` (~9 metin)
- Modify: `lib/ui/widgets/background_execution_settings_card.dart` (~5 metin)
- Modify: `lib/ui/widgets/parent_gate_dialog.dart` (kalan ~15 metin)
- Modify: `lib/core/constants/kvkk_constants.dart` (static getter'lara çevrilerek `.tr()` bağlantısı)

**Steps:**
- [ ] Tüm ayarlar, diyaloglar ve KVKK sabitlerindeki Türkçe metinleri çıkar.
- [ ] 10 JSON dosyasına çevirileri ekle (`kvkk.full_text` dahil).
- [ ] `KvkkConstants` alanlarını `static String get ... => '...'.tr();` yapısına geçir.
- [ ] Tüm dosyaları `.tr()` ile güncelle, `flutter test` ve `flutter analyze` çalıştır.

---

### Task 5: Müzik Düzenleyici ve Ses / TTS Servisleri

**Files:**
- Modify: `assets/translations/*.json` (10 dosya — `music.*`, `tts.*` ek anahtarları)
- Modify: `lib/ui/screens/music_editor_screen.dart` (~55 metin)
- Modify: `lib/core/services/audio_mixer_service.dart` (~13 metin)
- Modify: `lib/core/services/music_config_service.dart` (~7 metin)

**Steps:**
- [ ] Müzik düzenleyici ve ses servislerindeki tüm Türkçe metinleri çıkar.
- [ ] 10 JSON dosyasına çevirileri ekle.
- [ ] Varsayılan 30 sn TTS komutlarını `tts.*` anahtarlarından oku ve `AppLocales.activeTtsCode` ile sentezle.
- [ ] `flutter test` ve `flutter analyze` çalıştır.

---

### Task 6: Maskot Gardırobu ve Avatar Oluşturucu

**Files:**
- Modify: `assets/translations/*.json` (10 dosya — `mascot.*`, `avatar.*` ek anahtarları)
- Modify: `lib/ui/screens/mascot_wardrobe_screen.dart` (~12 metin)
- Modify: `lib/ui/widgets/mascot/mascot_home_card.dart` (~7 metin)
- Modify: `lib/data/models/mascot_item.dart` (~17 metin)
- Modify: `lib/data/models/mascot_model.dart` (~6 metin)
- Modify: `lib/core/providers/mascot_provider.dart` (~1 metin)
- Modify: `lib/features/avatar_editor/data/datasources/avatar_local_source.dart` (~92 parça adı)
- Modify: `lib/features/avatar_editor/domain/entities/avatar_category.dart` (~5 kategori adı)
- Modify: `lib/core/constants/avatar_palettes.dart` (~4 palet adı)
- Modify: `lib/features/avatar_editor/presentation/screens/avatar_editor_screen.dart` (~3 metin)
- Modify: `lib/features/avatar_editor/presentation/widgets/editor_top_bar.dart` (~2 metin)
- Modify: `lib/features/avatar_editor/presentation/widgets/jersey_color_bar.dart` (~1 metin)
- Modify: `lib/features/avatar_editor/presentation/state/avatar_editor_notifier.dart` (~1 metin)
- Modify: `lib/features/avatar_editor/domain/usecases/export_avatar_image_usecase.dart` (~2 metin)
- Modify: `lib/ui/widgets/preset_avatar_picker.dart` (~8 metin)

**Steps:**
- [ ] Maskot ve avatar modellerindeki `const` ad alanlarını çeviri anahtarı + runtime `.tr()` getter'ına çevir.
- [ ] 10 JSON dosyasına tüm maskot ve avatar parça/kategori çevirilerini ekle.
- [ ] İlgili ekran ve widget'ları `.tr()` ile güncelle.
- [ ] `flutter test` ve `flutter analyze` çalıştır.

---

### Task 7: PDF Rapor Servisi, PDF Önizleme ve Bulut/Senkronizasyon Hata Mesajları

**Files:**
- Modify: `assets/translations/*.json` (10 dosya — `pdf.*`, `errors.*`, `sync.*` ek anahtarları)
- Modify: `lib/core/services/brushing_report_pdf_service.dart` (~43 metin: tüm PDF tablo başlıkları, özetler, etiketler)
- Modify: `lib/ui/screens/pdf_preview_screen.dart` (~9 metin)
- Modify: `lib/core/utils/cloud_connection_error_helper.dart` (~51 metin)
- Modify: `lib/data/services/supabase_service.dart` (~36 kullanıcıya yansıyan hata mesajı)
- Modify: `lib/core/services/sync_service.dart` (~6 metin)

**Steps:**
- [ ] PDF raporları ve bulut hata yardımcısındaki tüm kullanıcıya görünen metinleri çıkar.
- [ ] 10 JSON dosyasına çevirileri ekle.
- [ ] `BrushingReportPdfService` içindeki tüm metinleri `.tr()` ile güncelle; CJK font + Latin fallback davranışını koru.
- [ ] `flutter test` ve `flutter analyze` çalıştır.

---

### Task 8: Kapsamlı Doğrulama ve Kalan Türkçe Taraması

**Files:**
- Test: `test/core/l10n/translations_consistency_test.dart`
- Verify: Tüm `lib/ui/` ve `lib/features/` dosyaları

**Steps:**
- [ ] `lib/ui/` ve `lib/features/` altında unutulmuş sabit Türkçe metin taraması çalıştır (0 kullanıcıya görünen sabit Türkçe string).
- [ ] `flutter test` çalıştır (tüm testler + 10 dil anahtar/yer tutucu tutarlılık testi geçmeli).
- [ ] `flutter analyze` çalıştır (0 yeni hata veya uyarı).
