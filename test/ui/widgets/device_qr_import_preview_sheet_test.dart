import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fun_brush_ai_mobile_app/core/models/device_qr_config.dart';
import 'package:fun_brush_ai_mobile_app/core/services/device_config_service.dart';
import 'package:fun_brush_ai_mobile_app/ui/widgets/device_qr_import_preview_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestAssetLoader extends AssetLoader {
  const _TestAssetLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return {
      'common': {
        'cancel': 'İptal',
      },
      'device': {
        'mode_supabase': 'Supabase (Bulut)',
        'mode_local': 'Yerel (Local)',
        'qr_import_title': 'Ayarları İçe Aktar',
        'qr_import_subtitle': 'Uygulamadan önce QR içeriğini kontrol edin.',
        'qr_import_apply': 'Doğrula ve Uygula',
        'qr_field_current_device': 'Mevcut Cihaz',
        'qr_field_new_device': 'Yeni Cihaz',
        'qr_field_storage_mode': 'Depolama Modu',
        'qr_field_server': 'Sunucu',
        'qr_field_api_key': 'API Anahtarı',
        'qr_field_account': 'Hesap E-postası',
        'qr_field_password': 'Parola',
        'qr_server_default': 'Varsayılan BrushAI Bulut',
        'qr_server_custom': 'Özel ({})',
        'qr_warning_third_party_host':
            'Bu ayar verilerinizi üçüncü parti sunucuya ({}) yönlendirecektir.',
        'qr_warning_pending_sync':
            'Henüz senkronize edilmemiş {} kayıt bulunuyor.',
        'qr_info_local_only':
            'Yerel modda veriler yalnızca bu cihazda saklanır.',
        'qr_info_cloud_auth_required':
            'Bulut moduna geçiş için cihaz parolası doğrulaması gereklidir.',
        'qr_info_auto_login':
            'Onayladığınızda bu hesap bilgileriyle otomatik olarak oturum açılacaktır.',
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

  Future<void> pumpSheetHost(
    WidgetTester tester, {
    required DeviceQrConfig importedConfig,
    String currentDeviceId = 'Cihaz1',
    StorageMode currentStorageMode = StorageMode.supabase,
    int pendingSyncCount = 0,
    bool isDark = false,
    required ValueChanged<bool> onResult,
  }) async {
    tester.view.physicalSize = const Size(400, 800);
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
            home: Scaffold(
              body: Builder(
                builder: (btnCtx) => Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      final confirmed = await DeviceQrImportPreviewSheet.show(
                        btnCtx,
                        importedConfig: importedConfig,
                        currentDeviceId: currentDeviceId,
                        currentStorageMode: currentStorageMode,
                        pendingSyncCount: pendingSyncCount,
                      );
                      onResult(confirmed);
                    },
                    child: const Text('Open Sheet'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();
  }

  group('DeviceQrImportPreviewSheet', () {
    testWidgets(
      'standard cloud QR shows device diff, default server, cloud info and hides API key & third-party warning',
      (tester) async {
        const config = DeviceQrConfig(
          deviceId: 'AileBanyo2',
          storageMode: StorageMode.supabase,
          customServer: false,
        );

        await pumpSheetHost(
          tester,
          importedConfig: config,
          currentDeviceId: 'Cihaz1',
          currentStorageMode: StorageMode.supabase,
          onResult: (_) {},
        );

        expect(find.text('Ayarları İçe Aktar'), findsOneWidget);
        expect(find.text('Cihaz1'), findsOneWidget);
        expect(find.text('AileBanyo2'), findsOneWidget);
        expect(find.text('Supabase (Bulut)'), findsOneWidget);
        expect(find.text('Varsayılan BrushAI Bulut'), findsOneWidget);
        expect(
          find.text(
            'Bulut moduna geçiş için cihaz parolası doğrulaması gereklidir.',
          ),
          findsOneWidget,
        );

        expect(find.text('API Anahtarı'), findsNothing);
        expect(find.textContaining('üçüncü parti sunucuya'), findsNothing);
        expect(find.textContaining('senkronize edilmemiş'), findsNothing);
        expect(
          find.text('Yerel modda veriler yalnızca bu cihazda saklanır.'),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'custom third-party server QR shows custom host, masked API key only, third-party & pending sync warnings',
      (tester) async {
        const rawKey =
            'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoiYW5vbiJ9.sig9876';
        const config = DeviceQrConfig(
          deviceId: 'EvMerkez',
          storageMode: StorageMode.supabase,
          customServer: true,
          dbUrl: 'https://db.myhome.org',
          apiKey: rawKey,
        );

        await pumpSheetHost(
          tester,
          importedConfig: config,
          currentDeviceId: 'Cihaz1',
          currentStorageMode: StorageMode.supabase,
          pendingSyncCount: 3,
          isDark: true,
          onResult: (_) {},
        );

        expect(find.text('Özel (db.myhome.org)'), findsOneWidget);
        expect(find.text('API Anahtarı'), findsOneWidget);
        expect(find.text(config.maskedApiKey!), findsOneWidget);
        expect(find.text(rawKey), findsNothing);
        expect(
          find.text(
            'Bu ayar verilerinizi üçüncü parti sunucuya (db.myhome.org) yönlendirecektir.',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Henüz senkronize edilmemiş 3 kayıt bulunuyor.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('local mode QR displays local-only info banner', (tester) async {
      const config = DeviceQrConfig(
        deviceId: 'OfflineCihaz',
        storageMode: StorageMode.local,
        customServer: false,
      );

      await pumpSheetHost(
        tester,
        importedConfig: config,
        currentDeviceId: 'Cihaz1',
        currentStorageMode: StorageMode.supabase,
        onResult: (_) {},
      );

      expect(find.text('Yerel (Local)'), findsOneWidget);
      expect(
        find.text('Yerel modda veriler yalnızca bu cihazda saklanır.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Bulut moduna geçiş için cihaz parolası doğrulaması gereklidir.',
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Cancel button returns false and Apply button returns true', (
      tester,
    ) async {
      const config = DeviceQrConfig(
        deviceId: 'YeniCihaz',
        storageMode: StorageMode.supabase,
        customServer: false,
      );

      bool? cancelResult;
      await pumpSheetHost(
        tester,
        importedConfig: config,
        onResult: (value) => cancelResult = value,
      );

      await tester.ensureVisible(find.text('İptal'));
      await tester.tap(find.text('İptal'));
      await tester.pumpAndSettle();
      expect(cancelResult, isFalse);

      bool? applyResult;
      await pumpSheetHost(
        tester,
        importedConfig: config,
        onResult: (value) => applyResult = value,
      );

      await tester.ensureVisible(find.text('Doğrula ve Uygula'));
      await tester.tap(find.text('Doğrula ve Uygula'));
      await tester.pumpAndSettle();
      expect(applyResult, isTrue);
    });

    testWidgets(
      'QR with credentials shows email, masks password as dots (never raw password), and shows auto-login info',
      (tester) async {
        const rawPassword = 'SuperSecretPassword99';
        const config = DeviceQrConfig(
          deviceId: 'AileBanyo3',
          storageMode: StorageMode.supabase,
          customServer: false,
          accountEmail: 'aile@example.com',
          accountPassword: rawPassword,
        );

        await pumpSheetHost(
          tester,
          importedConfig: config,
          currentDeviceId: 'Cihaz1',
          currentStorageMode: StorageMode.local,
          onResult: (_) {},
        );

        expect(find.text('Hesap E-postası'), findsOneWidget);
        expect(find.text('aile@example.com'), findsOneWidget);
        expect(find.text('Parola'), findsOneWidget);
        expect(find.text('••••••••'), findsOneWidget);
        expect(find.text(rawPassword), findsNothing);
        expect(
          find.text(
            'Onayladığınızda bu hesap bilgileriyle otomatik olarak oturum açılacaktır.',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Bulut moduna geçiş için cihaz parolası doğrulaması gereklidir.',
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
