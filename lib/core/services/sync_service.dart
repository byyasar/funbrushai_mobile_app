import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/models/dental_appointment.dart';
import '../../data/models/toothbrush.dart';
import '../../data/services/supabase_service.dart';
import '../utils/avatar_image_helper.dart';
import 'dental_appointment_service.dart';
import 'device_config_service.dart';
import 'local_database_service.dart';

class SyncReport {
  final int brushesSynced;
  final int recordsSynced;
  final int avatarsUploaded;
  final int appointmentsSynced;

  const SyncReport({
    this.brushesSynced = 0,
    this.recordsSynced = 0,
    this.avatarsUploaded = 0,
    this.appointmentsSynced = 0,
  });

  int get total =>
      brushesSynced + recordsSynced + avatarsUploaded + appointmentsSynced;

  String toSummaryText() {
    final parts = <String>[];
    if (brushesSynced > 0) parts.add('$brushesSynced profil');
    if (avatarsUploaded > 0) parts.add('$avatarsUploaded avatar');
    if (recordsSynced > 0) parts.add('$recordsSynced fırçalama');
    if (appointmentsSynced > 0) parts.add('$appointmentsSynced randevu');
    if (parts.isEmpty) {
      return 'Tüm veriler zaten güncel.';
    }
    return '${parts.join(', ')} senkronize edildi.';
  }
}

/// Yerel depolama ile Supabase arasında otomatik (çevrimdışı kuyruk) ve
/// manuel senkronizasyon sağlayan merkezi servis.
class SyncService extends ChangeNotifier {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final LocalDatabaseService _localDb = LocalDatabaseService();
  final SupabaseService _supabaseService = SupabaseService();
  final DentalAppointmentService _appointmentService =
      DentalAppointmentService();

  StorageMode _storageMode = StorageMode.supabase;
  bool _isSyncing = false;
  bool _isOfflineInCloudMode = false;
  int _pendingCount = 0;
  DateTime? _lastSyncTime;
  Timer? _autoSyncTimer;

  StorageMode get storageMode => _storageMode;
  bool get isLocalMode => _storageMode == StorageMode.local;
  bool get isSyncing => _isSyncing;
  bool get isOfflineInCloudMode => _isOfflineInCloudMode;
  int get pendingCount => _pendingCount;
  DateTime? get lastSyncTime => _lastSyncTime;

  Future<void> init() async {
    await refreshStatus();
    if (_storageMode == StorageMode.supabase) {
      _startAutoSyncTimer();
      // Açılışta Supabase modundaysak ve bekleyen kayıt varsa arka planda dene
      if (_pendingCount > 0) {
        unawaited(tryAutoSyncPending());
      }
    } else {
      _stopAutoSyncTimer();
    }
  }

