# 10 Dilli Lokalizasyon (easy_localization) Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** FunBrush AI uygulamasına 10 dilde (`tr_TR`, `en_US`, `ja_JP`, `de_DE`, `fr_FR`, `es_ES`, `ko_KR`, `zh_CN`, `zh_TW`, `pt_BR`) tam kapsamlı lokalizasyon (arayüz, tarih/saat formatları, TTS, PDF + CJK font desteği, iOS/Android izin metinleri, uygulama içi dil seçici) eklemek.

**Architecture:** `easy_localization` paketi `assets/translations/<lang-REGION>.json` dosyalarıyla kullanılır. `AppLocaleHelper` desteklenen locale listesini, yerel dil adlarını, TTS dil kodlarını ve CJK tespitini tek noktadan yönetir. PDF servisi Latin dillerinde gömülü `Poppins` fontunu, CJK dillerinde `PdfGoogleFonts` önbelleklemesini (Latin fallback ile) kullanır. Çeviri anahtar bütünlüğü otomatik bir `flutter test` ile doğrulanır.

**Tech Stack:** Flutter, `easy_localization`, `intl`, `flutter_tts`, `pdf`, `printing` (`PdfGoogleFonts`), `shared_preferences`.

**Spec:** `docs/superpowers/specs/2026-12-19-multilanguage-l10n-design.md`

## Global Constraints
- Desteklenen 10 locale: `tr_TR`, `en_US`, `ja_JP`, `de_DE`, `fr_FR`, `es_ES`, `ko_KR`, `zh_CN`, `zh_TW`, `pt_BR`.
- Fallback locale: `en_US`.
- Cihaz dili otomatik algılanır; kullanıcı uygulama içinden dili değiştirebilir veya "Sistem Varsayılanı"na dönebilir.
- Mevcut `GoogleFonts.config.allowRuntimeFetching = false` korunur.
- Tüm 10 JSON dosyası aynı anahtar kümesine sahip olmalıdır (`test/core/l10n/translations_consistency_test.dart`).

---

### Task 1: `easy_localization` bağımlılığı ve çekirdek dil altyapısı
- [ ] `pubspec.yaml` içine `easy_localization` ve `assets/translations/` ekle, `flutter pub get` çalıştır.
- [ ] `lib/core/constants/app_locales.dart` oluştur: desteklenen locale listesi, görünen yerel adlar, bayrak/kod, `ttsLanguageFor(Locale)`, `intlLocaleFor(Locale)`, `isCjk(Locale)`.
- [ ] `lib/ui/widgets/language_picker_dialog.dart` oluştur: "Sistem Varsayılanı" + 10 dil seçeneği, `context.setLocale` / `context.resetLocale` + `SharedPreferences` (`use_system_locale`) desteği.
- [ ] `lib/main.dart` dosyasını `EasyLocalization.ensureInitialized()`, tüm 10 dil için `initializeDateFormatting(...)` ve `EasyLocalization` wrapper ile güncelle.

### Task 2: 10 dil JSON çeviri dosyaları ve anahtar tutarlılık testi
- [ ] `assets/translations/` altında 10 JSON dosyasını oluştur (`tr-TR.json`, `en-US.json`, `ja-JP.json`, `de-DE.json`, `fr-FR.json`, `es-ES.json`, `ko-KR.json`, `zh-CN.json`, `zh-TW.json`, `pt-BR.json`).
- [ ] Modül bazlı anahtar yapısı: `common`, `language`, `onboarding`, `drawer`, `home`, `brushing`, `toothbrush`, `appointments`, `settings`, `device`, `cloud`, `account`, `music`, `avatar`, `mascot`, `social`, `pdf`, `kvkk`, `tts`, `roles`, `errors`.
- [ ] `test/core/l10n/translations_consistency_test.dart` oluştur ve `flutter test` ile 10 dosyanın birebir aynı anahtarlara sahip olduğunu doğrula.

### Task 3: Çekirdek UI ve navigasyon çevirisi + Dil seçici entegrasyonu
- [ ] `AppDrawer` (`lib/ui/widgets/app_drawer.dart`) metinlerini `.tr()` yap ve **Dil / Language** satırını ekle.
- [ ] `HomeScreen` (`lib/ui/screens/home_screen.dart`), `CalendarDayTile`, `DayDetailDrawer`, `WeeklyStarsTable`, `ToothbrushLifespanCard`, `UserRoleBadge`, `ParentGateDialog` metinlerini ve `intl` tarih biçimlendirmelerini aktif `locale`'e bağla.
- [ ] `OnboardingScreen` (`lib/ui/screens/onboarding_screen.dart`) metinlerini `.tr()` yap ve üst barda kompakt dil seçici butonu ekle.

### Task 4: Özellik ekranları ve ayarlar çevirisi
- [ ] `SettingsScreen`, `DeviceSettingsScreen`, `AccountDeletionSettingsCard`, `ChildLockSettingsCard`, `BackgroundExecutionSettingsCard`, `CloudAuthDialog`, `CloudConnectionErrorDialog`, `StorageModePickerDialog`, `KvkkConstants`.
- [ ] `BrushingSessionScreen`, `ToothbrushCardScreen`, `DentalAppointmentsScreen`, `DentalAppointmentFormScreen`, `DentalAppointmentDetailScreen`, `MusicEditorScreen`, `SocialAccountabilityScreen`, `FamilyLeaderboardScreen`, `FriendHistoryScreen`, `PdfPreviewScreen`, `MascotWardrobeScreen`, `AvatarEditorScreen`.
- [ ] Tüm `showDatePicker` / `showTimePicker` çağrılarındaki sabit `Locale('tr', 'TR')` değerlerini `context.locale` yap.

### Task 5: TTS ve PDF çok dilli + CJK font entegrasyonu
- [ ] `TtsSaveService`, `AudioMixerService`, `MusicConfigService` ve `ToothbrushCardScreen` TTS dil kodlarını `AppLocales.ttsLanguageFor(...)` kullanacak şekilde güncelle.
- [ ] `BrushingReportPdfService` içinde `Locale` parametresi, yerelleştirilmiş PDF metinleri, aktif `intl` tarih/ay formatı ve CJK dilleri için `PdfGoogleFonts` önbellekleme + Latin fallback ekle.

### Task 6: iOS ve Android platform izin metinleri
- [ ] `ios/Runner/Info.plist` içine 10 `CFBundleLocalizations` değerini ekle.
- [ ] `ios/Runner/<lang>.lproj/InfoPlist.strings` dosyalarını tüm 10 dil için oluştur.
- [ ] `android/app/src/main/res/values*/strings.xml` dosyalarını oluştur (varsayılan + dil klasörleri).

### Task 7: Doğrulama
- [ ] `flutter test` çalıştır (çeviri tutarlılık testi + mevcut testler).
- [ ] `flutter analyze` çalıştır ve yeni hata/uyarı olmadığını doğrula.
