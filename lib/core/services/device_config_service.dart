import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/supabase_constants.dart';

enum StorageMode {
  supabase,
  local,
}

enum BrushingTimerStyle {
  digital,
  hourglass,
}

class DeviceConfigService {
  static const String _keyDeviceId = 'device_id';
  static const String _keyDbUrl = 'custom_supabase_url';
  static const String _keyApiKey = 'custom_supabase_anon_key';
  static const String _keyKvkkConsent = 'kvkk_consent_given';
  static const String _keyKvkkConsentDate = 'kvkk_consent_date';
  static const String _keyStorageMode = 'storage_mode_v1';
  static const String _keyStorageModeSelected = 'storage_mode_selected_v1';
  static const String _keyOnboardingCompleted = 'onboarding_completed_v1';
  static const String _keyCloudConnectionVerified = 'cloud_connection_verified_v1';
  static const String _keyLastSyncTime = 'last_supabase_sync_v1';
  static const String _keyRegisteredDevices = 'registered_devices_v1';
  static const String _keyRegisteredDeviceEmails = 'registered_device_emails_v1';
  static const String _keyChildLockEnabled = 'child_lock_enabled_v1';
  static const String _keyChildLockPin = 'child_lock_pin_v1';
  static const String _keyBackgroundRunEnabled = 'background_run_enabled_v1';

  /// Arka planda çalışma tercihinin canlı bildirimcisi.
  static final ValueNotifier<bool> backgroundRunEnabledNotifier =
      ValueNotifier<bool>(true);

  static const int minBrushCount = 1;
  static const int maxBrushCount = 12;
  static const int defaultBrushCount = 5;

  /// Varsayılan Cihaz ID değeri
  static String get defaultDeviceId => dotenv.env['DEVICE_ID'] ?? 'Cihaz1';