  void _startAutoSyncTimer() {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_storageMode == StorageMode.supabase && !_isSyncing) {
        unawaited(tryAutoSyncPending());
      }
    });
  }

  void _stopAutoSyncTimer() {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
  }

  Future<void> refreshStatus() async {
    final deviceId = await DeviceConfigService.getDeviceId();
    _storageMode = await DeviceConfigService.getStorageMode();
    _pendingCount = await _localDb.getPendingCount(deviceId);
    _lastSyncTime = await DeviceConfigService.getLastSyncTime();
    notifyListeners();
  }

  Future<void> setStorageMode(StorageMode mode) async {
    await DeviceConfigService.setStorageMode(mode);
    _storageMode = mode;
    if (mode == StorageMode.supabase) {
      try {
        await _supabaseService.ensureInitialized();
      } catch (e) {
        debugPrint('Supabase lazy init error on mode switch: $e');
      }
      _startAutoSyncTimer();
    } else {
      _stopAutoSyncTimer();
      _isOfflineInCloudMode = false;
    }
    await refreshStatus();
    if (mode == StorageMode.supabase && _pendingCount > 0) {
      unawaited(tryAutoSyncPending());
    }
  }

  /// Uygulama Supabase (Bulut) modundayken internet bağlantısını kontrol eder
  /// ve `isOfflineInCloudMode` durumunu günceller.
  Future<bool> checkCloudConnectivity() async {
    final mode = await DeviceConfigService.getStorageMode();
    _storageMode = mode;
    if (mode != StorageMode.supabase) {
      if (_isOfflineInCloudMode) {
        _isOfflineInCloudMode = false;
        notifyListeners();
      }
      return true;
    }

    final hasNet = await hasInternetConnection();
    final nowOffline = !hasNet;
    if (_isOfflineInCloudMode != nowOffline) {
      _isOfflineInCloudMode = nowOffline;
      notifyListeners();
    }
    return hasNet;
  }

  /// Supabase sunucusuna (veya genel ağa) internet erişimi olup olmadığını kontrol eder.
  Future<bool> hasInternetConnection() async {
    try {
      final dbUrl = await DeviceConfigService.getDbUrl();
      final host = Uri.tryParse(dbUrl)?.host;
      final targetHost =
          (host != null && host.isNotEmpty) ? host : 'google.com';
      final result = await InternetAddress.lookup(targetHost)
          .timeout(const Duration(seconds: 4));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Uygulama ön plana geldiğinde veya periyodik olarak çağrılır.
  /// Yalnızca Supabase modundayken ve bekleyen kuyruk varsa çalışır.
  Future<void> tryAutoSyncPending() async {
    if (_isSyncing) return;
    final mode = await DeviceConfigService.getStorageMode();
    if (mode != StorageMode.supabase) return;

    final deviceId = await DeviceConfigService.getDeviceId();
    final queue = await _localDb.getSyncQueue(deviceId);
    if (queue.isEmpty) {
      if (_pendingCount != 0) {
        _pendingCount = 0;
        notifyListeners();
      }
      return;
    }

    if (!await DeviceConfigService.hasKvkkConsent()) return;
    if (!await hasInternetConnection()) return;

    await _processPendingQueue(deviceId);
  }

  Future<SyncReport> _processPendingQueue(String deviceId) async {
    if (_isSyncing) return const SyncReport();
    _isSyncing = true;
    notifyListeners();

    int brushesSynced = 0;
    int recordsSynced = 0;
    int avatarsUploaded = 0;
    int appointmentsSynced = 0;

    try {
      await _supabaseService.ensureInitialized();
      final client = _supabaseService.remoteClient;
      final queue = await _localDb.getSyncQueue(deviceId);

      for (final op in queue) {
        try {
          switch (op.type) {
            case LocalDatabaseService.opUploadAvatar:
              final fircaId = op.payload['firca_id']?.toString() ?? '';
              final localPath = op.payload['local_path']?.toString() ?? '';
              if (fircaId.isNotEmpty &&
                  localPath.isNotEmpty &&
                  File(localPath).existsSync()) {
                final url = await _uploadAvatarDirect(
                  client,
                  File(localPath),
                  fircaId,
                );
                await _ensureRemoteBrushAndUpdate(
                  client: client,
                  deviceId: deviceId,
                  fircaId: fircaId,
                  updates: {'avatar': url},
                );
                await _localDb.updateToothbrushFields(
                  deviceId: deviceId,
                  fircaId: fircaId,
                  updates: {'avatar': url},
                );
                avatarsUploaded++;
              }
              await _localDb.removeSyncOperation(deviceId, op.id);
              break;

            case LocalDatabaseService.opUpsertToothbrush:
              final fircaId = op.payload['firca_id']?.toString() ?? '';
              final updates = op.payload['updates'] is Map
                  ? Map<String, dynamic>.from(op.payload['updates'] as Map)
                  : <String, dynamic>{};
              if (fircaId.isNotEmpty && updates.isNotEmpty) {
                await _ensureRemoteBrushAndUpdate(
                  client: client,
                  deviceId: deviceId,
                  fircaId: fircaId,
                  updates: updates,
                );
                brushesSynced++;
              }
              await _localDb.removeSyncOperation(deviceId, op.id);
              break;

            case LocalDatabaseService.opAddBrushingRecord:
              final fircaId = op.payload['firca_id']?.toString() ?? '';
              final createdAt = op.payload['created_at']?.toString() ?? '';
              final sure = op.payload['sure'] is int
                  ? op.payload['sure'] as int
                  : int.tryParse(op.payload['sure']?.toString() ?? '120') ??
                      120;
              final localId = op.payload['local_id']?.toString();

              if (fircaId.isNotEmpty && createdAt.isNotEmpty) {
                final inserted = await _insertBrushingIfNotExists(
                  client: client,
                  deviceId: deviceId,
                  fircaId: fircaId,
                  durationSeconds: sure,
                  createdAtIso: createdAt,
                );
                if (inserted) recordsSynced++;
                if (localId != null) {
                  await _localDb.markBrushingRecordSynced(deviceId, localId);
                }
              }
              await _localDb.removeSyncOperation(deviceId, op.id);
              break;

            case LocalDatabaseService.opUpsertAppointment:
              final appointment = DentalAppointment.fromJson(op.payload);
              await client
                  .from('dis_randevulari')
                  .upsert(appointment.toSupabaseJson(deviceId));
              appointmentsSynced++;
              await _localDb.removeSyncOperation(deviceId, op.id);
              break;

            case LocalDatabaseService.opDeleteAppointment:
              final apptId = op.payload['id']?.toString() ?? '';
              if (apptId.isNotEmpty) {
                await client
                    .from('dis_randevulari')
                    .delete()
                    .eq('id', apptId)
                    .eq('cihaz_id', deviceId);
                appointmentsSynced++;
              }
              await _localDb.removeSyncOperation(deviceId, op.id);
              break;

            case LocalDatabaseService.opDeleteToothbrush:
              final fircaId = op.payload['firca_id']?.toString() ?? '';
              if (fircaId.isNotEmpty) {
                await client
                    .from('fircalama_kayitlari')
                    .delete()
                    .eq('cihaz_id', deviceId)
                    .eq('firca_id', fircaId);
                await client
                    .from('dis_fircalari')
                    .delete()
                    .eq('cihaz_id', deviceId)
                    .eq('firca_id', fircaId);
                brushesSynced++;
              }
              await _localDb.removeSyncOperation(deviceId, op.id);
              break;

            default:
              await _localDb.removeSyncOperation(deviceId, op.id);
          }
        } catch (e) {
          debugPrint('SyncService queue op failed (${op.type}): $e');
          // Ağ koptuysa kalan işlemleri sonraki denemeye bırak
          if (!await hasInternetConnection()) break;
        }
      }

      if (brushesSynced + recordsSynced + avatarsUploaded + appointmentsSynced >
          0) {
        final now = DateTime.now();
        await DeviceConfigService.setLastSyncTime(now);
        _lastSyncTime = now;
      }
    } finally {
      _pendingCount = await _localDb.getPendingCount(deviceId);
      _isSyncing = false;
      notifyListeners();
    }

    return SyncReport(
      brushesSynced: brushesSynced,
      recordsSynced: recordsSynced,
      avatarsUploaded: avatarsUploaded,
      appointmentsSynced: appointmentsSynced,
    );
  }

  /// Yereldeki TÜM verileri (profiller, yerel avatarlar, fırçalama kayıtları, randevular)
  /// Supabase'e aktarır. Hem Yerel Mod hem Supabase Modunda manuel olarak çağrılabilir.
  Future<SyncReport> pushAllLocalDataToSupabase() async {
    if (!await DeviceConfigService.hasKvkkConsent()) {
      throw Exception(
        'KVKK onayı verilmedi. Supabase senkronizasyonu için önce KVKK onayı verin.',
      );
    }
    if (!await hasInternetConnection()) {
      throw Exception('İnternet bağlantısı bulunamadı.');
    }

    final deviceId = await DeviceConfigService.getDeviceId();
    // 1. Önce bekleyen kuyruktaki işlemleri (silme vb.) çalıştır
    final queueReport = await _processPendingQueue(deviceId);

    _isSyncing = true;
    notifyListeners();

    int brushesSynced = queueReport.brushesSynced;
    int recordsSynced = queueReport.recordsSynced;
    int avatarsUploaded = queueReport.avatarsUploaded;
    int appointmentsSynced = queueReport.appointmentsSynced;

    try {
      await _supabaseService.ensureInitialized();
      final client = _supabaseService.remoteClient;

      // 2. Tüm yerel fırçaları ve yerel avatarları Supabase'e gönder
      final localBrushes = await _localDb.getRawToothbrushes(deviceId);
      for (final row in localBrushes) {
        final fircaId = row['firca_id']?.toString() ?? '';
        if (fircaId.isEmpty) continue;

        String? avatarVal = row['avatar']?.toString();
        if (isLocalAvatarPath(avatarVal) && File(avatarVal!).existsSync()) {
          final uploadedUrl = await _uploadAvatarDirect(
            client,
            File(avatarVal),
            fircaId,
          );
          avatarVal = uploadedUrl;
          await _localDb.updateToothbrushFields(
            deviceId: deviceId,
            fircaId: fircaId,
            updates: {'avatar': uploadedUrl},
          );
          avatarsUploaded++;
        }

        final updates = <String, dynamic>{
          if (row['kullanici_adi'] != null)
            'kullanici_adi': row['kullanici_adi'],
          if (row['yenilenme_tarihi'] != null)
            'yenilenme_tarihi': row['yenilenme_tarihi'],
          if (row['yenilenme_zamani'] != null)
            'yenilenme_zamani': row['yenilenme_zamani'].toString(),
          if (avatarVal != null && avatarVal.isNotEmpty) 'avatar': avatarVal,
          if (row['maskot_adi'] != null) 'maskot_adi': row['maskot_adi'],
          if (row['rol'] != null) 'rol': row['rol'],
          if (row['maskot_goster'] is bool)
            'maskot_goster': row['maskot_goster'],
          if (row['avatar_config'] is Map)
            'avatar_config': row['avatar_config'],
        };

        await _ensureRemoteBrushAndUpdate(
          client: client,
          deviceId: deviceId,
          fircaId: fircaId,
          updates: updates,
        );
        brushesSynced++;
      }

      // 3. Henüz senkronize edilmemiş fırçalama kayıtlarını Supabase'e gönder
      final localRecords = await _localDb.getRawBrushingRecords(deviceId);
      for (final rec in localRecords) {
        final alreadySynced = rec['_synced'] == true;
        if (alreadySynced) continue;

        final fircaId = rec['firca_id']?.toString() ?? '';
        final createdAt = rec['created_at']?.toString() ?? '';
        final sure = rec['sure'] is int
            ? rec['sure'] as int
            : int.tryParse(rec['sure']?.toString() ?? '120') ?? 120;
        final localId = rec['id']?.toString();
        if (fircaId.isEmpty || createdAt.isEmpty) continue;

        final inserted = await _insertBrushingIfNotExists(
          client: client,
          deviceId: deviceId,
          fircaId: fircaId,
          durationSeconds: sure,
          createdAtIso: createdAt,
        );
        if (inserted) recordsSynced++;
        if (localId != null) {
          await _localDb.markBrushingRecordSynced(deviceId, localId);
        }
      }

      // 4. Yerel dişçi randevularını Supabase'e gönder
      final localAppointments =
          await _appointmentService.getLocalAppointments();
      for (final appt in localAppointments) {
        await client
            .from('dis_randevulari')
            .upsert(appt.toSupabaseJson(deviceId));
        appointmentsSynced++;
      }

      await _localDb.clearSyncQueue(deviceId);
      final now = DateTime.now();
      await DeviceConfigService.setLastSyncTime(now);
      _lastSyncTime = now;
    } finally {
      _pendingCount = await _localDb.getPendingCount(deviceId);
      _isSyncing = false;
      notifyListeners();
    }

    return SyncReport(
      brushesSynced: brushesSynced,
      recordsSynced: recordsSynced,
      avatarsUploaded: avatarsUploaded,
      appointmentsSynced: appointmentsSynced,
    );
  }

  /// Supabase'deki tüm verileri (profiller, fırçalama kayıtları, randevular)
  /// çevrimdışı kullanım için yerel veritabanına indirir.
  Future<SyncReport> pullFromSupabaseToLocal() async {
    if (!await hasInternetConnection()) {
      throw Exception('İnternet bağlantısı bulunamadı.');
    }

    final deviceId = await DeviceConfigService.getDeviceId();
    _isSyncing = true;
    notifyListeners();

    int brushesCount = 0;
    int recordsCount = 0;
    int appointmentsCount = 0;

    try {
      await _supabaseService.ensureInitialized();
      final client = _supabaseService.remoteClient;

      final brushesRes = await client
          .from('dis_fircalari')
          .select()
          .eq('cihaz_id', deviceId)
          .order('id', ascending: true);
      final brushRows = (brushesRes as List<dynamic>)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      await _localDb.mergeRemoteToothbrushes(deviceId, brushRows);
      // Tüm kullanıcı avatar görsellerini çevrimdışı kullanım için cihaza indir
      await _localDb.cacheAllRemoteAvatars(deviceId);
      brushesCount = brushRows.length;

      final recordsRes = await client
          .from('fircalama_kayitlari')
          .select()
          .eq('cihaz_id', deviceId)
          .order('created_at', ascending: true);
      final recordRows = (recordsRes as List<dynamic>)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      await _localDb.mergeRemoteBrushingRecords(
        deviceId: deviceId,
        remoteRows: recordRows,
      );
      recordsCount = recordRows.length;

      try {
        final remoteAppointments =
            await _supabaseService.getDentalAppointments(targetDeviceId: deviceId);
        await _appointmentService.saveLocalAppointments(remoteAppointments);
        appointmentsCount = remoteAppointments.length;
      } catch (e) {
        debugPrint('Pull appointments skipped: $e');
      }

      final now = DateTime.now();
      await DeviceConfigService.setLastSyncTime(now);
      _lastSyncTime = now;
    } finally {
      _pendingCount = await _localDb.getPendingCount(deviceId);
      _isSyncing = false;
      notifyListeners();
    }

    return SyncReport(
      brushesSynced: brushesCount,
      recordsSynced: recordsCount,
      appointmentsSynced: appointmentsCount,
    );
  }

  Future<String> _uploadAvatarDirect(
    SupabaseClient client,
    File imageFile,
    String brushId,
  ) async {
    final uid = client.auth.currentUser?.id;
    if (uid == null || uid.isEmpty) {
      throw Exception('Avatar senkronizasyonu için aktif oturum gereklidir.');
    }
    final fileExt = imageFile.path.contains('.')
        ? imageFile.path.split('.').last
        : 'png';
    final fileName =
        '${brushId}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    final filePath = '$uid/$fileName';

    await client.storage.from('brush_avatars').upload(
          filePath,
          imageFile,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
        );
    return client.storage
        .from('brush_avatars')
        .createSignedUrl(filePath, 60 * 60 * 24 * 365);
  }

  Future<void> _ensureRemoteBrushAndUpdate({
    required SupabaseClient client,
    required String deviceId,
    required String fircaId,
    required Map<String, dynamic> updates,
  }) async {
    final existing = await client
        .from('dis_fircalari')
        .select('id')
        .eq('cihaz_id', deviceId)
        .eq('firca_id', fircaId)
        .limit(1);

    if (existing.isNotEmpty) {
      final remoteId = existing.first['id'];
      if (updates.isNotEmpty) {
        await client
            .from('dis_fircalari')
            .update(updates)
            .eq('id', remoteId)
            .eq('cihaz_id', deviceId);
      }
      return;
    }

    int nextId = 1;
    try {
      final maxRes = await client
          .from('dis_fircalari')
          .select('id')
          .order('id', ascending: false)
          .limit(1);
      if (maxRes.isNotEmpty && maxRes.first['id'] != null) {
        nextId = (int.tryParse(maxRes.first['id'].toString()) ?? 0) + 1;
      }
    } catch (_) {}

    final now = DateTime.now();
    final renewalDate = now.add(
      const Duration(days: Toothbrush.defaultRenewalPeriodDays),
    );
    final renewalDateStr =
        '${renewalDate.day.toString().padLeft(2, '0')}.${renewalDate.month.toString().padLeft(2, '0')}.${renewalDate.year}';

    await client.from('dis_fircalari').insert({
      'id': nextId,
      'cihaz_id': deviceId,
      'firca_id': fircaId,
      'kullanici_adi': '',
      'yenilenme_tarihi': renewalDateStr,
      'yenilenme_zamani': '${Toothbrush.defaultRenewalPeriodDays}',
      'created_at': now.toIso8601String(),
      ...updates,
    });
  }

  Future<bool> _insertBrushingIfNotExists({
    required SupabaseClient client,
    required String deviceId,
    required String fircaId,
    required int durationSeconds,
    required String createdAtIso,
  }) async {
    final existing = await client
        .from('fircalama_kayitlari')
        .select('id')
        .eq('cihaz_id', deviceId)
        .eq('firca_id', fircaId)
        .eq('created_at', createdAtIso)
        .limit(1);

    if (existing.isNotEmpty) return false;

    await client.from('fircalama_kayitlari').insert({
      'cihaz_id': deviceId,
      'firca_id': fircaId,
      'sure': durationSeconds,
      'created_at': createdAtIso,
    });
    return true;
  }

  @override
  void dispose() {
    _autoSyncTimer?.cancel();
    super.dispose();
  }
}
