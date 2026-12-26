import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fun_brush_ai_mobile_app/core/services/device_config_service.dart';
import 'package:fun_brush_ai_mobile_app/ui/widgets/device_qr_code_widget.dart';
import 'package:fun_brush_ai_mobile_app/ui/widgets/device_qr_share_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _QrTestAssetLoader extends AssetLoader {
  const _QrTestAssetLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return {
      'common': {
        'close': 'Kapat',
      },
      'device': {
        'mode_local': 'Yerel Mod',
        'mode_supabase': 'Supabase (Bulut)',
        'qr_share_title': 'Ayarları QR ile Paylaş',
        'qr_share_subtitle':
            'Diğer cihazdan bu QR kodu taratarak ayarları hızlıca aktarabilirsiniz.',
        'qr_include_custom_server': 'Özel sunucu bilgilerini dahil et',
        'qr_include_custom_server_sub':
            'Özel sunucu URL ve API anahtarını QR koda ekler.',
        'qr_include_credentials':
            'Hesap giriş bilgilerini dahil et (Otomatik giriş)',
        'qr_include_credentials_sub':
            'Diğer cihazda e-posta ve parolanızla otomatik oturum açılmasını sağlar.',
        'qr_credentials_email_label': 'Hesap E-postası',
        'qr_credentials_password_label': 'Hesap Parolası',
        'qr_credentials_warning':
            'DİKKAT: Bu QR kodu hesap e-postanızı ve parolanızı açık metin olarak içerir!',
        'qr_credentials_hint':
            'QR kodunu oluşturmak için geçerli bir e-posta ve en az 8 karakterli parola girin.',
        'qr_err_invalid_credentials':
            'QR içindeki hesap e-postası veya parolası geçersiz.',
        'qr_standard_info':
            'Bu QR kod yalnızca cihaz kimliği ve depolama modunu içerir.',
        'qr_custom_server_warning':
            'Dikkat: Bu QR kod özel sunucu bağlantı bilgilerini içerir.',
        'qr_err_forbidden_secret':
            'Güvenlik nedeniyle gizli (service_role / sb_secret) anahtar QR ile paylaşılamaz.',
        'qr_err_insecure_url': 'Yalnızca güvenli HTTPS sunucu adresleri paylaşılabilir.',
        'qr_err_blocked_host': 'Bu sunucu adresi güvenlik nedeniyle engellendi.',
        'qr_err_invalid_data': 'Geçersiz yapılandırma verisi.',
      },
    };
  }
}

