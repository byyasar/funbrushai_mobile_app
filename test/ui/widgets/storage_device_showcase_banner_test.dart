import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fun_brush_ai_mobile_app/core/services/device_config_service.dart';
import 'package:fun_brush_ai_mobile_app/ui/widgets/storage_device_showcase_banner.dart';
import 'package:fun_brush_ai_mobile_app/ui/widgets/storage_mode_picker_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestAssetLoader extends AssetLoader {
  const _TestAssetLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return {
      'drawer': {
        'cloud_mode': 'Supabase (Bulut)',
      },
      'storage': {
        'picker_title': 'Nasıl Kullanmak İstersiniz?',
        'picker_subtitle':
            'Seçiminiz hatırlanır; dilediğiniz zaman Cihaz Ayarları üzerinden diğer moda geçebilir veya verilerinizi aktarabilirsiniz.',
        'badge_offline': 'İnternetsiz',
        'badge_multi_device': 'Çoklu Cihaz',
        'local_card_title': 'Çevrimdışı (Bu Cihazda)',
        'local_card_desc':
            'Tüm profiller, fırçalama kayıtları, avatarlar ve randevular yalnızca bu telefonda saklanır.',
        'cloud_card_desc':
            'Veriler Supabase ile bulutta yedeklenir ve cihazlar arası senkronize edilir.',
        'device_owners_badge': 'AKILLI CİHAZ',
        'device_owners_note': "Cihaz'a sahip olan kullanıcılar için",
      },
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  group('StorageDeviceShowcaseBanner', () {
    for (final isDark in [false, true]) {
      for (final isSelected in [false, true]) {
        testWidgets(
          'renders cihaz.png and texts (isDark: $isDark, isSelected: $isSelected)',
          (tester) async {
            await tester.pumpWidget(
              MaterialApp(
                theme: isDark ? ThemeData.dark() : ThemeData.light(),
                home: Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: 300,
                      child: StorageDeviceShowcaseBanner(
                        isDark: isDark,
                        isSelected: isSelected,
                        badgeText: 'AKILLI CİHAZ',
                        noteText: "Cihaz'a sahip olan kullanıcılar için",
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.text('AKILLI CİHAZ'), findsOneWidget);
            expect(
              find.text("Cihaz'a sahip olan kullanıcılar için"),
              findsOneWidget,
            );
            final image = tester.widget<Image>(find.byType(Image));
            expect(image.image, isA<AssetImage>());
            expect(
              (image.image as AssetImage).assetName,
              'assets/icon/cihaz.png',
            );
            expect(image.fit, BoxFit.contain);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets(
      'handles long fr-FR text on narrow width with 1.3x text scale without overflow',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 240,
                    child: StorageDeviceShowcaseBanner(
                      isDark: false,
                      isSelected: true,
                      compact: true,
                      badgeText: 'APPAREIL CONNECTÉ',
                      noteText: "Pour les utilisateurs possédant l'appareil",
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('APPAREIL CONNECTÉ'), findsOneWidget);
        expect(
          find.text("Pour les utilisateurs possédant l'appareil"),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('StorageModePickerDialog', () {
    Future<void> pumpDialogHost(
      WidgetTester tester, {
      required ValueChanged<StorageMode?> onResult,
    }) async {
      tester.view.physicalSize = const Size(360, 640);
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
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 640),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: Scaffold(
                  body: Builder(
                    builder: (btnCtx) => Center(
                      child: ElevatedButton(
                        onPressed: () async {
                          final res =
                              await StorageModePickerDialog.show(btnCtx);
                          onResult(res);
                        },
                        child: const Text('Open'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'shows showcase banner once on Supabase card only with no overflow and returns local mode',
      (tester) async {
        StorageMode? result;
        await pumpDialogHost(tester, onResult: (m) => result = m);

        expect(find.byType(StorageDeviceShowcaseBanner), findsOneWidget);
        expect(find.text('AKILLI CİHAZ'), findsOneWidget);
        expect(
          find.text("Cihaz'a sahip olan kullanıcılar için"),
          findsOneWidget,
        );
        final image = tester.widget<Image>(find.byType(Image));
        expect(
          (image.image as AssetImage).assetName,
          'assets/icon/cihaz.png',
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Çevrimdışı (Bu Cihazda)'));
        await tester.pumpAndSettle();
        expect(result, StorageMode.local);
      },
    );

    testWidgets('returns supabase mode when Supabase card is tapped', (
      tester,
    ) async {
      StorageMode? result;
      await pumpDialogHost(tester, onResult: (m) => result = m);

      await tester.ensureVisible(find.text('Supabase (Bulut)'));
      await tester.tap(find.text('Supabase (Bulut)'));
      await tester.pumpAndSettle();
      expect(result, StorageMode.supabase);
    });
  });
}
