import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fun_brush_ai_mobile_app/ui/screens/splash/animated_splash_screen.dart';
import 'package:fun_brush_ai_mobile_app/ui/screens/splash/splash_smart_toothbrush_painter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestAssetLoader extends AssetLoader {
  const _TestAssetLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return {
      'splash': {
        'tagline': 'Pırıl Pırıl Gülüşler!',
        'tap_to_skip': 'Geçmek için dokun',
      },
    };
  }
}

Future<void> _pumpSplash(
  WidgetTester tester, {
  required Future<void> bootstrapFuture,
  Duration totalDuration = const Duration(milliseconds: 600),
  Duration reducedMotionDuration = const Duration(milliseconds: 200),
  Duration maxWaitAfterAnimation = const Duration(seconds: 8),
  bool disableAnimations = false,
  bool isDark = false,
  Size size = const Size(400, 800),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('tr', 'TR')],
      path: 'assets/translations',
      fallbackLocale: const Locale('tr', 'TR'),
      startLocale: const Locale('tr', 'TR'),
      assetLoader: const _TestAssetLoader(),
      child: Builder(
        builder: (context) => MaterialApp(
          theme: isDark ? ThemeData.dark() : ThemeData.light(),
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              disableAnimations: disableAnimations,
              textScaler: TextScaler.linear(textScale),
            ),
            child: AnimatedSplashScreen(
              bootstrapFuture: bootstrapFuture,
              totalDuration: totalDuration,
              reducedMotionDuration: reducedMotionDuration,
              maxWaitAfterAnimation: maxWaitAfterAnimation,
              nextScreenBuilder: (_) => const Scaffold(
                body: Center(child: Text('HOME_READY')),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  group('AnimatedSplashScreen', () {
    testWidgets('navigates to next screen after animation completes', (
      tester,
    ) async {
      await _pumpSplash(
        tester,
        bootstrapFuture: Future<void>.value(),
        totalDuration: const Duration(milliseconds: 600),
      );

      await tester.pump();
      expect(find.text('HOME_READY'), findsNothing);

      // Animasyon tamamlanması + geçiş
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('HOME_READY'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('skips immediately when tapped with completed bootstrap', (
      tester,
    ) async {
      await _pumpSplash(
        tester,
        bootstrapFuture: Future<void>.value(),
        totalDuration: const Duration(seconds: 5),
      );

      await tester.pump();
      await tester.tap(find.byType(AnimatedSplashScreen));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('HOME_READY'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('waits for slow bootstrap before navigating', (tester) async {
      final completer = Completer<void>();

      await _pumpSplash(
        tester,
        bootstrapFuture: completer.future,
        totalDuration: const Duration(milliseconds: 300),
        maxWaitAfterAnimation: const Duration(seconds: 10),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('HOME_READY'), findsNothing);

      completer.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('HOME_READY'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('navigates safely when bootstrapFuture throws an error', (
      tester,
    ) async {
      final completer = Completer<void>();

      await _pumpSplash(
        tester,
        bootstrapFuture: completer.future,
        totalDuration: const Duration(milliseconds: 400),
      );

      await tester.pump();
      // Widget mount olup catchError bağlandıktan sonra hatayı tetikle
      completer.completeError(Exception('network fail'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('HOME_READY'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'skips brush animation and navigates quickly when disableAnimations is true',
      (tester) async {
        await _pumpSplash(
          tester,
          bootstrapFuture: Future<void>.value(),
          disableAnimations: true,
          reducedMotionDuration: const Duration(milliseconds: 150),
        );

        await tester.pump();

        final hasBrushPainter = find
            .byWidgetPredicate(
              (w) =>
                  w is CustomPaint &&
                  w.painter is SplashSmartToothbrushPainter,
            )
            .evaluate()
            .isNotEmpty;
        expect(hasBrushPainter, isFalse);

        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('HOME_READY'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('renders cleanly on small dark screen with 1.3x text scale', (
      tester,
    ) async {
      await _pumpSplash(
        tester,
        bootstrapFuture: Future<void>.value(),
        totalDuration: const Duration(milliseconds: 800),
        isDark: true,
        size: const Size(360, 640),
        textScale: 1.3,
      );

      await tester.pump();
      // Fırçalama ve dönüşüm anlarını kontrol et
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);

      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('HOME_READY'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
