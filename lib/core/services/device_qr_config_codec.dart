import 'dart:convert';

import '../constants/supabase_constants.dart';
import '../models/device_qr_config.dart';
import 'device_config_service.dart';

enum DeviceQrDecodeError {
  payloadTooLarge,
  invalidFormat,
  notBrushAiQr,
  unsupportedVersion,
  invalidDeviceId,
  invalidStorageMode,
  invalidServerUrl,
  insecureUrl,
  blockedHost,
  invalidApiKey,
  forbiddenSecretKey,
  invalidCredentials,
}

class DeviceQrDecodeResult {
  final DeviceQrConfig? config;
  final DeviceQrDecodeError? error;

  bool get isSuccess => config != null && error == null;

  const DeviceQrDecodeResult.success(DeviceQrConfig this.config) : error = null;

  const DeviceQrDecodeResult.failure(DeviceQrDecodeError this.error)
      : config = null;
}

class DeviceQrEncodeResult {
  final String? payload;
  final DeviceQrDecodeError? error;

  bool get isSuccess => payload != null && error == null;

  const DeviceQrEncodeResult.success(String this.payload) : error = null;

  const DeviceQrEncodeResult.failure(DeviceQrDecodeError this.error)
      : payload = null;
}

class DeviceQrConfigCodec {
  DeviceQrConfigCodec._();

  static const String appIdentifier = 'brushai';
  static const String payloadType = 'device_config';
  static const int currentVersion = 1;
  static const int maxPayloadBytes = 2048;

  static final RegExp _deviceIdRegex = RegExp(r'^[a-zA-Z0-9 _.-]+$');
  static final RegExp _apiKeyRegex = RegExp(r'^[\x21-\x7E]+$');

  static bool isCustomServer({
    required String dbUrl,
    required String apiKey,
    String? defaultUrl,
    String? defaultApiKey,
  }) {
    final cleanUrl = dbUrl.trim();
    final cleanKey = apiKey.trim();
    final cleanDefaultUrl = (defaultUrl ?? _safeDefaultUrl()).trim();
    final cleanDefaultKey = (defaultApiKey ?? _safeDefaultApiKey()).trim();

    final urlDiffers = cleanUrl.isNotEmpty && cleanUrl != cleanDefaultUrl;
    final keyDiffers = cleanKey.isNotEmpty && cleanKey != cleanDefaultKey;
    return urlDiffers || keyDiffers;
  }

