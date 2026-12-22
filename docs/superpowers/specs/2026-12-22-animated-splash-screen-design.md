# FunBrush AI — Hikâyeli Animated Splash Screen Tasarım Dokümanı

**Tarih:** 2026-12-22  
**Durum:** Kullanıcı onayı bekliyor  
**Seçilen Konsept:** Konsept 3 — Hikâyeli Mini Fırçalama Dönüşümü (yüksek detaylı 3B akıllı diş fırçası ile)

---

## 1. Özet ve Amaç

FunBrush AI (`BrushAI`) uygulaması şu anda `main.dart` içinde tüm servis başlatmalarını `runApp` öncesinde bloklayarak yürütüyor; Android ve iOS native açılış ekranları ise düz beyaz olarak kalıyor. Bu durum soğuk açılışta kısa bir beyaz ekran çakmasına ve markasız bekleme hissine yol açıyor.

Bu tasarımın amacı, mevcut `MascotPainter` ("Pırıl Diş") maskotunu merkeze alan, **60 FPS akıcılıkta, ek bağımlılık gerektirmeyen ve hikâyeli** bir açılış ekranı oluşturmaktır: uykulu maskot sahneye gelir, yüksek detaylı bir akıllı diş fırçası kavisle süpürerek onu köpükler eşliğinde pırıl pırıl hale getirir ve marka başlığı açılırken arka plandaki servis başlatmaları paralel olarak tamamlanır.

Uygulama aşamasında animasyon ekranı ve özel çiziciler (`CustomPainter`), özel tanımlanacak `animation-designer` alt ajanı tarafından üretilecektir.

---

## 2. Hedefler, Hedef Dışındakiler ve Anti-Hedefler

### Hedefler
- **Saf Flutter 60 FPS:** `CustomPainter` + `AnimationController` ile ek paket (Lottie/Rive vb.) eklemeden yüksek performanslı animasyon.
- **Kişiselleştirilmiş Maskot:** `MascotProvider` üzerinden kullanıcının aktif şapka (`equippedHatId`) ve kostüm (`equippedCostumeId`) tercihlerini koruyarak gösterme.
- **Detaylı 3B Akıllı Diş Fırçası:** Uygulama simgesi (`assets/icon/app_icon.jpg`) marka kimliğini yansıtan LED'li, Wi-Fi sinyalli, krom yakalı, esneyen kıllı ve eriyen jel macunlu özgün fırça çizimi.
- **Paralel Başlatma (`AppBootstrapService`):** Servis başlatmalarını splash oynarken arka planda paralel yürütüp algılanan açılış süresini kısaltma.
- **Dokunarak Atlama:** Kullanıcı ekranın herhangi bir yerine dokunduğunda animasyonu beklemeden `HomeScreen`'e geçebilme.
- **Erişilebilirlik:** `MediaQuery.disableAnimations == true` olduğunda hareketli sekansı atlayıp statik, sade bir açılış gösterme.
- **Tema & Native Splash Uyumu:** Açık ve koyu temada Android/iOS native açılış rengini Flutter splash ilk karesiyle eşleştirerek beyaz ekran çakmasını önleme.
- **10 Dilde Yerelleştirme:** Tüm `assets/translations/*.json` dosyalarına `splash.tagline` ve `splash.tap_to_skip` anahtarlarını ekleme.

### Hedef Dışındakiler
- Açılışta ses efekti veya müzik çalma.
- Lottie, Rive veya üçüncü parti splash paketi ekleme.
- `OnboardingScreen` veya `HomeScreen` içindeki mevcut akış ve veri mantığını değiştirme.

### Anti-Hedefler
- Herhangi bir servis başlatma hatasında veya ağ gecikmesinde splash ekranında takılı kalma.
- Native splash → Flutter splash geçişinde beyaz ekran çakması (flash).
- Kullanıcının dokunarak geçemediği zorunlu uzun bekleme.
- Düşük/orta seviye cihazlarda kare düşüren ağır `ImageFilter.blur` veya kontrolsüz `saveLayer` kullanımı.

