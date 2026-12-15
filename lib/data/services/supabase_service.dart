import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/supabase_constants.dart';
import '../../core/services/device_config_service.dart';
import '../../core/services/local_database_service.dart';
import '../../core/utils/brushing_day_classifier.dart';
import '../models/brushing_record.dart';
import '../models/dental_appointment.dart';
import '../models/social_user.dart';
import '../models/toothbrush.dart';
import '../models/family_member_score.dart';

enum RemoteDeviceAuthStatus {
  verified,
  notRegistered,
  wrongPassword,
}

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  final LocalDatabaseService _localDb = LocalDatabaseService();

  SupabaseClient? _customClient;
  String? _currentDeviceId;
  bool _supabaseInitialized = false;
  String? _activeUrl;
  String? _activeKey;

  SupabaseClient get _client {
    if (_customClient != null) return _customClient!;
    return Supabase.instance.client;
  }

  SupabaseClient get remoteClient => _client;

  String? get currentUserId =>
      _supabaseInitialized ? _client.auth.currentUser?.id : null;

  String? get currentUserEmail =>
      _supabaseInitialized ? _client.auth.currentUser?.email : null;

  bool get isSignedIn => currentUserId != null;

  /// Şu an bağlı olunan Supabase sunucu host adını döndürür (bilgilendirme amaçlı).
  Future<String> getActiveSupabaseHost() async {
    final dbUrl = await DeviceConfigService.getDbUrl();
    final resolved = dbUrl.isNotEmpty ? dbUrl : SupabaseConstants.url;
    final host = Uri.tryParse(resolved)?.host;
    return (host != null && host.isNotEmpty) ? host : resolved;
  }

  /// Supabase istemcisini gerektiğinde (lazy) başlatır ve kayıtlı URL/API Key
  /// değiştiyse aktif istemciyi her zaman en güncel bağlantı bilgileriyle eşitler.
  Future<void> ensureInitialized() async {
    String dbUrl = '';
    String apiKey = '';
    try {
      dbUrl = await DeviceConfigService.getDbUrl();
      apiKey = await DeviceConfigService.getApiKey();
    } catch (e) {
      debugPrint('DeviceConfigService error during Supabase init: $e');
    }

    final resolvedUrl = dbUrl.isNotEmpty ? dbUrl : SupabaseConstants.url;
    final resolvedKey = apiKey.isNotEmpty ? apiKey : SupabaseConstants.anonKey;
    if (resolvedUrl.isEmpty || resolvedKey.isEmpty) {
      throw Exception('Supabase URL veya API anahtarı yapılandırılmamış.');
    }

    if (!_supabaseInitialized) {
      try {
        Supabase.instance.client;
        _supabaseInitialized = true;
      } catch (_) {
        await Supabase.initialize(
          url: resolvedUrl,
          publishableKey: resolvedKey,
        );
        _supabaseInitialized = true;
        _activeUrl = resolvedUrl;
        _activeKey = resolvedKey;
        return;
      }
    }

    // Kayıtlı URL/API anahtarı mevcut aktif istemciden farklıysa yeni istemciyle güncelle
    if (_activeUrl != resolvedUrl || _activeKey != resolvedKey) {
      _customClient = SupabaseClient(resolvedUrl, resolvedKey);
      _activeUrl = resolvedUrl;
      _activeKey = resolvedKey;
    }
  }

  Future<bool> _isLocalMode() => DeviceConfigService.isLocalMode();

  bool _isKvkkError(Object e) => e.toString().contains('KVKK');

  Future<String> getActiveDeviceId() => _getDeviceId();

  void updateClient(String url, String anonKey, {String? deviceId}) {
    _customClient = SupabaseClient(url, anonKey);
    _activeUrl = url;
    _activeKey = anonKey;
    if (deviceId != null) {
      _currentDeviceId = deviceId;
    }
  }

  void setDeviceId(String deviceId) {
    _currentDeviceId = deviceId;
  }

  void resetClient() {
    _customClient = null;
    _currentDeviceId = null;
  }

  Future<String> _getDeviceId() async {
    if (_currentDeviceId != null && _currentDeviceId!.trim().isNotEmpty) {
      return _currentDeviceId!.trim();
    }
    _currentDeviceId = await DeviceConfigService.getDeviceId();
    return _currentDeviceId!.trim();
  }

  /// KVKK onayı kontrolü - yazma işlemlerinden önce çağrılır
  /// Onay verilmediyse exception fırlatır
  Future<void> _checkKvkkConsent() async {
    final hasConsent = await DeviceConfigService.hasKvkkConsent();
    if (!hasConsent) {
      throw Exception('KVKK onayı verilmedi. Veri kaydetme işlemleri engellenmiştir.');
    }
  }

  Future<void> testConnection({String? url, String? anonKey, String? deviceId}) async {
    if (url == null || anonKey == null || url.isEmpty || anonKey.isEmpty) {
      await ensureInitialized();
    }
    final clientToTest = (url != null && anonKey != null && url.isNotEmpty && anonKey.isEmpty == false)
        ? SupabaseClient(url, anonKey)
        : _client;

    final targetDeviceId = deviceId ?? await _getDeviceId();

    var query = clientToTest.from('dis_fircalari').select();
    if (targetDeviceId.isNotEmpty) {
      query = query.eq('cihaz_id', targetDeviceId);
    }
    await query.limit(1);
  }

  /// Yeni bir Cihaz ID, 8 haneli parola ve e-posta kaydeder, varsayılan 5 fırçayı oluşturur.
  Future<void> registerDevice({
    required String deviceId,
    required String password,
    required String email,
    bool forceRemote = false,
  }) async {
    final cleanId = deviceId.trim();
    final cleanPass = password.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (cleanId.isEmpty) {
      throw Exception('Cihaz ID boş bırakılamaz.');
    }
    if (cleanPass.length != 8) {
      throw Exception('Cihaz parolası tam 8 haneli olmalıdır.');
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(cleanEmail)) {
      throw Exception('Lütfen geçerli bir e-posta adresi girin.');
    }

    if (!forceRemote && await _isLocalMode()) {
      if (await DeviceConfigService.hasRegisteredDevice(cleanId)) {
        throw Exception('Bu Cihaz ID zaten kayıtlı.');
      }
      if (await DeviceConfigService.hasRegisteredEmail(cleanEmail)) {
        throw Exception(
          'Bu e-posta adresi ile zaten bir cihaz kayıtlı. Her e-posta adresi için yalnızca bir cihaz kaydedilebilir.',
        );
      }
      await DeviceConfigService.saveRegisteredDevice(
        cleanId,
        cleanPass,
        email: cleanEmail,
      );
      await ensureDeviceToothbrushesExist(cleanId);
      return;
    }

    // Bulut modunda cihaz kaydı Supabase Auth (signUpWithEmail) üzerinden yapılır.
    // (public.cihazlar tablosunda `parola` kolonu kaldırıldı ve auth.uid() RLS aktif.)
    final res = await signUpWithEmail(
      email: cleanEmail,
      password: cleanPass,
      deviceId: cleanId,
    );

    await DeviceConfigService.saveRegisteredDevice(
      res.deviceId,
      cleanPass,
      email: cleanEmail,
    );
  }

  /// Local moddan buluta geçişte doğrudan Supabase `cihazlar` tablosunda
  /// Cihaz ID ve 8 haneli parolayı kontrol eder.
  Future<RemoteDeviceAuthStatus> checkRemoteDeviceCredentials({
    required String deviceId,
    required String password,
  }) async {
    final cleanId = deviceId.trim();
    final cleanPass = password.trim();

    if (cleanId.isEmpty) {
      throw Exception('Cihaz ID boş bırakılamaz.');
    }
    if (cleanPass.length != 8) {
      throw Exception('Cihaz parolası tam 8 haneli olmalıdır.');
    }

    try {
      await ensureInitialized();
      // Önce sunucu tarafı güvenli RPC'yi dene (parola sunucuda bcrypt ile doğrulanır, istemciye dönmez)
      try {
        final rpcResult = await _client.rpc(
          'verify_device_credentials',
          params: {'p_cihaz_id': cleanId, 'p_parola': cleanPass},
        );
        final statusStr = rpcResult?.toString() ?? '';
        if (statusStr == 'not_registered') {
          return RemoteDeviceAuthStatus.notRegistered;
        }
        if (statusStr == 'wrong_password') {
          return RemoteDeviceAuthStatus.wrongPassword;
        }
        if (statusStr == 'verified') {
          await DeviceConfigService.saveRegisteredDevice(cleanId, cleanPass);
          return RemoteDeviceAuthStatus.verified;
        }
      } on PostgrestException catch (rpcErr) {
        // RPC henüz DB'ye kurulmadıysa (42883 / PGRST202) geriye uyumlu doğrulamaya düş
        if (rpcErr.code != '42883' && rpcErr.code != 'PGRST202') {
          rethrow;
        }
      }

      final row = await _client
          .from('cihazlar')
          .select('cihaz_id, parola, email')
          .eq('cihaz_id', cleanId)
          .maybeSingle();

      if (row == null) {
        return RemoteDeviceAuthStatus.notRegistered;
      }

      final remotePass = row['parola']?.toString().trim() ?? '';
      if (remotePass != cleanPass) {
        return RemoteDeviceAuthStatus.wrongPassword;
      }

      final remoteEmail = row['email']?.toString().trim().toLowerCase();
      await DeviceConfigService.saveRegisteredDevice(
        cleanId,
        cleanPass,
        email: remoteEmail,
      );
      return RemoteDeviceAuthStatus.verified;
    } on PostgrestException catch (e) {
      if (e.code == '42P01' || e.code == 'PGRST205') {
        throw Exception(
          'Supabase veritabanında "cihazlar" tablosu bulunamadı. Lütfen supabase/cihazlar.sql dosyasını çalıştırın.',
        );
      }
      rethrow;
    }
  }

  /// Verilen Cihaz ID ve 8 haneli parolanın doğruluğunu kontrol eder.
  Future<bool> verifyDeviceCredentials({
    required String deviceId,
    required String password,
  }) async {
    final cleanId = deviceId.trim();
    final cleanPass = password.trim();

    if (cleanId.isEmpty) {
      throw Exception('Cihaz ID boş bırakılamaz.');
    }
    if (cleanPass.length != 8) {
      throw Exception('Cihaz parolası tam 8 haneli olmalıdır.');
    }

    if (await _isLocalMode()) {
      final savedPass = await DeviceConfigService.getDevicePassword(cleanId);
      if (savedPass == null) {
        throw Exception(
          'Bu Cihaz ID kayıtlı değil. Supabase buluta geçerken "Kayıt Ol" sekmesinden oluşturabilirsiniz.',
        );
      }
      if (savedPass != cleanPass) {
        throw Exception('Cihaz parolası hatalı. Lütfen 8 haneli parolayı kontrol edin.');
      }
      return true;
    }

    try {
      final row = await _client
          .from('cihazlar')
          .select('cihaz_id, parola')
          .eq('cihaz_id', cleanId)
          .maybeSingle();

      if (row == null) {
        throw Exception(
          'Bu Cihaz ID bulunamadı. Supabase buluta geçerken "Kayıt Ol" sekmesinden oluşturabilirsiniz.',
        );
      }

      final remotePass = row['parola']?.toString().trim() ?? '';
      if (remotePass != cleanPass) {
        throw Exception('Cihaz parolası hatalı. Lütfen 8 haneli parolayı kontrol edin.');
      }

      await DeviceConfigService.saveRegisteredDevice(cleanId, cleanPass);
      return true;
    } on PostgrestException catch (e) {
      if (e.code == '42P01' || e.code == 'PGRST205') {
        throw Exception(
          'Supabase veritabanında "cihazlar" tablosu bulunamadı. Lütfen supabase/cihazlar.sql dosyasını çalıştırın.',
        );
      }
      rethrow;
    } catch (e) {
      // Çevrimdışıysa ve yerel önbellekte kayıtlıysa yerel doğrulama dene
      if (e is SocketException) {
        final cachedPass = await DeviceConfigService.getDevicePassword(cleanId);
        if (cachedPass != null) {
          if (cachedPass == cleanPass) return true;
          throw Exception('Cihaz parolası hatalı. Lütfen 8 haneli parolayı kontrol edin.');
        }
      }
      rethrow;
    }
  }

  /// Supabase Auth ile yeni hesap oluşturur (auth.uid() tabanlı RLS).
  Future<({bool needsEmailConfirmation, String deviceId})> signUpWithEmail({
    required String email,
    required String password,
    required String deviceId,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanPass = password.trim();
    final cleanDevice =
        deviceId.trim().isNotEmpty ? deviceId.trim() : DeviceConfigService.defaultDeviceId;

    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw Exception('Geçerli bir e-posta adresi girin.');
    }
    if (cleanPass.length < 8) {
      throw Exception('Şifre en az 8 karakter olmalıdır.');
    }

    await ensureInitialized();
    final response = await _client.auth.signUp(
      email: cleanEmail,
      password: cleanPass,
      data: {'device_id': cleanDevice},
      emailRedirectTo: 'funbrushai://email-confirm',
    );

    final user = response.user;
    if (user == null) {
      throw Exception('Hesap oluşturulamadı. Lütfen tekrar deneyin.');
    }

    // Supabase güvenlik gereği zaten kayıtlı e-postalarda hata fırlatmaz,
    // bunun yerine `identities` listesini boş döndürür ve onay maili göndermez.
    final identities = user.identities;
    if (identities != null && identities.isEmpty) {
      throw Exception(
        'Bu e-posta adresi ($cleanEmail) zaten kayıtlı. Lütfen Giriş Yap bölümünden giriş yapın veya Parolamı Unuttum seçeneğini kullanın.',
      );
    }

    debugPrint(
      'signUpWithEmail succeeded: email=$cleanEmail, hasSession=${response.session != null}',
    );

    final hasSession = response.session != null;
    if (hasSession) {
      try {
        await _client.from('cihazlar').upsert({
          'cihaz_id': cleanDevice,
          'user_id': user.id,
          'email': cleanEmail,
        });
      } catch (e) {
        debugPrint('cihazlar upsert warning after signUp: $e');
      }
      await DeviceConfigService.setDeviceId(cleanDevice);
      _currentDeviceId = cleanDevice;
      await ensureDeviceToothbrushesExist(cleanDevice, forceRemote: true);
    }

    return (needsEmailConfirmation: !hasSession, deviceId: cleanDevice);
  }

  /// E-posta onayı bekleyen yeni kayıtlar için doğrulama e-postasını yeniden gönderir.
  Future<void> resendSignupConfirmationEmail(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw Exception('Geçerli bir e-posta adresi girin.');
    }
    await ensureInitialized();
    debugPrint('resendSignupConfirmationEmail: sending to $cleanEmail');
    await _client.auth.resend(
      type: OtpType.signup,
      email: cleanEmail,
      emailRedirectTo: 'funbrushai://email-confirm',
    );
    debugPrint('resendSignupConfirmationEmail: sent to $cleanEmail');
  }

  /// Supabase Auth ile e-posta ve şifre kullanarak oturum açar.
  Future<String> signInWithEmail({
    required String email,
    required String password,
    String? deviceId,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanPass = password.trim();

    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw Exception('Geçerli bir e-posta adresi girin.');
    }
    if (cleanPass.length < 8) {
      throw Exception('Şifre en az 8 karakter olmalıdır.');
    }

    await ensureInitialized();
    final response = await _client.auth.signInWithPassword(
      email: cleanEmail,
      password: cleanPass,
    );

    final user = response.user;
    if (user == null) {
      throw Exception('Giriş yapılamadı. Bilgilerinizi kontrol edin.');
    }

    String resolvedDevice = (deviceId ?? '').trim();
    if (resolvedDevice.isEmpty) {
      try {
        final row = await _client
            .from('cihazlar')
            .select('cihaz_id')
            .eq('user_id', user.id)
            .limit(1)
            .maybeSingle();
        resolvedDevice = row?['cihaz_id']?.toString().trim() ?? '';
      } catch (_) {}
    }
    if (resolvedDevice.isEmpty) {
      resolvedDevice = user.userMetadata?['device_id']?.toString().trim() ?? '';
    }
    if (resolvedDevice.isEmpty) {
      resolvedDevice = await _getDeviceId();
    }

    try {
      await _client.from('cihazlar').upsert({
        'cihaz_id': resolvedDevice,
        'user_id': user.id,
        'email': cleanEmail,
      });
    } catch (e) {
      debugPrint('cihazlar upsert warning after signIn: $e');
    }

    await DeviceConfigService.setDeviceId(resolvedDevice);
    _currentDeviceId = resolvedDevice;
    return resolvedDevice;
  }

  /// Supabase Auth oturumunu kapatır.
  Future<void> signOut() async {
    if (!_supabaseInitialized) return;
    await _client.auth.signOut();
  }

  /// Hesap silme onayı için kayıtlı e-posta adresine tek kullanımlık doğrulama kodu (OTP) gönderir.
  Future<String> sendAccountDeletionOtp() async {
    await ensureInitialized();
    final email = _client.auth.currentUser?.email?.trim().toLowerCase();
    if (email == null || email.isEmpty) {
      throw Exception('Aktif bir bulut hesabı bulunamadı.');
    }
    await _client.auth.signInWithOtp(
      email: email,
      shouldCreateUser: false,
    );
    return email;
  }

  /// E-postaya gelen doğrulama kodunu onaylar ve ardından hesabı + tüm cihaz/bulut verilerini kalıcı olarak siler.
  Future<void> verifyOtpAndDeleteAccount(String otpCode) async {
    await ensureInitialized();
    final email = _client.auth.currentUser?.email?.trim().toLowerCase();
    if (email == null || email.isEmpty) {
      throw Exception('Silinecek aktif bir bulut hesabı bulunamadı.');
    }
    final cleanCode = otpCode.trim();
    if (cleanCode.length < 6) {
      throw Exception('Lütfen e-postanıza gelen doğrulama kodunu eksiksiz girin.');
    }

    try {
      await _client.auth.verifyOTP(
        email: email,
        token: cleanCode,
        type: OtpType.email,
      );
    } on AuthException catch (e) {
      throw Exception('Doğrulama kodu geçersiz veya süresi dolmuş: ${e.message}');
    }

    await deleteAccount();
  }

  /// Uygulama içi hesap silme akışı (Apple App Store Guideline 5.1.1(v)).
  /// `delete_user_account` RPC ile kullanıcının cihazlar, fırçalar, kayıtlar,
  /// randevular, avatarlar ve Supabase Auth hesabını kalıcı olarak siler.
  Future<void> deleteAccount() async {
    await ensureInitialized();
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Silinecek aktif bir bulut hesabı bulunamadı.');
    }

    final currentId = _currentDeviceId;
    final String deviceId = (currentId != null && currentId.isNotEmpty)
        ? currentId
        : await DeviceConfigService.getDeviceId();

    // 1. Önce Storage API ile kullanıcının private avatar dosyalarını sil
    // (Supabase, storage.objects tablosundan SQL ile doğrudan silmeye izin vermez)
    try {
      final bucket = _client.storage.from('brush_avatars');
      for (int page = 0; page < 10; page++) {
        final files = await bucket.list(path: user.id);
        final paths = files
            .where((f) => f.name.isNotEmpty && f.id != null)
            .map((f) => '${user.id}/${f.name}')
            .toList();
        if (paths.isEmpty) break;
        await bucket.remove(paths);
        if (files.length < 100) break;
      }
    } catch (e) {
      debugPrint('Storage avatar cleanup warning before deleteAccount: $e');
    }

    // 2. RPC üzerinden tüm tabloları (cihazlar dahil) ve auth.users kaydını atomik sil
    await _client.rpc(
      'delete_user_account',
      params: {'p_device_id': deviceId},
    );

    // 3. Yerel önbellekteki kayıtlı cihaz bilgisini temizle ve oturumu kapat
    await DeviceConfigService.removeRegisteredDevice(deviceId);
    try {
      await _client.auth.signOut();
    } catch (e) {
      debugPrint('signOut warning after deleteAccount: $e');
    }
    await DeviceConfigService.setStorageMode(StorageMode.local);
  }

  /// Deep link (funbrushai://email-confirm vb.) ile gelen Supabase Auth geri dönüşünü işler.
  Future<void> handleAuthCallbackUri(Uri uri) async {
    await ensureInitialized();
    try {
      final hasAuthParams = uri.queryParameters.containsKey('code') ||
          uri.queryParameters.containsKey('token_hash') ||
          uri.fragment.contains('access_token=');
      if (!hasAuthParams) return;

      final response = await _client.auth.getSessionFromUrl(uri);
      final user = response.session.user;
      final metaDevice = user.userMetadata?['device_id']?.toString().trim() ?? '';
      final deviceId =
          metaDevice.isNotEmpty ? metaDevice : await _getDeviceId();
      final email = user.email?.trim().toLowerCase() ?? '';

      if (deviceId.isNotEmpty && email.isNotEmpty) {
        try {
          await _client.from('cihazlar').upsert({
            'cihaz_id': deviceId,
            'user_id': user.id,
            'email': email,
          });
        } catch (e) {
          debugPrint('cihazlar upsert warning after email confirm: $e');
        }
        await DeviceConfigService.setDeviceId(deviceId);
        _currentDeviceId = deviceId;
      }
    } catch (e) {
      debugPrint('handleAuthCallbackUri warning: $e');
    }
  }

  /// Supabase Auth yerleşik şifre sıfırlama bağlantısı gönderir.
  Future<void> sendPasswordResetEmail(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw Exception('Geçerli bir e-posta adresi girin.');
    }
    await ensureInitialized();
    await _client.auth.resetPasswordForEmail(
      cleanEmail,
      redirectTo: 'funbrushai://reset-password',
    );
  }

  /// Supabase Auth üzerinden güvenli şifre sıfırlama bağlantısı gönderir.
  Future<({bool sentByEmail, String message, String? localPassword})>
      sendDevicePasswordToEmail({
    required String deviceId,
    required String email,
    bool forceRemote = false,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(cleanEmail)) {
      throw Exception('Lütfen geçerli bir e-posta adresi girin.');
    }
    await sendPasswordResetEmail(cleanEmail);
    return (
      sentByEmail: true,
      message: 'Şifre sıfırlama bağlantısı $cleanEmail adresine gönderildi.',
      localPassword: null,
    );
  }

  Future<List<BrushingRecord>> getBrushingRecords({
    required String brushId,
    required DateTime month,
  }) async {
    final startOfMonth = BrushingDayClassifier.monthQueryStart(month);
    final endOfMonth = BrushingDayClassifier.monthQueryEnd(month);
    final deviceId = await _getDeviceId();

    if (await _isLocalMode()) {
      return _localDb.getBrushingRecords(
        deviceId: deviceId,
        brushId: brushId,
        startInclusive: startOfMonth,
        endInclusive: endOfMonth,
      );
    }

    try {
      var query = _client
          .from('fircalama_kayitlari')
          .select()
          .eq('firca_id', brushId);

      if (deviceId.isNotEmpty) {
        query = query.eq('cihaz_id', deviceId);
      }

      final response = await query
          .gte('created_at', startOfMonth.toIso8601String())
          .lte('created_at', endOfMonth.toIso8601String())
          .order('created_at', ascending: true);

      final List<dynamic> data = response as List<dynamic>;
      final rawRows = data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      await _localDb.mergeRemoteBrushingRecords(
        deviceId: deviceId,
        remoteRows: rawRows,
        brushId: brushId,
      );
      return await _localDb.getBrushingRecords(
        deviceId: deviceId,
        brushId: brushId,
        startInclusive: startOfMonth,
        endInclusive: endOfMonth,
      );
    } catch (e) {
      debugPrint('Error fetching records (fallback to local): $e');
      return _localDb.getBrushingRecords(
        deviceId: deviceId,
        brushId: brushId,
        startInclusive: startOfMonth,
        endInclusive: endOfMonth,
      );
    }
  }

  Future<List<BrushingRecord>> getAllRecordsForBrush(String brushId) async {
    final deviceId = await _getDeviceId();

    if (await _isLocalMode()) {
      return _localDb.getBrushingRecords(deviceId: deviceId, brushId: brushId);
    }

    try {
      var query = _client
          .from('fircalama_kayitlari')
          .select()
          .eq('firca_id', brushId);

      if (deviceId.isNotEmpty) {
        query = query.eq('cihaz_id', deviceId);
      }

      final response = await query.order('created_at', ascending: true);

      final List<dynamic> data = response as List<dynamic>;
      final rawRows = data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      await _localDb.mergeRemoteBrushingRecords(
        deviceId: deviceId,
        remoteRows: rawRows,
        brushId: brushId,
      );
      return await _localDb.getBrushingRecords(deviceId: deviceId, brushId: brushId);
    } catch (e) {
      debugPrint('Error fetching all records for brush (fallback to local): $e');
      return _localDb.getBrushingRecords(deviceId: deviceId, brushId: brushId);
    }
  }

  /// Seçili kullanıcı (firca_id) için yeni bir fırçalama kaydını kaydeder.
  /// Local modda veya internet yokken yerel veritabanına ve senkronizasyon kuyruğuna ekler.
  Future<void> addBrushingRecord({
    required String brushId,
    required int durationSeconds,
    DateTime? brushedAt,
  }) async {
    final deviceId = await _getDeviceId();
    final now = (brushedAt ?? DateTime.now()).toUtc();
    final timestamp = now.toIso8601String();

    if (await _isLocalMode()) {
      final saved = await _localDb.addBrushingRecord(
        deviceId: deviceId,
        brushId: brushId,
        durationSeconds: durationSeconds,
        createdAt: now,
        synced: false,
      );
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opAddBrushingRecord,
        payload: {
          'local_id': saved['id'],
          'cihaz_id': deviceId,
          'firca_id': brushId,
          'sure': durationSeconds,
          'created_at': timestamp,
        },
      );
      return;
    }

    await _checkKvkkConsent();
    final payload = <String, dynamic>{
      'firca_id': brushId,
      'sure': durationSeconds,
      'created_at': timestamp,
      if (deviceId.isNotEmpty) 'cihaz_id': deviceId,
    };

    try {
      await _client.from('fircalama_kayitlari').insert(payload);
      await _localDb.addBrushingRecord(
        deviceId: deviceId,
        brushId: brushId,
        durationSeconds: durationSeconds,
        createdAt: now,
        synced: true,
      );
    } catch (e) {
      if (_isKvkkError(e)) rethrow;
      debugPrint('Supabase addBrushingRecord failed, queued offline: $e');
      final saved = await _localDb.addBrushingRecord(
        deviceId: deviceId,
        brushId: brushId,
        durationSeconds: durationSeconds,
        createdAt: now,
        synced: false,
      );
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opAddBrushingRecord,
        payload: {
          'local_id': saved['id'],
          'cihaz_id': deviceId,
          'firca_id': brushId,
          'sure': durationSeconds,
          'created_at': timestamp,
        },
      );
    }
  }

  Future<List<BrushingRecord>> getAllRecordsForDevice({String? deviceId}) async {
    final targetDeviceId = deviceId ?? await _getDeviceId();

    if (await _isLocalMode()) {
      return _localDb.getBrushingRecords(deviceId: targetDeviceId);
    }

    try {
      var query = _client.from('fircalama_kayitlari').select();

      if (targetDeviceId.isNotEmpty) {
        query = query.eq('cihaz_id', targetDeviceId);
      }

      final response = await query.order('created_at', ascending: true);

      final List<dynamic> data = response as List<dynamic>;
      final rawRows = data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      await _localDb.mergeRemoteBrushingRecords(
        deviceId: targetDeviceId,
        remoteRows: rawRows,
      );
      return await _localDb.getBrushingRecords(deviceId: targetDeviceId);
    } catch (e) {
      debugPrint('Error fetching all records for device (fallback to local): $e');
      return _localDb.getBrushingRecords(deviceId: targetDeviceId);
    }
  }

  Future<void> linkBrushToUser(String userId, String brushId) async {
    // No-op for now
  }

  Future<List<SocialUser>> _buildSocialUsersFromRaw(
    String deviceId,
    List<Map<String, dynamic>> data,
  ) async {
    final inactiveSet = await DeviceConfigService.getInactiveBrushIds(deviceId);
    final List<SocialUser> users = [];
    for (final json in data) {
      final u = SocialUser.fromJson(json);
      if (inactiveSet.contains(u.brushId)) continue;
      String? resolvedRole = u.role;
      if (resolvedRole != null && resolvedRole.trim().isNotEmpty) {
        await DeviceConfigService.setBrushRole(deviceId, u.brushId, resolvedRole);
      } else {
        resolvedRole = await DeviceConfigService.getBrushRole(deviceId, u.brushId);
      }
      bool resolvedShowMascot = u.showMascot;
      if (json['maskot_goster'] is bool) {
        resolvedShowMascot = json['maskot_goster'] as bool;
        await DeviceConfigService.setBrushShowMascot(
          deviceId,
          u.brushId,
          resolvedShowMascot,
        );
      } else {
        resolvedShowMascot =
            await DeviceConfigService.getBrushShowMascot(deviceId, u.brushId) ??
                true;
      }
      users.add(u.copyWith(role: resolvedRole, showMascot: resolvedShowMascot));
    }
    users.sort((a, b) => _brushNumber(a.brushId).compareTo(_brushNumber(b.brushId)));
    return users;
  }

  Future<List<SocialUser>> getSocialUsers() async {
    final deviceId = await _getDeviceId();

    if (await _isLocalMode()) {
      await _ensureLocalToothbrushesExist(deviceId);
      final localRows = await _localDb.getRawToothbrushes(deviceId);
      return _buildSocialUsersFromRaw(deviceId, localRows);
    }

    try {
      var query = _client.from('dis_fircalari').select();

      if (deviceId.isNotEmpty) {
        query = query.eq('cihaz_id', deviceId);
      }

      final response = await query;
      final List<dynamic> data = response as List<dynamic>;
      final rawRows = data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      await _localDb.mergeRemoteToothbrushes(deviceId, rawRows);
      final merged = await _localDb.getRawToothbrushes(deviceId);
      return await _buildSocialUsersFromRaw(deviceId, merged);
    } catch (e) {
      debugPrint('Error fetching social users (fallback to local): $e');
      await _ensureLocalToothbrushesExist(deviceId);
      final localRows = await _localDb.getRawToothbrushes(deviceId);
      return _buildSocialUsersFromRaw(deviceId, localRows);
    }
  }

  Future<List<BrushingRecord>> getLast7DaysRecords(String brushId) async {
    final deviceId = await _getDeviceId();
    final now = DateTime.now();
    // Bugün dahil tam 7 mantıksal fırçalama günü (6 gün önce 04:00 -> şimdi)
    final logicalToday = BrushingDayClassifier.logicalDateOf(now);
    final sixDaysAgo = logicalToday.subtract(const Duration(days: 6));
    final startDate = DateTime(
      sixDaysAgo.year,
      sixDaysAgo.month,
      sixDaysAgo.day,
      BrushingDayClassifier.dayCutoffHour,
    );

    if (await _isLocalMode()) {
      return _localDb.getBrushingRecords(
        deviceId: deviceId,
        brushId: brushId,
        startInclusive: startDate,
        endInclusive: now,
      );
    }

    try {
      var query = _client
          .from('fircalama_kayitlari')
          .select()
          .eq('firca_id', brushId);

      if (deviceId.isNotEmpty) {
        query = query.eq('cihaz_id', deviceId);
      }

      final response = await query
          .gte('created_at', startDate.toUtc().toIso8601String())
          .lte('created_at', now.toUtc().toIso8601String())
          .order('created_at', ascending: true);

      final List<dynamic> data = response as List<dynamic>;
      final rawRows = data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      await _localDb.mergeRemoteBrushingRecords(
        deviceId: deviceId,
        remoteRows: rawRows,
        brushId: brushId,
      );
      return await _localDb.getBrushingRecords(
        deviceId: deviceId,
        brushId: brushId,
        startInclusive: startDate,
        endInclusive: now,
      );
    } catch (e) {
      debugPrint('Error fetching last 7 days records (fallback to local): $e');
      return _localDb.getBrushingRecords(
        deviceId: deviceId,
        brushId: brushId,
        startInclusive: startDate,
        endInclusive: now,
      );
    }
  }

  Future<List<FamilyMemberScore>> getWeeklyFamilyLeaderboard() async {
    try {
      final users = await getSocialUsers();
      final recordsList = await Future.wait(
        users.map((user) => getLast7DaysRecords(user.brushId)),
      );

      final List<FamilyMemberScore> scores = [];

      for (int idx = 0; idx < users.length; idx++) {
        final user = users[idx];
        final records = recordsList[idx];
        int totalScore = 0;
        final classifiedByDay = BrushingDayClassifier.classifyByDay(records);

        // Adil puanlama: Her mantıksal günde en fazla 2 ayrık oturum puanlanır
        // (+15/oturum), 2 oturum tamamlanan tam günlere +10 bonus.
        int countedBrushings = 0;
        for (final daySessions in classifiedByDay.values) {
          final effectiveCount = daySessions.effectiveSessionCount;
          countedBrushings += effectiveCount;
          totalScore += effectiveCount * 15;
          if (effectiveCount >= 2) {
            totalScore += 10;
          }
        }

        // Son 7 gündeki aktif gün sayısı
        final activeDays = classifiedByDay.keys.length;

        scores.add(FamilyMemberScore(
          user: user,
          weeklyBrushingCount: countedBrushings,
          weeklyScore: totalScore,
          streakDays: activeDays,
        ));
      }

      // Skorlara göre azalan sırada sırala
      scores.sort((a, b) {
        final scoreCompare = b.weeklyScore.compareTo(a.weeklyScore);
        if (scoreCompare != 0) return scoreCompare;
        return b.weeklyBrushingCount.compareTo(a.weeklyBrushingCount);
      });

      // Beraberlik (tie) destekli derecelendirme
      final List<FamilyMemberScore> rankedScores = [];
      for (int i = 0; i < scores.length; i++) {
        int rank = i + 1;
        if (i > 0 && scores[i].weeklyScore == scores[i - 1].weeklyScore) {
          rank = rankedScores[i - 1].rank;
        }
        rankedScores.add(FamilyMemberScore(
          user: scores[i].user,
          weeklyBrushingCount: scores[i].weeklyBrushingCount,
          weeklyScore: scores[i].weeklyScore,
          streakDays: scores[i].streakDays,
          rank: rank,
        ));
      }

      return rankedScores;
    } catch (e) {
      debugPrint('Error getting weekly family leaderboard: $e');
      return [];
    }
  }

  List<String> _buildRequiredBrushIds(int count) {
    final safeCount = count.clamp(
      DeviceConfigService.minBrushCount,
      DeviceConfigService.maxBrushCount,
    );
    return List.generate(safeCount, (i) => 'Firca${i + 1}');
  }

  int _brushNumber(String fircaId) {
    return int.tryParse(fircaId.replaceAll(RegExp(r'[^0-9]'), '')) ?? 999;
  }

  Future<void> _ensureLocalToothbrushesExist(
    String deviceId, {
    int? brushCount,
  }) async {
    final cleanDeviceId = deviceId.trim();
    if (cleanDeviceId.isEmpty) return;
    final existing = await _localDb.getRawToothbrushes(cleanDeviceId);
    final existingIds =
        existing.map((e) => e['firca_id']?.toString() ?? '').toSet();
    final targetCount =
        brushCount ?? await DeviceConfigService.getBrushCount(cleanDeviceId);
    final requiredBrushes = _buildRequiredBrushIds(targetCount);
    final now = DateTime.now();
    final renewalDate = now.add(
      const Duration(days: Toothbrush.defaultRenewalPeriodDays),
    );
    final renewalDateStr =
        '${renewalDate.day.toString().padLeft(2, '0')}.${renewalDate.month.toString().padLeft(2, '0')}.${renewalDate.year}';

    for (final brushId in requiredBrushes) {
      if (!existingIds.contains(brushId)) {
        await _localDb.upsertToothbrushRow(cleanDeviceId, {
          'cihaz_id': cleanDeviceId,
          'firca_id': brushId,
          'kullanici_adi': '',
          'yenilenme_tarihi': renewalDateStr,
          'yenilenme_zamani': '${Toothbrush.defaultRenewalPeriodDays}',
          'created_at': now.toIso8601String(),
        });
      }
    }
  }

  Future<List<Toothbrush>> _buildToothbrushesFromRaw(
    String deviceId,
    List<Map<String, dynamic>> data,
  ) async {
    final inactiveSet = await DeviceConfigService.getInactiveBrushIds(deviceId);
    final List<Toothbrush> result = [];
    for (final json in data) {
      final brush = Toothbrush.fromJson(json);
      final isActive = !inactiveSet.contains(brush.fircaId);
      String? resolvedRole = brush.role;
      if (resolvedRole != null && resolvedRole.trim().isNotEmpty) {
        await DeviceConfigService.setBrushRole(
          deviceId,
          brush.fircaId,
          resolvedRole,
        );
      } else {
        resolvedRole =
            await DeviceConfigService.getBrushRole(deviceId, brush.fircaId);
      }
      bool resolvedShowMascot = brush.showMascot;
      if (json['maskot_goster'] is bool) {
        resolvedShowMascot = json['maskot_goster'] as bool;
        await DeviceConfigService.setBrushShowMascot(
          deviceId,
          brush.fircaId,
          resolvedShowMascot,
        );
      } else {
        resolvedShowMascot = await DeviceConfigService.getBrushShowMascot(
              deviceId,
              brush.fircaId,
            ) ??
            true;
      }
      result.add(
        brush.copyWith(
          isActive: isActive,
          role: resolvedRole,
          showMascot: resolvedShowMascot,
        ),
      );
    }
    result.sort((a, b) => _brushNumber(a.fircaId).compareTo(_brushNumber(b.fircaId)));
    return result;
  }

  Future<Toothbrush?> getToothbrushDetails(String brushId) async {
    debugPrint('Fetching toothbrush details for brushId: $brushId');
    final deviceId = await _getDeviceId();

    if (await _isLocalMode()) {
      await _ensureLocalToothbrushesExist(deviceId);
      final brushes = await _buildToothbrushesFromRaw(
        deviceId,
        await _localDb.getRawToothbrushes(deviceId),
      );
      for (final b in brushes) {
        if (b.fircaId == brushId) return b;
      }
      return null;
    }

    try {
      var query = _client
          .from('dis_fircalari')
          .select()
          .eq('firca_id', brushId);

      if (deviceId.isNotEmpty) {
        query = query.eq('cihaz_id', deviceId);
      }

      final response = await query.single();
      await _localDb.upsertToothbrushRow(
        deviceId,
        Map<String, dynamic>.from(response),
      );

      final parsed = Toothbrush.fromJson(response);
      bool resolvedShowMascot = parsed.showMascot;
      if (response['maskot_goster'] is bool) {
        resolvedShowMascot = response['maskot_goster'] as bool;
        await DeviceConfigService.setBrushShowMascot(
          deviceId,
          brushId,
          resolvedShowMascot,
        );
      } else {
        resolvedShowMascot =
            await DeviceConfigService.getBrushShowMascot(deviceId, brushId) ??
                true;
      }
      return parsed.copyWith(showMascot: resolvedShowMascot);
    } catch (e) {
      debugPrint('Error fetching toothbrush details (fallback to local): $e');
      final brushes = await _buildToothbrushesFromRaw(
        deviceId,
        await _localDb.getRawToothbrushes(deviceId),
      );
      for (final b in brushes) {
        if (b.fircaId == brushId) return b;
      }
      return null;
    }
  }

  /// Belirtilen cihaz ID'si için veritabanını kontrol eder.
  /// Yapılandırılan fırça sayısı kadar (Firca1..FircaN) yoksa eksik olanları
  /// kullanici_adi boş olacak şekilde dis_fircalari tablosuna ekler.
  Future<void> ensureDeviceToothbrushesExist(
    String deviceId, {
    bool forceRemote = false,
    int? brushCount,
  }) async {
    final cleanDeviceId = deviceId.trim();
    if (cleanDeviceId.isEmpty) return;

    final targetCount =
        brushCount ?? await DeviceConfigService.getBrushCount(cleanDeviceId);

    if (!forceRemote && await _isLocalMode()) {
      await _ensureLocalToothbrushesExist(cleanDeviceId, brushCount: targetCount);
      return;
    }

    try {
      await ensureInitialized();
      final response = await _client
          .from('dis_fircalari')
          .select('firca_id')
          .eq('cihaz_id', cleanDeviceId);

      final List<dynamic> existingList = response as List<dynamic>;
      final Set<String> existingBrushIds = existingList
          .map((item) => item['firca_id']?.toString() ?? '')
          .toSet();

      final requiredBrushes = _buildRequiredBrushIds(targetCount);
      final missingBrushes = requiredBrushes
          .where((brushId) => !existingBrushIds.contains(brushId))
          .toList();

      if (missingBrushes.isNotEmpty) {
        debugPrint('Adding ${missingBrushes.length} missing brushes for device: $cleanDeviceId');

        final now = DateTime.now();
        final renewalDate = now.add(
          const Duration(days: Toothbrush.defaultRenewalPeriodDays),
        );
        final renewalDateStr = '${renewalDate.day.toString().padLeft(2, '0')}.${renewalDate.month.toString().padLeft(2, '0')}.${renewalDate.year}';

        final newRecords = missingBrushes.map((brushId) {
          return {
            'cihaz_id': cleanDeviceId,
            'firca_id': brushId,
            'kullanici_adi': '',
            'yenilenme_tarihi': renewalDateStr,
            'yenilenme_zamani': '${Toothbrush.defaultRenewalPeriodDays}',
            'created_at': now.toIso8601String(),
          };
        }).toList();

        await _checkKvkkConsent();
        await _client.from('dis_fircalari').insert(newRecords);
        debugPrint('Successfully added missing toothbrushes for $cleanDeviceId: $missingBrushes');
      }
    } catch (e) {
      debugPrint('Error ensuring device toothbrushes exist: $e');
    }
  }

  /// Belirtilen cihazın fırça sayısını (1-12) günceller.
  /// Sayı artırıldığında eksik fırçalar oluşturulur; azaltıldığında
  /// sınırın üzerindeki fırçalar ve fırçalama kayıtları kalıcı olarak silinir.
  Future<List<Toothbrush>> updateDeviceBrushCount({
    required String deviceId,
    required int newCount,
  }) async {
    final cleanDeviceId = deviceId.trim().isNotEmpty
        ? deviceId.trim()
        : await _getDeviceId();
    final clampedCount = newCount.clamp(
      DeviceConfigService.minBrushCount,
      DeviceConfigService.maxBrushCount,
    );

    final isLocal = await _isLocalMode();
    if (!isLocal) {
      await _checkKvkkConsent();
    }

    // 1. Mevcut tüm fırça ID'lerini topla (yerel + gerekirse uzak)
    final localRows = await _localDb.getRawToothbrushes(cleanDeviceId);
    final allBrushIds = <String>{
      ...localRows
          .map((r) => r['firca_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty),
    };

    if (!isLocal) {
      try {
        await ensureInitialized();
        final remoteRes = await _client
            .from('dis_fircalari')
            .select('firca_id')
            .eq('cihaz_id', cleanDeviceId);
        for (final item in (remoteRes as List<dynamic>)) {
          if (item is Map && item['firca_id'] != null) {
            final fid = item['firca_id'].toString().trim();
            if (fid.isNotEmpty) allBrushIds.add(fid);
          }
        }
      } catch (e) {
        debugPrint('Remote brush list check failed during count update: $e');
      }
    }

    // 2. Sınırın üzerindeki fırçaları tespit et ve kalıcı olarak sil
    final toDelete = allBrushIds
        .where((fid) => _brushNumber(fid) > clampedCount)
        .toList()
      ..sort((a, b) => _brushNumber(a).compareTo(_brushNumber(b)));

    for (final fircaId in toDelete) {
      await _localDb.deleteToothbrushAndRecords(
        deviceId: cleanDeviceId,
        fircaId: fircaId,
      );
      await DeviceConfigService.clearBrushPreferences(cleanDeviceId, fircaId);

      if (!isLocal) {
        try {
          await ensureInitialized();
          await _client
              .from('fircalama_kayitlari')
              .delete()
              .eq('cihaz_id', cleanDeviceId)
              .eq('firca_id', fircaId);
          await _client
              .from('dis_fircalari')
              .delete()
              .eq('cihaz_id', cleanDeviceId)
              .eq('firca_id', fircaId);
        } catch (e) {
          debugPrint('Remote permanent delete queued offline ($fircaId): $e');
          await _localDb.enqueueSyncOperation(
            deviceId: cleanDeviceId,
            type: LocalDatabaseService.opDeleteToothbrush,
            payload: {'firca_id': fircaId},
          );
        }
      }
    }

    // 3. Yeni fırça sayısını kaydet ve eksik fırçaları oluştur
    await DeviceConfigService.setBrushCount(cleanDeviceId, clampedCount);
    await _ensureLocalToothbrushesExist(cleanDeviceId, brushCount: clampedCount);
    if (!isLocal) {
      await ensureDeviceToothbrushesExist(
        cleanDeviceId,
        brushCount: clampedCount,
      );
    }

    return getAllToothbrushes(targetDeviceId: cleanDeviceId);
  }

  Future<List<Toothbrush>> getAllToothbrushes({String? targetDeviceId}) async {
    final deviceId = targetDeviceId ?? await _getDeviceId();

    if (await _isLocalMode()) {
      await _ensureLocalToothbrushesExist(deviceId);
      final localRows = await _localDb.getRawToothbrushes(deviceId);
      return _buildToothbrushesFromRaw(deviceId, localRows);
    }

    try {
      if (deviceId.isNotEmpty) {
        await ensureDeviceToothbrushesExist(deviceId);
      }

      var query = _client.from('dis_fircalari').select();

      if (deviceId.isNotEmpty) {
        query = query.eq('cihaz_id', deviceId);
      }

      final response = await query.order('id', ascending: true);
      final List<dynamic> data = response as List<dynamic>;

      final legacyIds = data
          .where((json) =>
              json is Map &&
              int.tryParse(json['yenilenme_zamani']?.toString() ?? '') == 180 &&
              json['id'] != null)
          .map((json) => json['id'])
          .toList();
      if (legacyIds.isNotEmpty) {
        try {
          await _checkKvkkConsent();
          await _client
              .from('dis_fircalari')
              .update({'yenilenme_zamani': '${Toothbrush.defaultRenewalPeriodDays}'})
              .inFilter('id', legacyIds);
        } catch (e) {
          debugPrint('Error migrating legacy 180-day brushes to 120 days: $e');
        }
      }

      final rawRows = data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      await _localDb.mergeRemoteToothbrushes(deviceId, rawRows);
      final merged = await _localDb.getRawToothbrushes(deviceId);
      return await _buildToothbrushesFromRaw(deviceId, merged);
    } catch (e) {
      debugPrint('Error fetching all toothbrushes (fallback to local): $e');
      await _ensureLocalToothbrushesExist(deviceId);
      final localRows = await _localDb.getRawToothbrushes(deviceId);
      return _buildToothbrushesFromRaw(deviceId, localRows);
    }
  }

  Future<String?> _resolveFircaIdById(String deviceId, String id) async {
    final rows = await _localDb.getRawToothbrushes(deviceId);
    for (final r in rows) {
      if (r['id']?.toString() == id) {
        return r['firca_id']?.toString();
      }
    }
    return null;
  }

  Future<void> updateToothbrushRenewalDate(String id, DateTime newDate) async {
    final deviceId = await _getDeviceId();
    final dateStr =
        '${newDate.day.toString().padLeft(2, '0')}.${newDate.month.toString().padLeft(2, '0')}.${newDate.year}';
    final updates = {
      'yenilenme_tarihi': dateStr,
      'yenilenme_zamani': '${Toothbrush.defaultRenewalPeriodDays}',
    };
    final fircaId = await _resolveFircaIdById(deviceId, id);

    await _localDb.updateToothbrushFields(
      deviceId: deviceId,
      id: id,
      fircaId: fircaId,
      updates: updates,
    );

    if (await _isLocalMode()) {
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUpsertToothbrush,
        payload: {'id': id, 'firca_id': fircaId, 'updates': updates},
      );
      return;
    }

    await _checkKvkkConsent();
    try {
      await _client
          .from('dis_fircalari')
          .update(updates)
          .eq('id', id)
          .eq('cihaz_id', deviceId);
      debugPrint('Updated renewal date for brush $id to $dateStr');
    } catch (e) {
      if (_isKvkkError(e)) rethrow;
      debugPrint('Renewal date update queued offline: $e');
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUpsertToothbrush,
        payload: {'id': id, 'firca_id': fircaId, 'updates': updates},
      );
    }
  }

  Future<void> updateToothbrushUserName(String id, String newName) async {
    final deviceId = await _getDeviceId();
    final updates = {'kullanici_adi': newName};
    final fircaId = await _resolveFircaIdById(deviceId, id);

    await _localDb.updateToothbrushFields(
      deviceId: deviceId,
      id: id,
      fircaId: fircaId,
      updates: updates,
    );

    if (await _isLocalMode()) {
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUpsertToothbrush,
        payload: {'id': id, 'firca_id': fircaId, 'updates': updates},
      );
      return;
    }

    await _checkKvkkConsent();
    try {
      await _client
          .from('dis_fircalari')
          .update(updates)
          .eq('id', id)
          .eq('cihaz_id', deviceId);
      debugPrint('Updated user name for brush $id to $newName');
    } catch (e) {
      if (_isKvkkError(e)) rethrow;
      debugPrint('User name update queued offline: $e');
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUpsertToothbrush,
        payload: {'id': id, 'firca_id': fircaId, 'updates': updates},
      );
    }
  }

  Future<void> updateToothbrushUserRole({
    required String id,
    required String fircaId,
    required String? role,
  }) async {
    final deviceId = await _getDeviceId();
    await DeviceConfigService.setBrushRole(deviceId, fircaId, role);
    final updates = {'rol': role};
    await _localDb.updateToothbrushFields(
      deviceId: deviceId,
      id: id,
      fircaId: fircaId,
      updates: updates,
    );

    if (await _isLocalMode()) {
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUpsertToothbrush,
        payload: {'id': id, 'firca_id': fircaId, 'updates': updates},
      );
      return;
    }

    try {
      await _checkKvkkConsent();
      await _client
          .from('dis_fircalari')
          .update(updates)
          .eq('id', id)
          .eq('cihaz_id', deviceId);
      debugPrint('Updated role for brush $id ($fircaId) to $role');
    } catch (e) {
      debugPrint('Role update queued offline: $e');
      if (!_isKvkkError(e)) {
        await _localDb.enqueueSyncOperation(
          deviceId: deviceId,
          type: LocalDatabaseService.opUpsertToothbrush,
          payload: {'id': id, 'firca_id': fircaId, 'updates': updates},
        );
      }
    }
  }

  Future<void> updateToothbrushShowMascot({
    required String id,
    required String fircaId,
    required bool showMascot,
  }) async {
    final deviceId = await _getDeviceId();
    await DeviceConfigService.setBrushShowMascot(deviceId, fircaId, showMascot);
    final updates = {'maskot_goster': showMascot};
    await _localDb.updateToothbrushFields(
      deviceId: deviceId,
      id: id,
      fircaId: fircaId,
      updates: updates,
    );

    if (await _isLocalMode()) {
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUpsertToothbrush,
        payload: {'id': id, 'firca_id': fircaId, 'updates': updates},
      );
      return;
    }

    try {
      await _checkKvkkConsent();
      await _client
          .from('dis_fircalari')
          .update(updates)
          .eq('id', id)
          .eq('cihaz_id', deviceId);
      debugPrint('Updated showMascot for brush $id ($fircaId) to $showMascot');
    } catch (e) {
      debugPrint('ShowMascot update queued offline: $e');
      if (!_isKvkkError(e)) {
        await _localDb.enqueueSyncOperation(
          deviceId: deviceId,
          type: LocalDatabaseService.opUpsertToothbrush,
          payload: {'id': id, 'firca_id': fircaId, 'updates': updates},
        );
      }
    }
  }

  Future<void> updateToothbrushUserProfile({
    required String id,
    required String fircaId,
    required String newName,
    required String? role,
  }) async {
    final deviceId = await _getDeviceId();
    await DeviceConfigService.setBrushRole(deviceId, fircaId, role);
    final updates = {'kullanici_adi': newName, 'rol': role};
    await _localDb.updateToothbrushFields(
      deviceId: deviceId,
      id: id,
      fircaId: fircaId,
      updates: updates,
    );

    if (await _isLocalMode()) {
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUpsertToothbrush,
        payload: {'id': id, 'firca_id': fircaId, 'updates': updates},
      );
      return;
    }

    await _checkKvkkConsent();
    try {
      await _client
          .from('dis_fircalari')
          .update(updates)
          .eq('id', id)
          .eq('cihaz_id', deviceId);
      debugPrint('Updated user profile for brush $id to name=$newName, role=$role');
    } catch (e) {
      if (_isKvkkError(e)) rethrow;
      debugPrint('Profile update queued offline: $e');
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUpsertToothbrush,
        payload: {'id': id, 'firca_id': fircaId, 'updates': updates},
      );
    }
  }

  Future<String?> uploadBrushAvatar(File imageFile, String brushId) async {
    final deviceId = await _getDeviceId();

    if (await _isLocalMode()) {
      final localPath = await _localDb.saveLocalAvatar(
        sourceFile: imageFile,
        deviceId: deviceId,
        fircaId: brushId,
      );
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUploadAvatar,
        payload: {
          'firca_id': brushId,
          'local_path': localPath,
        },
      );
      return localPath;
    }

    await _checkKvkkConsent();
    try {
      final uid = currentUserId;
      if (uid == null || uid.isEmpty) {
        throw Exception('Avatar yüklemek için bulut oturumu gereklidir.');
      }
      final fileExt = imageFile.path.split('.').last;
      final fileName = '${brushId}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
      final filePath = '$uid/$fileName';

      await _client.storage.from('brush_avatars').upload(
            filePath,
            imageFile,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
          );

      final imageUrl = await _client.storage
          .from('brush_avatars')
          .createSignedUrl(filePath, 60 * 60 * 24 * 365);
      debugPrint('Uploaded private avatar (signed URL)');
      return imageUrl;
    } catch (e) {
      if (_isKvkkError(e)) rethrow;
      debugPrint('Avatar upload failed, saving locally for later sync: $e');
      final localPath = await _localDb.saveLocalAvatar(
        sourceFile: imageFile,
        deviceId: deviceId,
        fircaId: brushId,
      );
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUploadAvatar,
        payload: {
          'firca_id': brushId,
          'local_path': localPath,
        },
      );
      return localPath;
    }
  }

  Future<void> updateToothbrushAvatar(String id, String avatarUrl) async {
    final deviceId = await _getDeviceId();
    final fircaId = await _resolveFircaIdById(deviceId, id);
    final isLocalPath = !avatarUrl.startsWith('http://') &&
        !avatarUrl.startsWith('https://');

    await _localDb.updateToothbrushFields(
      deviceId: deviceId,
      id: id,
      fircaId: fircaId,
      updates: {
        'avatar': avatarUrl,
        'local_avatar_path': isLocalPath ? avatarUrl : null,
        '_cached_avatar_url': null,
      },
    );

    // Yerel modda veya yerel dosya yoluysa zaten upload_avatar kuyruğunda işlenecek
    if (await _isLocalMode() || isLocalPath) {
      return;
    }

    await _checkKvkkConsent();
    try {
      await ensureInitialized();
      final isLocalSyntheticId =
          id.trim().isEmpty || id.trim().startsWith('local_brush_');
      if (!isLocalSyntheticId) {
        await _client
            .from('dis_fircalari')
            .update({'avatar': avatarUrl})
            .eq('id', id);
      } else if (fircaId != null && fircaId.isNotEmpty) {
        var query = _client
            .from('dis_fircalari')
            .update({'avatar': avatarUrl})
            .eq('firca_id', fircaId);
        if (deviceId.isNotEmpty) {
          query = query.eq('cihaz_id', deviceId);
        }
        await query;
      }
      debugPrint('Updated avatar for brush $id ($fircaId) to $avatarUrl');
    } catch (e) {
      if (_isKvkkError(e)) rethrow;
      debugPrint('Avatar URL update queued offline: $e');
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUpsertToothbrush,
        payload: {
          'id': id,
          'firca_id': fircaId,
          'updates': {'avatar': avatarUrl},
        },
      );
    }
  }

  /// Kullanıcının avatar düzenleyici konfigürasyonunu (parçalar ve renkler)
  /// yerel DB'ye ve Supabase `dis_fircalari.avatar_config` sütununa kaydeder.
  Future<void> saveToothbrushAvatarConfig({
    required String brushId,
    required Map<String, dynamic> avatarConfig,
    String? id,
  }) async {
    final deviceId = await _getDeviceId();
    final updates = <String, dynamic>{'avatar_config': avatarConfig};

    await _localDb.updateToothbrushFields(
      deviceId: deviceId,
      id: id,
      fircaId: brushId,
      updates: updates,
    );

    if (await _isLocalMode()) {
      return;
    }

    try {
      await ensureInitialized();
      await _checkKvkkConsent();
      if (id != null && id.isNotEmpty) {
        await _client
            .from('dis_fircalari')
            .update(updates)
            .eq('id', id)
            .eq('cihaz_id', deviceId);
      } else {
        var query = _client
            .from('dis_fircalari')
            .update(updates)
            .eq('firca_id', brushId);
        if (deviceId.isNotEmpty) {
          query = query.eq('cihaz_id', deviceId);
        }
        await query;
      }
      debugPrint('Saved avatar_config for brush $brushId');
    } on PostgrestException catch (e) {
      // Sütun henüz Supabase'de eklenmediyse (42703 / PGRST204) uygulamayı kırmadan atla
      if (e.code == '42703' || e.code == 'PGRST204') {
        debugPrint(
          'avatar_config column not found in Supabase yet (run supabase/add_avatar_config.sql): ${e.message}',
        );
        return;
      }
      debugPrint('Avatar config update queued offline: $e');
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUpsertToothbrush,
        payload: {'id': id, 'firca_id': brushId, 'updates': updates},
      );
    } catch (e) {
      if (_isKvkkError(e)) return;
      debugPrint('Avatar config update queued offline: $e');
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUpsertToothbrush,
        payload: {'id': id, 'firca_id': brushId, 'updates': updates},
      );
    }
  }

  /// Belirtilen fırça için kayıtlı avatar düzenleyici konfigürasyonunu
  /// (Supabase veya yerel DB üzerinden) döndürür.
  Future<Map<String, dynamic>?> getToothbrushAvatarConfig(
    String brushId,
  ) async {
    final cleanBrushId = brushId.trim();
    if (cleanBrushId.isEmpty) return null;
    final deviceId = await _getDeviceId();

    Map<String, dynamic>? readFromLocalRows(List<Map<String, dynamic>> rows) {
      for (final row in rows) {
        if (row['firca_id']?.toString() == cleanBrushId) {
          final cfg = row['avatar_config'];
          if (cfg is Map) {
            return Map<String, dynamic>.from(cfg);
          }
        }
      }
      return null;
    }

    if (await _isLocalMode()) {
      final rows = await _localDb.getRawToothbrushes(deviceId);
      return readFromLocalRows(rows);
    }

    try {
      await ensureInitialized();
      var query = _client
          .from('dis_fircalari')
          .select('avatar_config')
          .eq('firca_id', cleanBrushId);
      if (deviceId.isNotEmpty) {
        query = query.eq('cihaz_id', deviceId);
      }
      final row = await query.maybeSingle();
      final cfg = row?['avatar_config'];
      if (cfg is Map) {
        final parsed = Map<String, dynamic>.from(cfg);
        await _localDb.updateToothbrushFields(
          deviceId: deviceId,
          fircaId: cleanBrushId,
          updates: {'avatar_config': parsed},
        );
        return parsed;
      }
      return null;
    } catch (e) {
      debugPrint('getToothbrushAvatarConfig fallback to local: $e');
      final rows = await _localDb.getRawToothbrushes(deviceId);
      return readFromLocalRows(rows);
    }
  }

  Future<void> updateToothbrushMascotName({
    required String brushId,
    required String mascotName,
    String? id,
  }) async {
    final deviceId = await _getDeviceId();
    final updates = {'maskot_adi': mascotName};
    await _localDb.updateToothbrushFields(
      deviceId: deviceId,
      id: id,
      fircaId: brushId,
      updates: updates,
    );

    if (await _isLocalMode()) {
      await _localDb.enqueueSyncOperation(
        deviceId: deviceId,
        type: LocalDatabaseService.opUpsertToothbrush,
        payload: {'id': id, 'firca_id': brushId, 'updates': updates},
      );
      return;
    }

    try {
      await _checkKvkkConsent();
      if (id != null && id.isNotEmpty) {
        await _client
            .from('dis_fircalari')
            .update(updates)
            .eq('id', id)
            .eq('cihaz_id', deviceId);
      } else {
        var query = _client
            .from('dis_fircalari')
            .update(updates)
            .eq('firca_id', brushId);

        if (deviceId.isNotEmpty) {
          query = query.eq('cihaz_id', deviceId);
        }

        await query;
      }
      debugPrint('Updated mascot name for brush $brushId to $mascotName');
    } catch (e) {
      debugPrint('Mascot name update queued offline: $e');
      if (!_isKvkkError(e)) {
        await _localDb.enqueueSyncOperation(
          deviceId: deviceId,
          type: LocalDatabaseService.opUpsertToothbrush,
          payload: {'id': id, 'firca_id': brushId, 'updates': updates},
        );
      }
    }
  }

  // --- Diş Randevuları (dis_randevulari) ---

  Future<List<DentalAppointment>> getDentalAppointments({
    String? targetDeviceId,
  }) async {
    if (await _isLocalMode()) {
      return [];
    }
    await ensureInitialized();
    final deviceId = (targetDeviceId ?? await _getDeviceId()).trim();
    var query = _client.from('dis_randevulari').select();
    if (deviceId.isNotEmpty) {
      query = query.eq('cihaz_id', deviceId);
    }
    final response = await query.order('randevu_tarihi', ascending: true);
    final List<dynamic> data = response as List<dynamic>;
    return data
        .whereType<Map<String, dynamic>>()
        .map(DentalAppointment.fromSupabaseJson)
        .toList();
  }

  Future<void> upsertDentalAppointment(
    DentalAppointment appointment, {
    String? targetDeviceId,
  }) async {
    if (await _isLocalMode()) return;
    await ensureInitialized();
    await _checkKvkkConsent();
    final deviceId = (targetDeviceId ?? await _getDeviceId()).trim();
    final effectiveDeviceId =
        deviceId.isNotEmpty ? deviceId : DeviceConfigService.defaultDeviceId;
    await _client
        .from('dis_randevulari')
        .upsert(appointment.toSupabaseJson(effectiveDeviceId));
  }

  Future<void> deleteDentalAppointment(
    String id, {
    String? targetDeviceId,
  }) async {
    if (await _isLocalMode()) return;
    await ensureInitialized();
    await _checkKvkkConsent();
    final deviceId = (targetDeviceId ?? await _getDeviceId()).trim();
    if (deviceId.isEmpty) {
      throw Exception('Cihaz ID doğrulanamadığı için randevu silinemedi.');
    }
    await _client
        .from('dis_randevulari')
        .delete()
        .eq('id', id)
        .eq('cihaz_id', deviceId);
  }
}