  static DeviceQrDecodeError? validateDeviceId(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.length > 64) {
      return DeviceQrDecodeError.invalidDeviceId;
    }
    if (trimmed.contains('..') || !_deviceIdRegex.hasMatch(trimmed)) {
      return DeviceQrDecodeError.invalidDeviceId;
    }
    return null;
  }

  static DeviceQrDecodeError? validateServerUrl(
    String url, {
    bool allowDebugHttpLocalhost = false,
  }) {
    final trimmed = url.trim();
    if (trimmed.isEmpty || trimmed.length > 256) {
      return DeviceQrDecodeError.invalidServerUrl;
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.query.isNotEmpty ||
        uri.fragment.isNotEmpty) {
      return DeviceQrDecodeError.invalidServerUrl;
    }

    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();
    final isAllowedDebugLocalhost =
        allowDebugHttpLocalhost && _isLocalhost(host);

    if (scheme == 'http') {
      if (!isAllowedDebugLocalhost) {
        return DeviceQrDecodeError.insecureUrl;
      }
      return null;
    }

    if (scheme != 'https') {
      return DeviceQrDecodeError.invalidServerUrl;
    }

    if (!isAllowedDebugLocalhost && _isBlockedHost(host)) {
      return DeviceQrDecodeError.blockedHost;
    }

    return null;
  }

  static DeviceQrDecodeError? validateApiKey(String apiKey) {
    final trimmed = apiKey.trim();
    if (trimmed.length < 20 || trimmed.length > 1024) {
      return DeviceQrDecodeError.invalidApiKey;
    }
    if (!_apiKeyRegex.hasMatch(trimmed)) {
      return DeviceQrDecodeError.invalidApiKey;
    }
    if (trimmed.toLowerCase().startsWith('sb_secret_')) {
      return DeviceQrDecodeError.forbiddenSecretKey;
    }

    final parts = trimmed.split('.');
    if (parts.length == 3) {
      try {
        final normalized = base64Url.normalize(parts[1]);
        final decodedBytes = base64Url.decode(normalized);
        final payload = jsonDecode(utf8.decode(decodedBytes));
        if (payload is Map) {
          final role = payload['role']?.toString().toLowerCase();
          if (role == 'service_role' || role == 'supabase_admin') {
            return DeviceQrDecodeError.forbiddenSecretKey;
          }
        }
      } catch (_) {
        // Non-JWT or malformed JWT payload is handled as a regular key string.
      }
    }

    return null;
  }

  static DeviceQrDecodeError? validateCredentials({
    required String? email,
    required String? password,
  }) {
    final cleanEmail = email?.trim() ?? '';
    final cleanPassword = password?.trim() ?? '';

    if (cleanEmail.isEmpty && cleanPassword.isEmpty) {
      return null;
    }
    if (cleanEmail.isEmpty || cleanPassword.isEmpty) {
      return DeviceQrDecodeError.invalidCredentials;
    }

    if (cleanEmail.length < 3 ||
        cleanEmail.length > 128 ||
        !cleanEmail.contains('@') ||
        RegExp(r'\s').hasMatch(cleanEmail) ||
        cleanEmail.codeUnits.any((c) => c < 0x20 || c == 0x7F)) {
      return DeviceQrDecodeError.invalidCredentials;
    }

    if (cleanPassword.length < 8 ||
        cleanPassword.length > 128 ||
        cleanPassword.codeUnits.any((c) => c < 0x20 || c == 0x7F)) {
      return DeviceQrDecodeError.invalidCredentials;
    }

    return null;
  }

  static DeviceQrEncodeResult encode(
    DeviceQrConfig config, {
    bool allowDebugHttpLocalhost = false,
  }) {
    final deviceIdError = validateDeviceId(config.deviceId);
    if (deviceIdError != null) {
      return DeviceQrEncodeResult.failure(deviceIdError);
    }

    final credentialsError = validateCredentials(
      email: config.accountEmail,
      password: config.accountPassword,
    );
    if (credentialsError != null) {
      return DeviceQrEncodeResult.failure(credentialsError);
    }

    final map = <String, dynamic>{
      'app': appIdentifier,
      'type': payloadType,
      'v': currentVersion,
      'deviceId': config.deviceId.trim(),
      'storageMode':
          config.storageMode == StorageMode.local ? 'local' : 'supabase',
      'customServer': config.customServer,
    };

    if (config.customServer) {
      final dbUrl = config.dbUrl?.trim() ?? '';
      final urlError = validateServerUrl(
        dbUrl,
        allowDebugHttpLocalhost: allowDebugHttpLocalhost,
      );
      if (urlError != null) {
        return DeviceQrEncodeResult.failure(urlError);
      }

      final apiKey = config.apiKey?.trim() ?? '';
      final keyError = validateApiKey(apiKey);
      if (keyError != null) {
        return DeviceQrEncodeResult.failure(keyError);
      }

      map['dbUrl'] = dbUrl;
      map['apiKey'] = apiKey;
    }

    if (config.hasCredentials) {
      map['email'] = config.accountEmail!.trim().toLowerCase();
      map['password'] = config.accountPassword!.trim();
    }

    final encoded = jsonEncode(map);
    if (utf8.encode(encoded).length > maxPayloadBytes) {
      return const DeviceQrEncodeResult.failure(
        DeviceQrDecodeError.payloadTooLarge,
      );
    }

    return DeviceQrEncodeResult.success(encoded);
  }

  static DeviceQrDecodeResult decode(
    String raw, {
    bool allowDebugHttpLocalhost = false,
  }) {
    if (utf8.encode(raw).length > maxPayloadBytes) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.payloadTooLarge,
      );
    }

    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.invalidFormat,
      );
    }

    if (_looksLikeExternalQr(trimmed)) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.notBrushAiQr,
      );
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (_) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.invalidFormat,
      );
    }

    if (decoded is! Map<String, dynamic>) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.invalidFormat,
      );
    }

    if (decoded['app'] != appIdentifier || decoded['type'] != payloadType) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.notBrushAiQr,
      );
    }

    final version = decoded['v'];
    if (version is! int) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.invalidFormat,
      );
    }
    if (version != currentVersion) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.unsupportedVersion,
      );
    }

    final rawDeviceId = decoded['deviceId'];
    if (rawDeviceId is! String) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.invalidFormat,
      );
    }
    final deviceIdError = validateDeviceId(rawDeviceId);
    if (deviceIdError != null) {
      return DeviceQrDecodeResult.failure(deviceIdError);
    }

    final rawStorageMode = decoded['storageMode'];
    if (rawStorageMode is! String) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.invalidFormat,
      );
    }
    final StorageMode storageMode;
    if (rawStorageMode == 'supabase') {
      storageMode = StorageMode.supabase;
    } else if (rawStorageMode == 'local') {
      storageMode = StorageMode.local;
    } else {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.invalidStorageMode,
      );
    }

    final customServer = decoded['customServer'];
    if (customServer is! bool) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.invalidFormat,
      );
    }

    String? accountEmail;
    String? accountPassword;
    if (decoded.containsKey('email') || decoded.containsKey('password')) {
      final rawEmail = decoded['email'];
      final rawPassword = decoded['password'];
      if (rawEmail is! String || rawPassword is! String) {
        return const DeviceQrDecodeResult.failure(
          DeviceQrDecodeError.invalidCredentials,
        );
      }
      final credentialsError = validateCredentials(
        email: rawEmail,
        password: rawPassword,
      );
      if (credentialsError != null) {
        return DeviceQrDecodeResult.failure(credentialsError);
      }
      accountEmail = rawEmail.trim().toLowerCase();
      accountPassword = rawPassword.trim();
    }

    if (!customServer) {
      return DeviceQrDecodeResult.success(
        DeviceQrConfig(
          deviceId: rawDeviceId.trim(),
          storageMode: storageMode,
          customServer: false,
          accountEmail: accountEmail,
          accountPassword: accountPassword,
        ),
      );
    }

    final rawDbUrl = decoded['dbUrl'];
    if (rawDbUrl is! String) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.invalidServerUrl,
      );
    }
    final urlError = validateServerUrl(
      rawDbUrl,
      allowDebugHttpLocalhost: allowDebugHttpLocalhost,
    );
    if (urlError != null) {
      return DeviceQrDecodeResult.failure(urlError);
    }

    final rawApiKey = decoded['apiKey'];
    if (rawApiKey is! String) {
      return const DeviceQrDecodeResult.failure(
        DeviceQrDecodeError.invalidApiKey,
      );
    }
    final keyError = validateApiKey(rawApiKey);
    if (keyError != null) {
      return DeviceQrDecodeResult.failure(keyError);
    }

    return DeviceQrDecodeResult.success(
      DeviceQrConfig(
        deviceId: rawDeviceId.trim(),
        storageMode: storageMode,
        customServer: true,
        dbUrl: rawDbUrl.trim(),
        apiKey: rawApiKey.trim(),
        accountEmail: accountEmail,
        accountPassword: accountPassword,
      ),
    );
  }

  static String _safeDefaultUrl() {
    try {
      return SupabaseConstants.url;
    } catch (_) {
      return '';
    }
  }

  static String _safeDefaultApiKey() {
    try {
      return SupabaseConstants.anonKey;
    } catch (_) {
      return '';
    }
  }

  static bool _looksLikeExternalQr(String value) {
    final lower = value.toLowerCase();
    return lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('wifi:') ||
        lower.startsWith('mailto:') ||
        lower.startsWith('tel:') ||
        lower.startsWith('smsto:') ||
        lower.startsWith('begin:vcard');
  }

  static bool _isLocalhost(String host) {
    return host == 'localhost' || host == '127.0.0.1';
  }

  static bool _isBlockedHost(String host) {
    var normalized = host.trim().toLowerCase();
    if (normalized.startsWith('[') && normalized.endsWith(']')) {
      normalized = normalized.substring(1, normalized.length - 1);
    }

    if (normalized == 'localhost' || normalized.endsWith('.localhost')) {
      return true;
    }

    final ipv4 = _tryParseIPv4(normalized);
    if (ipv4 != null) {
      return _isBlockedIPv4(ipv4);
    }

    final ipv6 = _tryParseIPv6(normalized);
    if (ipv6 != null) {
      return _isBlockedIPv6(ipv6);
    }

    return false;
  }

  static List<int>? _tryParseIPv4(String host) {
    try {
      return Uri.parseIPv4Address(host);
    } on FormatException {
      return null;
    }
  }

  static List<int>? _tryParseIPv6(String host) {
    if (!host.contains(':')) return null;
    try {
      return Uri.parseIPv6Address(host);
    } on FormatException {
      return null;
    }
  }

  static bool _isBlockedIPv4(List<int> bytes) {
    if (bytes.length != 4) return false;
    // 0.0.0.0
    if (bytes[0] == 0 && bytes[1] == 0 && bytes[2] == 0 && bytes[3] == 0) {
      return true;
    }
    // 127.0.0.0/8
    if (bytes[0] == 127) {
      return true;
    }
    // 169.254.0.0/16
    if (bytes[0] == 169 && bytes[1] == 254) {
      return true;
    }
    return false;
  }

  static bool _isBlockedIPv6(List<int> bytes) {
    if (bytes.length != 16) return false;

    final isAllZeroPrefix15 = bytes.sublist(0, 15).every((b) => b == 0);
    // :: and ::1
    if (isAllZeroPrefix15 && (bytes[15] == 0 || bytes[15] == 1)) {
      return true;
    }

    // fc00::/7 (Unique local address)
    if ((bytes[0] & 0xfe) == 0xfc) {
      return true;
    }

    // fe80::/10 (Link-local address)
    if (bytes[0] == 0xfe && (bytes[1] & 0xc0) == 0x80) {
      return true;
    }

    // IPv4-mapped IPv6 (::ffff:0:0/96)
    final isIpv4Mapped = bytes.sublist(0, 10).every((b) => b == 0) &&
        bytes[10] == 0xff &&
        bytes[11] == 0xff;
    if (isIpv4Mapped) {
      return _isBlockedIPv4(bytes.sublist(12, 16));
    }

    return false;
  }
}