---

## 3. Değerlendirilen Yaklaşımlar

| Yaklaşım | Süre | Artıları | Ödünleşimleri | Karar |
| :--- | :---: | :--- | :--- | :--- |
| **1. Koreografili "Pırıl Diş" + Paralel Başlatma** | ~2.0 sn | Dengeli, hızlı, paralel başlatmalı, düşük sürtünmeli | Hikâye yönü daha sade | Değerlendirildi |
| **2. Sade ve Hızlı Maskot Splash** | ~1.6 sn | En düşük risk, minimal dosya değişikliği | Statik native bekleme + görsel etki sınırlı | Değerlendirildi |
| **3. Hikâyeli Mini Fırçalama Dönüşümü** | ~2.8 sn | Markanın hikâyesini ("fırçala → pırıl diş") ilk saniyede anlatır; çocuklar için en eğlenceli | Günlük kullanımda dokunarak atlama + yüksek kaliteli fırça çizimi gerekir | **Seçildi** |

Kullanıcı **Konsept 3**'ü seçmiş ve özellikle **diş fırçasının daha detaylı tasarlanmasını** istemiştir. Seçilen yaklaşım, 1. yaklaşımdaki **paralel başlatma** ve **native renk eşleşmesi** ile güçlendirilerek uygulanacaktır.

---

## 4. Koreografi ve Zaman Çizelgesi (2800 ms)

| Zaman Aralığı | Faz | Görsel Davranış |
| :--- | :--- | :--- |
| `0.00s – 0.55s` | Uykulu Giriş | Maskot `MascotMood.sleepy`, `toolId: 'tool_none'` olarak `easeOutBack` ile sahneye girer. Sağ üstte yüzen `z Z` harfleri belirir ve yukarı süzülerek kaybolur. |
| `0.52s – 1.65s` | Akıllı Fırçalama & Köpük | `SplashSmartToothbrushPainter` sağdan kavisle girer ve **2.5 tempolu fırçalama döngüsü** yapar. Kıllar hareket yönüne esner (`bristleBend`), jel macun şeridi eriyerek köpüğe dönüşür (`pasteAmount: 1.0 → 0.15`), 10–12 adet 3B sabun köpüğü ve kavisli hareket yayları (motion arcs) patlar. Maskot fırçalamaya ritmik olarak sallanır. |
| `1.55s – 2.45s` | Pırıl Pırıl Dönüşüm | Maskot elastic pop ile `MascotMood.sparkling` durumuna ve kullanıcının kendi el aletine (`tool_sparkle_brush` vb.) döner. Arka plan parlama halesi açılır, seramik diş gövdesi üzerinde çapraz parlaklık süpürmesi (`sheen`) geçer, 6 adet 4 köşeli altın/beyaz/camgöbeği yıldız patlar. `BrushAI` başlığı ve `splash.tagline` yükselir; altta `splash.tap_to_skip` ipucu görünür. |
| `2.48s – 2.80s` | Çıkış Geçişi | `bootstrapFuture` tamamlandıysa `Fade + Scale (0.96 → 1.0)` geçişiyle `HomeScreen`'e `pushReplacement` yapılır. Bootstrap henüz bitmediyse maskot `sparkling` idle zıplama döngüsünde bekler (hata veya 8 sn güvenli zaman aşımında kilitlenmeden geçer). |