  /// Kayıtlı Cihaz ID'sini döndürür. Yoksa varsayılan olarak 'Cihaz1' döner.
  static Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyDeviceId);
    if (saved != null && saved.trim().isNotEmpty) {
      return saved.trim();
    }
    return defaultDeviceId;
  }

  /// Kayıtlı veritabanı URL'sini döndürür. Yoksa .env'deki varsayılanı döner.
  static Future<String> getDbUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyDbUrl);
    if (saved != null && saved.trim().isNotEmpty) {
      return saved.trim();
    }
    return SupabaseConstants.url;
  }

  /// Kayıtlı API Key'i döndürür. Yoksa .env'deki varsayılanı döner.
  static Future<String> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyApiKey);
    if (saved != null && saved.trim().isNotEmpty) {
      return saved.trim();
    }
    return SupabaseConstants.anonKey;
  }

  /// Cihaz ID, URL ve API Key'i SharedPreferences'a kaydeder.
  static Future<void> saveConfig({
    required String deviceId,
    required String dbUrl,
    required String apiKey,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDeviceId, deviceId.trim());
    await prefs.setString(_keyDbUrl, dbUrl.trim());
    await prefs.setString(_keyApiKey, apiKey.trim());
    await prefs.setBool(_keyCloudConnectionVerified, true);
  }

  /// Yalnızca Cihaz ID'sini SharedPreferences'a kaydeder.
  static Future<void> saveDeviceId(String deviceId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDeviceId, deviceId.trim());
  }

  /// Alias for saveDeviceId - used by supabase_service.dart
  static Future<void> setDeviceId(String deviceId) async {
    return saveDeviceId(deviceId);
  }

  /// Gelişmiş Bağlantı Ayarları'nın "Kaydet ve Bağlan" ile doğrulanıp kaydedilip kaydedilmediğini döndürür.
  static Future<bool> hasVerifiedCloudConnection() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_keyCloudConnectionVerified) == true) return true;
    // Daha önce özel URL kaydedilmişse doğrulanmış kabul et
    final savedUrl = prefs.getString(_keyDbUrl);
    return savedUrl != null && savedUrl.trim().isNotEmpty;
  }

  /// Gelişmiş Bağlantı Ayarları doğrulama durumunu kaydeder.
  static Future<void> setVerifiedCloudConnection(bool verified) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyCloudConnectionVerified, verified);
  }

  /// Özel bir konfigürasyon girilip girilmediğini kontrol eder.
  static Future<bool> hasCustomConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_keyDbUrl) || prefs.containsKey(_keyDeviceId);
  }

  static String _keyBrushCount(String deviceId) => 'brush_count_${deviceId.trim()}';

  /// Belirtilen cihaz için kullanıcı tarafından seçilen fırça sayısını döndürür (varsayılan: 5).
  static Future<int> getBrushCount(String deviceId) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_keyBrushCount(deviceId));
    if (saved == null) return defaultBrushCount;
    return saved.clamp(minBrushCount, maxBrushCount);
  }

  /// Belirtilen cihaz için fırça sayısını (1-12 aralığında) kaydeder.
  static Future<void> setBrushCount(String deviceId, int count) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _keyBrushCount(deviceId),
      count.clamp(minBrushCount, maxBrushCount),
    );
  }

  /// Kalıcı olarak silinen bir fırçaya ait yerel tercihleri temizler.
  static Future<void> clearBrushPreferences(
    String deviceId,
    String fircaId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await setBrushActiveStatus(deviceId, fircaId, true);
    await prefs.remove(_keyBrushRole(deviceId, fircaId));
    await prefs.remove(_keyBrushShowMascot(deviceId, fircaId));
    await prefs.remove(_keyBrushTimerStyle(deviceId, fircaId));
  }

  static String _keyBrushTimerStyle(String deviceId, String fircaId) =>
      'brush_timer_style_${deviceId.trim()}_${fircaId.trim()}';

  /// Belirtilen cihaz ve fırça için fırçalama sayacı stilini döndürür.
  /// Kullanıcı daha önce elle bir seçim yaptıysa o tercih kullanılır;
  /// yapılmadıysa rolü 'cocuk' olan profillerde varsayılan 2 LED Kum Saati,
  /// diğer profillerde Dijital Saat döner.
  static Future<BrushingTimerStyle> getBrushTimerStyle(
    String deviceId,
    String fircaId, {
    String? role,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyBrushTimerStyle(deviceId, fircaId));
    if (raw == 'hourglass') return BrushingTimerStyle.hourglass;
    if (raw == 'digital') return BrushingTimerStyle.digital;

    final effectiveRole = (role != null && role.trim().isNotEmpty)
        ? role.trim().toLowerCase()
        : (await getBrushRole(deviceId, fircaId))?.toLowerCase();
    if (effectiveRole == 'cocuk') {
      return BrushingTimerStyle.hourglass;
    }
    return BrushingTimerStyle.digital;
  }

  /// Belirtilen cihaz ve fırça için fırçalama sayacı stilini kaydeder.
  static Future<void> setBrushTimerStyle(
    String deviceId,
    String fircaId,
    BrushingTimerStyle style,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyBrushTimerStyle(deviceId, fircaId),
      style == BrushingTimerStyle.hourglass ? 'hourglass' : 'digital',
    );
  }

  static String _keyInactiveBrushes(String deviceId) => 'inactive_brushes_${deviceId.trim()}';

  /// Belirtilen cihaz için pasif yapılan fırça ID'lerini döndürür
  static Future<Set<String>> getInactiveBrushIds(String deviceId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyInactiveBrushes(deviceId)) ?? [];
    return list.toSet();
  }

  /// Belirtilen cihaz için fırçanın aktif/pasif durumunu kaydeder
  static Future<void> setBrushActiveStatus(String deviceId, String fircaId, bool isActive) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _keyInactiveBrushes(deviceId);
    final current = (prefs.getStringList(key) ?? []).toSet();
    if (isActive) {
      current.remove(fircaId.trim());
    } else {
      current.add(fircaId.trim());
    }
    await prefs.setStringList(key, current.toList());
  }

  /// Tüm fırçaların aktif/pasif durum haritasını döndürür
  static Future<Map<String, bool>> getBrushesActiveMap(String deviceId, List<String> fircaIds) async {
    final inactive = await getInactiveBrushIds(deviceId);
    final result = <String, bool>{};
    for (final id in fircaIds) {
      result[id] = !inactive.contains(id);
    }
    return result;
  }

  static String _keyBrushRole(String deviceId, String fircaId) =>
      'brush_role_${deviceId.trim()}_${fircaId.trim()}';

  /// Belirtilen cihaz ve fırça için yerel rol önbelleğini döndürür ('ebeveyn' | 'cocuk' | null)
  static Future<String?> getBrushRole(String deviceId, String fircaId) async {
    final prefs = await SharedPreferences.getInstance();
    final val = prefs.getString(_keyBrushRole(deviceId, fircaId));
    if (val == null || val.trim().isEmpty) return null;
    return val.trim();
  }

  /// Belirtilen cihaz ve fırça için yerel rol önbelleğini günceller
  static Future<void> setBrushRole(
    String deviceId,
    String fircaId,
    String? role,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _keyBrushRole(deviceId, fircaId);
    if (role == null || role.trim().isEmpty) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, role.trim());
    }
  }

  static String _keyBrushShowMascot(String deviceId, String fircaId) =>
      'brush_show_mascot_${deviceId.trim()}_${fircaId.trim()}';

  /// Belirtilen cihaz ve fırça için yerel maskot görünürlük tercihini döndürür
  static Future<bool?> getBrushShowMascot(
    String deviceId,
    String fircaId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _keyBrushShowMascot(deviceId, fircaId);
    if (!prefs.containsKey(key)) return null;
    return prefs.getBool(key);
  }

  /// Belirtilen cihaz ve fırça için yerel maskot görünürlük tercihini kaydeder
  static Future<void> setBrushShowMascot(
    String deviceId,
    String fircaId,
    bool showMascot,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBrushShowMascot(deviceId, fircaId), showMascot);
  }

  /// KVKK onayı verilip verilmediğini kontrol eder
  static Future<bool> getKvkkConsent() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyKvkkConsent) ?? false;
  }

  /// KVKK onay durumunu kaydeder
  static Future<void> setKvkkConsent(bool given) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyKvkkConsent, given);
    if (given) {
      await prefs.setString(_keyKvkkConsentDate, DateTime.now().toIso8601String());
    } else {
      await prefs.remove(_keyKvkkConsentDate);
    }
  }

  /// KVKK onay tarihini döndürür
  static Future<DateTime?> getKvkkConsentDate() async {
    final prefs = await SharedPreferences.getInstance();
    final dateStr = prefs.getString(_keyKvkkConsentDate);
    if (dateStr != null && dateStr.isNotEmpty) {
      return DateTime.tryParse(dateStr);
    }
    return null;
  }

  /// KVKK onayı verilmiş mi kontrol eder (kolay erişim için)
  static Future<bool> hasKvkkConsent() async {
    return await getKvkkConsent();
  }

  /// Seçili veri depolama modunu döndürür (varsayılan: Supabase bulut).
  static Future<StorageMode> getStorageMode() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyStorageMode);
    if (raw == 'local') return StorageMode.local;
    return StorageMode.supabase;
  }

  /// Kullanıcının ilk açılışta (veya ayarlardan) depolama modu seçip seçmediğini döndürür.
  static Future<bool> hasSelectedStorageMode() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_keyStorageModeSelected) == true) return true;
    // Daha önce mod kaydedilmişse (mevcut kurulumlar) seçilmiş kabul et
    return prefs.containsKey(_keyStorageMode);
  }

  /// İlk açılış karşılama ve izin ekranlarının tamamlanıp tamamlanmadığını döndürür.
  static Future<bool> hasCompletedOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOnboardingCompleted) ?? false;
  }

  /// İlk açılış karşılama ekranlarının tamamlandığını kaydeder.
  static Future<void> setOnboardingCompleted(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingCompleted, completed);
  }

  /// Veri depolama modunu kaydeder (`local` veya `supabase`) ve seçildi olarak işaretler.
  static Future<void> setStorageMode(StorageMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyStorageMode,
      mode == StorageMode.local ? 'local' : 'supabase',
    );
    await prefs.setBool(_keyStorageModeSelected, true);
  }

  /// Yerel modun aktif olup olmadığını döndürür.
  static Future<bool> isLocalMode() async {
    return (await getStorageMode()) == StorageMode.local;
  }

  /// Son başarılı Supabase senkronizasyon zamanını döndürür.
  static Future<DateTime?> getLastSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyLastSyncTime);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  /// Son başarılı Supabase senkronizasyon zamanını kaydeder.
  static Future<void> setLastSyncTime(DateTime time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLastSyncTime, time.toIso8601String());
  }

  /// Yerel olarak kayıtlı cihaz ID ve 8 haneli parola haritasını döndürür.
  static Future<Map<String, String>> getRegisteredDevices() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyRegisteredDevices);
    if (raw == null || raw.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map(
          (key, value) => MapEntry(key.toString().trim(), value.toString().trim()),
        );
      }
    } catch (_) {}
    return {};
  }

  /// Yeni veya doğrulanmış cihaz ID, 8 haneli parola ve isteğe bağlı e-posta bilgisini yerel önbelleğe kaydeder.
  static Future<void> saveRegisteredDevice(
    String deviceId,
    String password, {
    String? email,
  }) async {
    final cleanId = deviceId.trim();
    final cleanPass = password.trim();
    if (cleanId.isEmpty || cleanPass.length != 8) return;
    final devices = await getRegisteredDevices();
    devices[cleanId] = cleanPass;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyRegisteredDevices, jsonEncode(devices));

    if (email != null && email.trim().isNotEmpty) {
      final emails = await getRegisteredDeviceEmails();
      emails[cleanId] = email.trim().toLowerCase();
      await prefs.setString(_keyRegisteredDeviceEmails, jsonEncode(emails));
    }
  }

  /// Yerel olarak kayıtlı cihaz ID ve e-posta haritasını döndürür.
  static Future<Map<String, String>> getRegisteredDeviceEmails() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyRegisteredDeviceEmails);
    if (raw == null || raw.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map(
          (key, value) => MapEntry(key.toString().trim(), value.toString().trim()),
        );
      }
    } catch (_) {}
    return {};
  }

  /// Verilen cihaz ID'nin yerel önbellekte kayıtlı e-posta adresini döndürür.
  static Future<String?> getDeviceEmail(String deviceId) async {
    final emails = await getRegisteredDeviceEmails();
    return emails[deviceId.trim()];
  }

  /// Verilen cihaz ID'nin yerel önbellekte kayıtlı parolasını döndürür.
  static Future<String?> getDevicePassword(String deviceId) async {
    final devices = await getRegisteredDevices();
    return devices[deviceId.trim()];
  }

  /// Yerel önbellekteki kayıtlı cihaz ve e-posta eşleşmesini kaldırır (hesap silme sonrası).
  static Future<void> removeRegisteredDevice(String deviceId) async {
    final cleanId = deviceId.trim();
    if (cleanId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();

    final devices = await getRegisteredDevices();
    if (devices.remove(cleanId) != null) {
      await prefs.setString(_keyRegisteredDevices, jsonEncode(devices));
    }

    final emails = await getRegisteredDeviceEmails();
    if (emails.remove(cleanId) != null) {
      await prefs.setString(_keyRegisteredDeviceEmails, jsonEncode(emails));
    }
  }

  /// Verilen cihaz ID'nin yerel önbellekte kayıtlı olup olmadığını döndürür.
  static Future<bool> hasRegisteredDevice(String deviceId) async {
    final devices = await getRegisteredDevices();
    return devices.containsKey(deviceId.trim());
  }

  /// Verilen e-posta adresinin yerel önbellekte herhangi bir cihaz için kayıtlı olup olmadığını döndürür.
  static Future<bool> hasRegisteredEmail(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) return false;
    final emails = await getRegisteredDeviceEmails();
    return emails.values.any((e) => e.trim().toLowerCase() == cleanEmail);
  }

  /// Çocuk kilidinin açık olup olmadığını döndürür (varsayılan: false).
  static Future<bool> isChildLockEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyChildLockEnabled) ?? false;
  }

  /// Çocuk kilidini açar veya kapatır.
  static Future<void> setChildLockEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyChildLockEnabled, enabled);
  }

  /// Kayıtlı çocuk kilidi şifresini döndürür (yoksa null).
  static Future<String?> getChildLockPin() async {
    final prefs = await SharedPreferences.getInstance();
    final pin = prefs.getString(_keyChildLockPin)?.trim();
    if (pin == null || pin.isEmpty) return null;
    return pin;
  }

  /// Çocuk kilidi şifresini kaydeder.
  static Future<void> setChildLockPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyChildLockPin, pin.trim());
  }

  /// Girilen şifrenin kayıtlı çocuk kilidi şifresiyle eşleşip eşleşmediğini kontrol eder.
  static Future<bool> verifyChildLockPin(String input) async {
    final saved = await getChildLockPin();
    if (saved == null) return false;
    return saved == input.trim();
  }

  /// Uygulamanın arka planda çalışmaya devam etmesi tercihini döndürür (varsayılan: true).
  static Future<bool> isBackgroundRunEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_keyBackgroundRunEnabled) ?? true;
    if (backgroundRunEnabledNotifier.value != enabled) {
      backgroundRunEnabledNotifier.value = enabled;
    }
    return enabled;
  }

  /// Uygulamanın arka planda çalışma tercihini kaydeder.
  static Future<void> setBackgroundRunEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBackgroundRunEnabled, enabled);
    if (backgroundRunEnabledNotifier.value != enabled) {
      backgroundRunEnabledNotifier.value = enabled;
    }
  }
}