String _makeJwtWithRole(String role) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final payload = base64Url.encode(utf8.encode('{"role":"$role","sub":"123"}'));
  return '$header.$payload.signature_part_placeholder';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  Future<void> pumpSheet(
    WidgetTester tester, {
    required String deviceId,
    required StorageMode storageMode,
    required String dbUrl,
    required String apiKey,
    bool? isCustomServerOverride,
    String? accountEmail,
    String? accountPassword,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    tester.view.physicalSize = const Size(420, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('tr', 'TR')],
        path: 'assets/translations',
        fallbackLocale: const Locale('tr', 'TR'),
        startLocale: const Locale('tr', 'TR'),
        assetLoader: const _QrTestAssetLoader(),
        child: Builder(
          builder: (context) => MaterialApp(
            theme: ThemeData.light(),
            darkTheme: ThemeData.dark(),
            themeMode: themeMode,
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            home: Scaffold(
              body: DeviceQrShareSheet(
                deviceId: deviceId,
                storageMode: storageMode,
                dbUrl: dbUrl,
                apiKey: apiKey,
                isCustomServerOverride: isCustomServerOverride,
                accountEmail: accountEmail,
                accountPassword: accountPassword,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('DeviceQrShareSheet', () {
    testWidgets(
      'default server renders DeviceQrCodeWidget, shows standard info, hides custom server switch',
      (tester) async {
        await pumpSheet(
          tester,
          deviceId: 'Cihaz1',
          storageMode: StorageMode.supabase,
          dbUrl: 'https://example.supabase.co',
          apiKey: _makeJwtWithRole('anon'),
          isCustomServerOverride: false,
        );

        expect(find.byType(DeviceQrCodeWidget), findsOneWidget);
        expect(
          find.text('Bu QR kod yalnızca cihaz kimliği ve depolama modunu içerir.'),
          findsOneWidget,
        );
        expect(
          find.text('Özel sunucu bilgilerini dahil et'),
          findsNothing,
        );
        expect(
          find.text('Hesap giriş bilgilerini dahil et (Otomatik giriş)'),
          findsOneWidget,
        );
        expect(find.text('Cihaz1'), findsOneWidget);
        expect(find.text('Supabase (Bulut)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'custom server shows switch initially off; toggling ON switches banner to warning and keeps QR rendered',
      (tester) async {
        await pumpSheet(
          tester,
          deviceId: 'AileBanyo',
          storageMode: StorageMode.supabase,
          dbUrl: 'https://custom-project.supabase.co',
          apiKey: _makeJwtWithRole('anon'),
          isCustomServerOverride: true,
        );

        final switchFinder = find.widgetWithText(
          SwitchListTile,
          'Özel sunucu bilgilerini dahil et',
        );
        expect(switchFinder, findsOneWidget);
        expect(tester.widget<SwitchListTile>(switchFinder).value, isFalse);
        expect(
          find.text('Bu QR kod yalnızca cihaz kimliği ve depolama modunu içerir.'),
          findsOneWidget,
        );
        expect(find.byType(DeviceQrCodeWidget), findsOneWidget);

        await tester.tap(switchFinder);
        await tester.pumpAndSettle();

        expect(tester.widget<SwitchListTile>(switchFinder).value, isTrue);
        expect(
          find.text(
            'Dikkat: Bu QR kod özel sunucu bağlantı bilgilerini içerir.',
          ),
          findsOneWidget,
        );
        expect(find.byType(DeviceQrCodeWidget), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'forbidden sb_secret_ API key hides QR and shows forbidden secret error when custom server is toggled ON',
      (tester) async {
        await pumpSheet(
          tester,
          deviceId: 'CihazSecret1',
          storageMode: StorageMode.supabase,
          dbUrl: 'https://custom-project.supabase.co',
          apiKey: 'sb_secret_1234567890abcdefghij',
          isCustomServerOverride: true,
        );

        // Initially off -> QR is visible
        expect(find.byType(DeviceQrCodeWidget), findsOneWidget);

        await tester.tap(
          find.widgetWithText(
            SwitchListTile,
            'Özel sunucu bilgilerini dahil et',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DeviceQrCodeWidget), findsNothing);
        expect(
          find.text(
            'Güvenlik nedeniyle gizli (service_role / sb_secret) anahtar QR ile paylaşılamaz.',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'forbidden service_role JWT API key hides QR and shows forbidden secret error when custom server is toggled ON',
      (tester) async {
        await pumpSheet(
          tester,
          deviceId: 'CihazSecret2',
          storageMode: StorageMode.supabase,
          dbUrl: 'https://custom-project.supabase.co',
          apiKey: _makeJwtWithRole('service_role'),
          isCustomServerOverride: true,
        );

        await tester.tap(
          find.widgetWithText(
            SwitchListTile,
            'Özel sunucu bilgilerini dahil et',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DeviceQrCodeWidget), findsNothing);
        expect(
          find.text(
            'Güvenlik nedeniyle gizli (service_role / sb_secret) anahtar QR ile paylaşılamaz.',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'credentials toggle is initially off, shows warning & inputs when toggled on, renders QR for valid credentials and hides QR for short password',
      (tester) async {
        await pumpSheet(
          tester,
          deviceId: 'CihazCreds',
          storageMode: StorageMode.supabase,
          dbUrl: 'https://example.supabase.co',
          apiKey: _makeJwtWithRole('anon'),
          isCustomServerOverride: false,
          accountEmail: 'aile@example.com',
          accountPassword: 'password123',
        );

        final credsSwitch = find.widgetWithText(
          SwitchListTile,
          'Hesap giriş bilgilerini dahil et (Otomatik giriş)',
        );
        expect(credsSwitch, findsOneWidget);
        expect(tester.widget<SwitchListTile>(credsSwitch).value, isFalse);
        expect(find.byType(TextField), findsNothing);
        expect(
          find.text(
            'DİKKAT: Bu QR kodu hesap e-postanızı ve parolanızı açık metin olarak içerir!',
          ),
          findsNothing,
        );

        // Toggle credentials ON -> warning, email/password inputs, and QR visible
        await tester.tap(credsSwitch);
        await tester.pumpAndSettle();

        expect(tester.widget<SwitchListTile>(credsSwitch).value, isTrue);
        expect(find.byType(TextField), findsNWidgets(2));
        expect(
          find.text(
            'DİKKAT: Bu QR kodu hesap e-postanızı ve parolanızı açık metin olarak içerir!',
          ),
          findsOneWidget,
        );
        expect(find.byType(DeviceQrCodeWidget), findsOneWidget);

        // Enter a short password (< 8 chars) -> QR hidden and error shown
        final passwordField = find.widgetWithText(TextField, 'Hesap Parolası');
        await tester.enterText(passwordField, '12345');
        await tester.pumpAndSettle();

        expect(find.byType(DeviceQrCodeWidget), findsNothing);
        expect(
          find.text('QR içindeki hesap e-postası veya parolası geçersiz.'),
          findsOneWidget,
        );

        // Clear password -> hint shown and QR hidden
        await tester.enterText(passwordField, '');
        await tester.pumpAndSettle();

        expect(find.byType(DeviceQrCodeWidget), findsNothing);
        expect(
          find.text(
            'QR kodunu oluşturmak için geçerli bir e-posta ve en az 8 karakterli parola girin.',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'dark mode keeps DeviceQrCodeWidget container background pure Colors.white for high contrast',
      (tester) async {
        await pumpSheet(
          tester,
          deviceId: 'DarkDevice',
          storageMode: StorageMode.local,
          dbUrl: 'https://example.supabase.co',
          apiKey: _makeJwtWithRole('anon'),
          isCustomServerOverride: false,
          themeMode: ThemeMode.dark,
        );

        final qrFinder = find.byType(DeviceQrCodeWidget);
        expect(qrFinder, findsOneWidget);

        final containerFinder = find.descendant(
          of: qrFinder,
          matching: find.byType(Container),
        );
        expect(containerFinder, findsOneWidget);

        final container = tester.widget<Container>(containerFinder);
        final decoration = container.decoration as BoxDecoration?;
        expect(decoration, isNotNull);
        expect(decoration!.color, Colors.white);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