### Özel Durumlar
- **Dokunarak Atlama:** Herhangi bir anda ekrana dokunulduğunda animasyon hızlıca çıkış fazına alınır; `bootstrapFuture` tamamlanır tamamlanmaz (veya 8 sn timeout sonrası) `HomeScreen`'e geçilir.
- **Hareketi Azalt (`MediaQuery.disableAnimations == true`):** Fırçalama ve parçacık animasyonları oynatılmaz; statik `sparkling` maskot + `BrushAI` + `splash.tagline` gösterilir ve bootstrap tamamlanınca (minimum **400 ms**) doğrudan `HomeScreen`'e geçilir.
- **Tema Renkleri:**
  - Açık tema arka plan gradyanı: `#1E88E5 → #2979FF → #40C4FF`
  - Koyu tema arka plan gradyanı: `#0D2137 → #102027 → #1565C0`

---

## 5. Detaylı Akıllı Diş Fırçası Tasarımı (`SplashSmartToothbrushPainter`)

`SplashSmartToothbrushPainter` şu parametreleri alır:
- `bristleBend` (`-1.0 .. 1.0`): Fırçalama hız ve yönüne göre kıl uçlarının esneme miktarı.
- `pasteAmount` (`0.0 .. 1.0`): Kıllar üzerindeki jel macun şeridinin kalan hacmi.
- `pulsePhase` (`0.0 .. 1.0`): Güç düğmesi LED'i, alt durum LED'leri ve Wi-Fi dalga nabzı.
- `motionDirection` (`-1.0 .. 1.0`): Hareket yaylarının yönü ve yoğunluğu.

Katman yapısı (`app_icon.jpg` marka kimliğiyle uyumlu):
1. **Gövde & Boyun:** Konik beyaz seramik boyun; boyun–sap birleşiminde 3B metalik krom yaka halkası (`#CFD8DC → #FFFFFF → #90A4AE`); canlı akıllı gövde gradyanı (`#40C4FF → #2979FF → #0D9488`); üst kenarda ince 3B cam parlama şeridi ve alt kenarda yumuşak derinlik gölgesi.
2. **Ergonomik Tutuş Pedi:** Gövde orta bölgesinde kavisli koyu-teal kauçuk ped ve 4 adet ince kaymaz tırtık çizgisi.
3. **Akıllı (AI / Smart) Detaylar:**
   - Gömülü dairesel güç düğmesi + nefes alan camgöbeği LED halka + beyaz power sembolü.
   - Alt sapta sırayla nabız atan 3 mini durum/şarj LED'i (`#00E676`, `#40C4FF`, `#FFD700`).
   - Boyun üstünde nabızla yayılan 3 kavisli Wi-Fi / akıllı sinyal dalgası.
4. **Çok Katmanlı 3B Fırça Kafası & Kıllar:** Kavisli beyaz-mavi plastik kafa ve yumuşak koruyucu arka yastık; **6 ayrı demet** halinde 3 renkli (beyaz, `#40C4FF` mavi, `#2DD4BF` mint güç uçları) gölgeli kıllar. Fırçalama yönüne göre `bristleBend` değeriyle uçlar gerçekçi biçimde eğilir.
5. **Jel Dokulu Diş Macunu Şeridi:** Kılların ucunda S-dalga formunda çift renkli mint-turkuaz + parlak beyaz highlight şeritli 3B jel macun. Fırçalama boyunca `pasteAmount` ile `1.0 → 0.15` aralığında eriyip köpüğe dönüşür.
6. **Hareket & Parıltı:** Fırça ucunu takip eden ince kavisli hareket yayları (motion arcs) ve tepe noktasında küçük 4 köşeli altın parıltı.

---

## 6. Teknik Mimari ve Dosya Haritası

### Yeni Dosyalar
- `lib/core/services/app_bootstrap_service.dart`
  - `Future<void> bootstrap()` metodu idempotent olarak `dotenv`, `initializeDateFormatting`, `DeviceConfigService`, koşullu `SupabaseService`, `MusicConfigService` ve `SyncService` başlatmalarını yürütür.
  - Her bağımsız adım `try-catch` ile sarılır; hiçbir hata splash ekranını kilitlemez.
  - Üst düzeyde **8 saniyelik** güvenli zaman aşımı (timeout) uygulanır.
