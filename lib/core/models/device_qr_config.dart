import 'package:flutter/foundation.dart';

import '../services/device_config_service.dart';

@immutable
class DeviceQrConfig {
  final String deviceId;
  final StorageMode storageMode;
  final bool customServer;
  final String? dbUrl;
  final String? apiKey;
  final String? accountEmail;
  final String? accountPassword;

  const DeviceQrConfig({
    required this.deviceId,
    required this.storageMode,
    required this.customServer,
    this.dbUrl,
    this.apiKey,
    this.accountEmail,
    this.accountPassword,
  });

  bool get hasCredentials =>
      (accountEmail?.trim().isNotEmpty ?? false) &&
      (accountPassword?.trim().isNotEmpty ?? false);

  String? get host {
    final raw = dbUrl?.trim();
    if (raw == null || raw.isEmpty) return null;
    final parsed = Uri.tryParse(raw);
    if (parsed == null || parsed.host.isEmpty) return null;
    return parsed.host;
  }

  bool get isThirdPartyHost {
    if (!customServer) return false;
    final currentHost = host?.toLowerCase();
    if (currentHost == null || currentHost.isEmpty) return false;
    return !currentHost.endsWith('.supabase.co') &&
        !currentHost.endsWith('.supabase.in');
  }

  String? get maskedApiKey {
    final key = apiKey;
    if (key == null || key.isEmpty) return null;
    if (key.length <= 12) return '****';
    return '${key.substring(0, 8)}...${key.substring(key.length - 4)}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DeviceQrConfig &&
        other.deviceId == deviceId &&
        other.storageMode == storageMode &&
        other.customServer == customServer &&
        other.dbUrl == dbUrl &&
        other.apiKey == apiKey &&
        other.accountEmail == accountEmail &&
        other.accountPassword == accountPassword;
  }

  @override
  int get hashCode => Object.hash(
        deviceId,
        storageMode,
        customServer,
        dbUrl,
        apiKey,
        accountEmail,
        accountPassword,
      );
}
