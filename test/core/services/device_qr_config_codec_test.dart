import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fun_brush_ai_mobile_app/core/models/device_qr_config.dart';
import 'package:fun_brush_ai_mobile_app/core/services/device_config_service.dart';
import 'package:fun_brush_ai_mobile_app/core/services/device_qr_config_codec.dart';

String _buildJwt(Map<String, dynamic> payload) {
  final header = base64Url.encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'}))).replaceAll('=', '');
  final body = base64Url.encode(utf8.encode(jsonEncode(payload))).replaceAll('=', '');
  const signature = 'dummysignature1234567890';
  return '$header.$body.$signature';
}

void main() {
  final validAnonJwt = _buildJwt({
    'iss': 'supabase',
    'ref': 'abcd1234',
    'role': 'anon',
    'iat': 1700000000,
    'exp': 2000000000,
  });

  final serviceRoleJwt = _buildJwt({
    'iss': 'supabase',
    'ref': 'abcd1234',
    'role': 'service_role',
    'iat': 1700000000,
    'exp': 2000000000,
  });

  final supabaseAdminJwt = _buildJwt({
    'iss': 'supabase',
    'ref': 'abcd1234',
    'role': 'supabase_admin',
    'iat': 1700000000,
    'exp': 2000000000,
  });

  const validPublishableKey = 'sb_publishable_abcdefghijklmnopqrstuvwxyz123456';
  const forbiddenSecretKey = 'sb_secret_abcdefghijklmnopqrstuvwxyz1234567890';

  group('DeviceQrConfig model', () {
    test('host, isThirdPartyHost, maskedApiKey for standard supabase host', () {
      final config = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.supabase,
        customServer: true,
        dbUrl: 'https://myproject.supabase.co',
        apiKey: validPublishableKey,
      );

      expect(config.host, 'myproject.supabase.co');
      expect(config.isThirdPartyHost, isFalse);
      expect(config.maskedApiKey, 'sb_publi...3456');
    });

    test('isThirdPartyHost is false for .supabase.in (case-insensitive)', () {
      const config = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.supabase,
        customServer: true,
        dbUrl: 'https://myproject.SUPABASE.IN',
        apiKey: validPublishableKey,
      );

      expect(config.host, 'myproject.supabase.in');
      expect(config.isThirdPartyHost, isFalse);
    });

    test('isThirdPartyHost is true for custom domain when customServer is true', () {
      const config = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.supabase,
        customServer: true,
        dbUrl: 'https://db.customdomain.org',
        apiKey: validPublishableKey,
      );

      expect(config.host, 'db.customdomain.org');
      expect(config.isThirdPartyHost, isTrue);
    });

    test('isThirdPartyHost is false when customServer is false', () {
      const config = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.supabase,
        customServer: false,
        dbUrl: 'https://db.customdomain.org',
      );

      expect(config.isThirdPartyHost, isFalse);
    });

    test('maskedApiKey returns null for null/empty and **** for short keys', () {
      const nullKey = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.local,
        customServer: false,
      );
      const emptyKey = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.local,
        customServer: false,
        apiKey: '',
      );
      const shortKey = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.local,
        customServer: false,
        apiKey: '123456789012',
      );

      expect(nullKey.maskedApiKey, isNull);
      expect(emptyKey.maskedApiKey, isNull);
      expect(shortKey.maskedApiKey, '****');
      expect(nullKey.host, isNull);
    });

    test('equality and hashCode work correctly', () {
      const a = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.supabase,
        customServer: true,
        dbUrl: 'https://proj.supabase.co',
        apiKey: validPublishableKey,
      );
      const b = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.supabase,
        customServer: true,
        dbUrl: 'https://proj.supabase.co',
        apiKey: validPublishableKey,
      );
      const c = DeviceQrConfig(
        deviceId: 'Cihaz2',
        storageMode: StorageMode.supabase,
        customServer: true,
        dbUrl: 'https://proj.supabase.co',
        apiKey: validPublishableKey,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });

  group('DeviceQrConfigCodec encode/decode round-trip', () {
    test('standard config (customServer: false) omits dbUrl and apiKey', () {
      const config = DeviceQrConfig(
        deviceId: 'Ev_Cihaz-1',
        storageMode: StorageMode.local,
        customServer: false,
        dbUrl: 'https://should-be-omitted.supabase.co',
        apiKey: validPublishableKey,
      );

      final encoded = DeviceQrConfigCodec.encode(config);
      expect(encoded.isSuccess, isTrue);
      expect(encoded.error, isNull);

      final rawMap = jsonDecode(encoded.payload!) as Map<String, dynamic>;
      expect(rawMap['app'], DeviceQrConfigCodec.appIdentifier);
      expect(rawMap['type'], DeviceQrConfigCodec.payloadType);
      expect(rawMap['v'], DeviceQrConfigCodec.currentVersion);
      expect(rawMap['deviceId'], 'Ev_Cihaz-1');
      expect(rawMap['storageMode'], 'local');
      expect(rawMap['customServer'], isFalse);
      expect(rawMap.containsKey('dbUrl'), isFalse);
      expect(rawMap.containsKey('apiKey'), isFalse);

      final decoded = DeviceQrConfigCodec.decode(encoded.payload!);
      expect(decoded.isSuccess, isTrue);
      expect(
        decoded.config,
        const DeviceQrConfig(
          deviceId: 'Ev_Cihaz-1',
          storageMode: StorageMode.local,
          customServer: false,
        ),
      );
    });

    test('custom server config round-trips with publishable key and anon JWT', () {
      for (final key in [validPublishableKey, validAnonJwt]) {
        final config = DeviceQrConfig(
          deviceId: 'Aile.Cihaz 2',
          storageMode: StorageMode.supabase,
          customServer: true,
          dbUrl: 'https://my-app.supabase.co',
          apiKey: key,
        );

        final encoded = DeviceQrConfigCodec.encode(config);
        expect(encoded.isSuccess, isTrue);

        final decoded = DeviceQrConfigCodec.decode(encoded.payload!);
        expect(decoded.isSuccess, isTrue);
        expect(decoded.config, equals(config));
      }
    });

    test('customServer: false ignores injected dbUrl and apiKey in raw JSON', () {
      final raw = jsonEncode({
        'app': 'brushai',
        'type': 'device_config',
        'v': 1,
        'deviceId': 'Cihaz1',
        'storageMode': 'supabase',
        'customServer': false,
        'dbUrl': 'http://evil.example.com',
        'apiKey': forbiddenSecretKey,
      });

      final decoded = DeviceQrConfigCodec.decode(raw);
      expect(decoded.isSuccess, isTrue);
      expect(decoded.config!.customServer, isFalse);
      expect(decoded.config!.dbUrl, isNull);
      expect(decoded.config!.apiKey, isNull);
    });
  });

  group('DeviceQrConfigCodec decode validation errors', () {
    test('payloadTooLarge when payload exceeds 2048 bytes', () {
      final oversized = 'a' * (DeviceQrConfigCodec.maxPayloadBytes + 1);
      final result = DeviceQrConfigCodec.decode(oversized);
      expect(result.isSuccess, isFalse);
      expect(result.error, DeviceQrDecodeError.payloadTooLarge);
    });

    test('invalidFormat for non-JSON, JSON array, and missing/wrong field types', () {
      expect(
        DeviceQrConfigCodec.decode('not a json string').error,
        DeviceQrDecodeError.invalidFormat,
      );
      expect(
        DeviceQrConfigCodec.decode('[1, 2, 3]').error,
        DeviceQrDecodeError.invalidFormat,
      );
      expect(
        DeviceQrConfigCodec.decode(jsonEncode({
          'app': 'brushai',
          'type': 'device_config',
          'v': '1',
          'deviceId': 'Cihaz1',
          'storageMode': 'supabase',
          'customServer': false,
        })).error,
        DeviceQrDecodeError.invalidFormat,
      );
      expect(
        DeviceQrConfigCodec.decode(jsonEncode({
          'app': 'brushai',
          'type': 'device_config',
          'v': 1,
          'deviceId': 'Cihaz1',
          'storageMode': 'supabase',
          'customServer': 'false',
        })).error,
        DeviceQrDecodeError.invalidFormat,
      );
    });

    test('notBrushAiQr for URL QR and wrong app or type', () {
      expect(
        DeviceQrConfigCodec.decode('https://example.com').error,
        DeviceQrDecodeError.notBrushAiQr,
      );
      expect(
        DeviceQrConfigCodec.decode(jsonEncode({
          'app': 'other_app',
          'type': 'device_config',
          'v': 1,
          'deviceId': 'Cihaz1',
          'storageMode': 'supabase',
          'customServer': false,
        })).error,
        DeviceQrDecodeError.notBrushAiQr,
      );
      expect(
        DeviceQrConfigCodec.decode(jsonEncode({
          'app': 'brushai',
          'type': 'other_type',
          'v': 1,
          'deviceId': 'Cihaz1',
          'storageMode': 'supabase',
          'customServer': false,
        })).error,
        DeviceQrDecodeError.notBrushAiQr,
      );
    });

    test('unsupportedVersion for v: 2 and v: 0', () {
      for (final version in [0, 2, 99]) {
        final raw = jsonEncode({
          'app': 'brushai',
          'type': 'device_config',
          'v': version,
          'deviceId': 'Cihaz1',
          'storageMode': 'supabase',
          'customServer': false,
        });
        expect(
          DeviceQrConfigCodec.decode(raw).error,
          DeviceQrDecodeError.unsupportedVersion,
        );
      }
    });

    test('invalidDeviceId for empty, >64 chars, path traversal, and control chars', () {
      final invalidIds = [
        '',
        '   ',
        'a' * 65,
        '../etc/passwd',
        'foo..bar',
        'Cihaz\n1',
        'Cihaz/1',
      ];

      for (final id in invalidIds) {
        expect(
          DeviceQrConfigCodec.validateDeviceId(id),
          DeviceQrDecodeError.invalidDeviceId,
          reason: 'Expected invalidDeviceId for "$id"',
        );
        final raw = jsonEncode({
          'app': 'brushai',
          'type': 'device_config',
          'v': 1,
          'deviceId': id,
          'storageMode': 'supabase',
          'customServer': false,
        });
        expect(
          DeviceQrConfigCodec.decode(raw).error,
          DeviceQrDecodeError.invalidDeviceId,
        );
      }
    });

    test('invalidStorageMode for unsupported mode', () {
      final raw = jsonEncode({
        'app': 'brushai',
        'type': 'device_config',
        'v': 1,
        'deviceId': 'Cihaz1',
        'storageMode': 'cloud',
        'customServer': false,
      });
      expect(
        DeviceQrConfigCodec.decode(raw).error,
        DeviceQrDecodeError.invalidStorageMode,
      );
    });

    test('server URL validation: insecureUrl, invalidServerUrl, blockedHost', () {
      expect(
        DeviceQrConfigCodec.validateServerUrl('http://abcd.supabase.co'),
        DeviceQrDecodeError.insecureUrl,
      );
      expect(
        DeviceQrConfigCodec.validateServerUrl('https://abcd.supabase.co?foo=bar'),
        DeviceQrDecodeError.invalidServerUrl,
      );
      expect(
        DeviceQrConfigCodec.validateServerUrl('https://user:pass@abcd.supabase.co'),
        DeviceQrDecodeError.invalidServerUrl,
      );
      expect(
        DeviceQrConfigCodec.validateServerUrl('https://abcd.supabase.co#section'),
        DeviceQrDecodeError.invalidServerUrl,
      );
      expect(
        DeviceQrConfigCodec.validateServerUrl('ftp://abcd.supabase.co'),
        DeviceQrDecodeError.invalidServerUrl,
      );

      final blockedUrls = [
        'https://localhost',
        'https://127.0.0.1',
        'https://127.255.0.1',
        'https://0.0.0.0',
        'https://169.254.169.254',
        'https://[::1]',
        'https://[fc00::1]',
        'https://[fd12:3456::1]',
        'https://[fe80::1]',
      ];

      for (final url in blockedUrls) {
        expect(
          DeviceQrConfigCodec.validateServerUrl(url),
          DeviceQrDecodeError.blockedHost,
          reason: 'Expected blockedHost for $url',
        );
      }

      // Debug localhost override
      expect(
        DeviceQrConfigCodec.validateServerUrl(
          'http://localhost:54321',
          allowDebugHttpLocalhost: true,
        ),
        isNull,
      );
      expect(
        DeviceQrConfigCodec.validateServerUrl(
          'http://127.0.0.1:54321',
          allowDebugHttpLocalhost: true,
        ),
        isNull,
      );
    });

    test('forbiddenSecretKey rejected on BOTH encode and decode', () {
      final forbiddenKeys = [
        forbiddenSecretKey,
        serviceRoleJwt,
        supabaseAdminJwt,
      ];

      for (final secret in forbiddenKeys) {
        expect(
          DeviceQrConfigCodec.validateApiKey(secret),
          DeviceQrDecodeError.forbiddenSecretKey,
        );

        final config = DeviceQrConfig(
          deviceId: 'Cihaz1',
          storageMode: StorageMode.supabase,
          customServer: true,
          dbUrl: 'https://myproj.supabase.co',
          apiKey: secret,
        );
        final encodeResult = DeviceQrConfigCodec.encode(config);
        expect(encodeResult.isSuccess, isFalse);
        expect(encodeResult.error, DeviceQrDecodeError.forbiddenSecretKey);

        final raw = jsonEncode({
          'app': 'brushai',
          'type': 'device_config',
          'v': 1,
          'deviceId': 'Cihaz1',
          'storageMode': 'supabase',
          'customServer': true,
          'dbUrl': 'https://myproj.supabase.co',
          'apiKey': secret,
        });
        final decodeResult = DeviceQrConfigCodec.decode(raw);
        expect(decodeResult.isSuccess, isFalse);
        expect(decodeResult.error, DeviceQrDecodeError.forbiddenSecretKey);
      }
    });

    test('valid sb_publishable_ and anon JWT accepted', () {
      expect(DeviceQrConfigCodec.validateApiKey(validPublishableKey), isNull);
      expect(DeviceQrConfigCodec.validateApiKey(validAnonJwt), isNull);
    });

    test('invalidApiKey for too short, whitespace, or control chars', () {
      expect(
        DeviceQrConfigCodec.validateApiKey('short_key'),
        DeviceQrDecodeError.invalidApiKey,
      );
      expect(
        DeviceQrConfigCodec.validateApiKey('sb_publishable_with space_123456'),
        DeviceQrDecodeError.invalidApiKey,
      );
      expect(
        DeviceQrConfigCodec.validateApiKey('sb_publishable_with\nnewline12345'),
        DeviceQrDecodeError.invalidApiKey,
      );
    });
  });

  group('DeviceQrConfigCodec.isCustomServer', () {
    const defaultUrl = 'https://default.supabase.co';
    const defaultKey = 'sb_publishable_default_key_1234567890';

    test('returns false when both match defaults or are empty', () {
      expect(
        DeviceQrConfigCodec.isCustomServer(
          dbUrl: defaultUrl,
          apiKey: defaultKey,
          defaultUrl: defaultUrl,
          defaultApiKey: defaultKey,
        ),
        isFalse,
      );
      expect(
        DeviceQrConfigCodec.isCustomServer(
          dbUrl: '  $defaultUrl  ',
          apiKey: '  $defaultKey  ',
          defaultUrl: defaultUrl,
          defaultApiKey: defaultKey,
        ),
        isFalse,
      );
      expect(
        DeviceQrConfigCodec.isCustomServer(
          dbUrl: '',
          apiKey: '',
          defaultUrl: defaultUrl,
          defaultApiKey: defaultKey,
        ),
        isFalse,
      );
    });

    test('returns true when url or apiKey is non-empty and differs from default', () {
      expect(
        DeviceQrConfigCodec.isCustomServer(
          dbUrl: 'https://other.supabase.co',
          apiKey: defaultKey,
          defaultUrl: defaultUrl,
          defaultApiKey: defaultKey,
        ),
        isTrue,
      );
      expect(
        DeviceQrConfigCodec.isCustomServer(
          dbUrl: defaultUrl,
          apiKey: validPublishableKey,
          defaultUrl: defaultUrl,
          defaultApiKey: defaultKey,
        ),
        isTrue,
      );
    });
  });

  group('DeviceQrConfigCodec account credentials', () {
    test('hasCredentials, equality, and hashCode reflect account credentials', () {
      const withCreds = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.supabase,
        customServer: false,
        accountEmail: 'user@example.com',
        accountPassword: 'password123',
      );
      const sameCreds = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.supabase,
        customServer: false,
        accountEmail: 'user@example.com',
        accountPassword: 'password123',
      );
      const diffPassword = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.supabase,
        customServer: false,
        accountEmail: 'user@example.com',
        accountPassword: 'otherpassword',
      );
      const noCreds = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.supabase,
        customServer: false,
      );

      expect(withCreds.hasCredentials, isTrue);
      expect(noCreds.hasCredentials, isFalse);
      expect(withCreds, equals(sameCreds));
      expect(withCreds.hashCode, equals(sameCreds.hashCode));
      expect(withCreds, isNot(equals(diffPassword)));
      expect(withCreds, isNot(equals(noCreds)));
    });

    test('round-trips credentials with normalized email and trimmed password', () {
      const config = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.supabase,
        customServer: false,
        accountEmail: '  Test.User@Example.COM  ',
        accountPassword: '  SecretPass123  ',
      );

      final encoded = DeviceQrConfigCodec.encode(config);
      expect(encoded.isSuccess, isTrue);

      final rawMap = jsonDecode(encoded.payload!) as Map<String, dynamic>;
      expect(rawMap['email'], 'test.user@example.com');
      expect(rawMap['password'], 'SecretPass123');

      final decoded = DeviceQrConfigCodec.decode(encoded.payload!);
      expect(decoded.isSuccess, isTrue);
      expect(decoded.config!.hasCredentials, isTrue);
      expect(decoded.config!.accountEmail, 'test.user@example.com');
      expect(decoded.config!.accountPassword, 'SecretPass123');
    });

    test('omits email and password keys completely when absent', () {
      const config = DeviceQrConfig(
        deviceId: 'Cihaz1',
        storageMode: StorageMode.supabase,
        customServer: false,
      );

      final encoded = DeviceQrConfigCodec.encode(config);
      expect(encoded.isSuccess, isTrue);

      final rawMap = jsonDecode(encoded.payload!) as Map<String, dynamic>;
      expect(rawMap.containsKey('email'), isFalse);
      expect(rawMap.containsKey('password'), isFalse);

      final decoded = DeviceQrConfigCodec.decode(encoded.payload!);
      expect(decoded.isSuccess, isTrue);
      expect(decoded.config!.hasCredentials, isFalse);
      expect(decoded.config!.accountEmail, isNull);
      expect(decoded.config!.accountPassword, isNull);
    });

    test('rejects half-filled, invalid email, short password, and control chars', () {
      final invalidCases = <(String?, String?)>[
        ('user@example.com', null),
        ('user@example.com', ''),
        (null, 'password123'),
        ('', 'password123'),
        ('not-an-email', 'password123'),
        ('user name@example.com', 'password123'),
        ('a@', 'password123'),
        ('${'a' * 120}@example.com', 'password123'),
        ('user@example.com', 'short77'),
        ('user@example.com', 'p' * 129),
        ('user@example.com', 'pass\nword123'),
        ('user\n@example.com', 'password123'),
      ];

      for (final (email, password) in invalidCases) {
        expect(
          DeviceQrConfigCodec.validateCredentials(
            email: email,
            password: password,
          ),
          DeviceQrDecodeError.invalidCredentials,
          reason: 'Expected invalidCredentials for ($email, $password)',
        );

        final encodeRes = DeviceQrConfigCodec.encode(
          DeviceQrConfig(
            deviceId: 'Cihaz1',
            storageMode: StorageMode.supabase,
            customServer: false,
            accountEmail: email,
            accountPassword: password,
          ),
        );
        expect(encodeRes.isSuccess, isFalse);
        expect(encodeRes.error, DeviceQrDecodeError.invalidCredentials);

        final rawMap = <String, dynamic>{
          'app': 'brushai',
          'type': 'device_config',
          'v': 1,
          'deviceId': 'Cihaz1',
          'storageMode': 'supabase',
          'customServer': false,
        };
        if (email != null) rawMap['email'] = email;
        if (password != null) rawMap['password'] = password;

        final decodeRes = DeviceQrConfigCodec.decode(jsonEncode(rawMap));
        expect(decodeRes.isSuccess, isFalse);
        expect(decodeRes.error, DeviceQrDecodeError.invalidCredentials);
      }
    });

    test('rejects non-string email or password types on decode', () {
      final raw = jsonEncode({
        'app': 'brushai',
        'type': 'device_config',
        'v': 1,
        'deviceId': 'Cihaz1',
        'storageMode': 'supabase',
        'customServer': false,
        'email': 12345,
        'password': 'password123',
      });

      final decodeRes = DeviceQrConfigCodec.decode(raw);
      expect(decodeRes.isSuccess, isFalse);
      expect(decodeRes.error, DeviceQrDecodeError.invalidCredentials);
    });
  });
}