- `lib/ui/screens/splash/animated_splash_screen.dart`
  - Tek `AnimationController` + zaman dilimi (`Interval`/türetilmiş faz) yapısıyla 2800 ms'lik hikâyeyi yönetir.
  - `bootstrapFuture` ve `disableAnimations` kontrolünü, dokunarak atlamayı ve `HomeScreen` geçişini yönetir.
- `lib/ui/screens/splash/splash_smart_toothbrush_painter.dart`
  - Yüksek detaylı 3B akıllı diş fırçası çizicisi.
- `lib/ui/screens/splash/splash_effects_painter.dart`
  - 3B sabun köpükleri, yüzen `z Z`, çapraz seramik parlaklık süpürmesi (`sheen`), 4 köşeli yıldız patlaması ve arka plan ışık halesi çizicisi.

### Güncellenecek Dosyalar
- `lib/main.dart`: Ağır başlatma adımlarını `AppBootstrapService`'e taşıyıp `runApp` çağrısını anında yapar; deep link (`funbrushai://`) geldiğinde başlatma tamamlanmadan işlem yapmaması için `AppBootstrapService` ile senkronize eder; `MaterialApp.home` değerini `AnimatedSplashScreen` yapar.
- **Android Native Splash:**
  - `android/app/src/main/res/values/colors.xml` → `splash_background`: `#1E88E5`
  - `android/app/src/main/res/values-night/colors.xml` → `splash_background`: `#0D2137`
  - `android/app/src/main/res/drawable/launch_background.xml` ve `drawable-v21/launch_background.xml` → `@color/splash_background`
- **iOS Native Splash:**
  - `ios/Runner/Base.lproj/LaunchScreen.storyboard` → arka plan rengi `#1E88E5` (koyu mod için uyumlu named color / sRGB başlangıç rengi).
- **Yerelleştirme (10 dil):**
  - `assets/translations/*.json` (`tr-TR`, `en-US`, `de-DE`, `fr-FR`, `es-ES`, `pt-BR`, `ja-JP`, `ko-KR`, `zh-CN`, `zh-TW`) dosyalarına `splash.tagline` ve `splash.tap_to_skip` anahtarları.

### Test Dosyaları
- `test/core/services/app_bootstrap_service_test.dart`: Idempotency, hata toleransı ve zaman aşımı davranışı.
- `test/ui/screens/animated_splash_screen_test.dart`: Normal akış geçişi, dokunarak atlama, `disableAnimations` modu ve geç biten bootstrap'te bekleme davranışı.
- `test/core/l10n/translations_consistency_test.dart`: Mevcut test tüm 10 dilde yeni anahtarların ve yer tutucuların tutarlılığını otomatik doğrular.

---

## 7. Doğrulama ve Uygulayıcıya Bırakılan Detaylar

### Doğrulama
- `flutter analyze` hatasız tamamlanmalı.
- `flutter test` tüm yeni ve mevcut testleri geçmeli.
- Hem Açık hem Koyu temada native→Flutter geçişinde beyaz ekran çakması olmadığı görsel olarak kontrol edilmeli.

### Uygulayıcıya (ve `animation-designer` Ajanına) Bırakılan Detaylar
- Köpük parçacıklarının deterministik başlangıç pozisyonları/boyutları (sabit tohumlu liste).
- Fırçanın ekran en-boy oranına göre dinamik ölçeklenmesi (küçük ekranlarda taşma yapmayacak şekilde clamp edilmiş oranlar).
- `HomeScreen` geçişinde mevcut `OnboardingScreen` akışının korunması.
- Uygulama sırasında `animation-designer` alt ajanı tanımlanıp `animated_splash_screen.dart`, `splash_smart_toothbrush_painter.dart` ve `splash_effects_painter.dart` dosyalarının görsel kalitesi ve 60 FPS çizim verimliliği doğrudan ona ürettirilecektir.
