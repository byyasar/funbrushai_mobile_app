# Animated Splash Screen Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** FunBrush AI (`BrushAI`) açılışına mevcut "Pırıl Diş" maskotunu ve yüksek detaylı 3B akıllı diş fırçasını kullanan 60 FPS hikâyeli mini fırçalama dönüşümü Animated Splash Screen eklemek.

**Architecture:** Ağır servis başlatmaları `AppBootstrapService` içinde idempotent ve hata toleranslı şekilde paralel yürütülür. Animasyon ekranı ve iki özel `CustomPainter` (`SplashSmartToothbrushPainter`, `SplashEffectsPainter`), özel tanımlanan `animation-designer` alt ajanı tarafından saf Flutter ile üretilir; Android/iOS native splash renkleri ilk kareyle eşleştirilir.

**Tech Stack:** Flutter, Dart, `CustomPainter`, `AnimationController`, `provider`, `easy_localization`

**Spec:** [2026-12-22-animated-splash-screen-design.md](file:///Users/ysrmacbook/Desktop/Fikirler%26%20Projeler/funbrushai_mobile_app/docs/superpowers/specs/2026-12-22-animated-splash-screen-design.md)

---

- [x] **Görev 1:** Uygulama planını kaydet (`docs/superpowers/plans/2026-12-22-animated-splash-screen.md`).
- [x] **Görev 2:** `AppBootstrapService` (`lib/core/services/app_bootstrap_service.dart`) ve birim testlerini (`test/core/services/app_bootstrap_service_test.dart`) oluştur.
- [x] **Görev 3:** Tüm 10 `assets/translations/*.json` dosyasına `splash.tagline` ve `splash.tap_to_skip` anahtarlarını ekle.
- [x] **Görev 4:** `animation-designer` alt ajanını tanımla ve `splash_smart_toothbrush_painter.dart`, `splash_effects_painter.dart`, `animated_splash_screen.dart` dosyalarını ürettir.
- [x] **Görev 5:** `lib/main.dart`, Android (`colors.xml`, `values-night/colors.xml`, `launch_background.xml`) ve iOS (`LaunchScreen.storyboard`) native splash entegrasyonlarını tamamla.
- [x] **Görev 6:** `test/ui/screens/animated_splash_screen_test.dart` widget testlerini yaz, `flutter analyze` ve `flutter test` ile doğrula.
