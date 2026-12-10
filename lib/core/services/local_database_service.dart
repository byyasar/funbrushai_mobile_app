import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../data/models/brushing_record.dart';
import '../../data/models/toothbrush.dart';

class SyncQueueItem {
  final String id;
  final String type;
  final String deviceId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;

  const SyncQueueItem({
    required this.id,
    required this.type,
    required this.deviceId,
    required this.payload,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'deviceId': deviceId,
        'payload': payload,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) => SyncQueueItem(
        id: json['id']?.toString() ?? '',
        type: json['type']?.toString() ?? '',
        deviceId: json['deviceId']?.toString() ?? '',
        payload: json['payload'] is Map
            ? Map<String, dynamic>.from(json['payload'] as Map)
            : <String, dynamic>{},
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now().toUtc(),
      );
}

/// Cihaz içi kalıcı JSON veritabanı, yerel avatar deposu ve çevrimdışı senkronizasyon kuyruğu.
class LocalDatabaseService {
  static final LocalDatabaseService _instance = LocalDatabaseService._internal();
  factory LocalDatabaseService() => _instance;
  LocalDatabaseService._internal();

  static const String opAddBrushingRecord = 'add_brushing_record';
  static const String opUpsertToothbrush = 'upsert_toothbrush';
  static const String opUploadAvatar = 'upload_avatar';
  static const String opUpsertAppointment = 'upsert_appointment';
  static const String opDeleteAppointment = 'delete_appointment';
  static const String opDeleteToothbrush = 'delete_toothbrush';

  String _sanitizeDevice(String deviceId) {
    final cleaned = deviceId.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return cleaned.isEmpty ? 'default' : cleaned;
  }

  Future<Directory> _deviceDir(String deviceId) async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${appDir.path}/local_db/${_sanitizeDevice(deviceId)}');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _file(String deviceId, String name) async {
    final dir = await _deviceDir(deviceId);
    return File('${dir.path}/$name');
  }

  Future<List<Map<String, dynamic>>> _readJsonList(
    String deviceId,
    String fileName,
  ) async {
    try {
      final f = await _file(deviceId, fileName);
      if (!await f.exists()) return [];
      final raw = await f.readAsString();
      if (raw.trim().isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('LocalDatabaseService read error ($fileName): $e');
      return [];
    }
  }

  Future<void> _writeJsonList(
    String deviceId,
    String fileName,
    List<Map<String, dynamic>> items,
  ) async {
    try {
      final f = await _file(deviceId, fileName);
      await f.writeAsString(jsonEncode(items), flush: true);
    } catch (e) {
      debugPrint('LocalDatabaseService write error ($fileName): $e');
    }
  }

  // ==================== DİŞ FIRÇALARI (dis_fircalari) ====================

  Future<List<Map<String, dynamic>>> getRawToothbrushes(String deviceId) async {
    return _readJsonList(deviceId, 'toothbrushes.json');
  }

  Future<List<Toothbrush>> getToothbrushes(String deviceId) async {
    final rows = await getRawToothbrushes(deviceId);
    return rows.map(Toothbrush.fromJson).toList();
  }

  Future<void> saveRawToothbrushes(
    String deviceId,
    List<Map<String, dynamic>> rows,
  ) async {
    await _writeJsonList(deviceId, 'toothbrushes.json', rows);
  }

  Future<Map<String, dynamic>> upsertToothbrushRow(
    String deviceId,
    Map<String, dynamic> row,
  ) async {
    final rows = await getRawToothbrushes(deviceId);
    final fircaId = row['firca_id']?.toString() ?? '';
    final id = row['id']?.toString();

    int idx = -1;
    if (fircaId.isNotEmpty) {
      idx = rows.indexWhere((r) => r['firca_id']?.toString() == fircaId);
    }
    if (idx < 0 && id != null && id.isNotEmpty) {
      idx = rows.indexWhere((r) => r['id']?.toString() == id);
    }

    final merged = <String, dynamic>{
      if (idx >= 0) ...rows[idx],
      ...row,
      'cihaz_id': deviceId,
    };

    if (merged['id'] == null || merged['id'].toString().isEmpty) {
      merged['id'] = 'local_brush_${DateTime.now().millisecondsSinceEpoch}_$fircaId';
    }
    if (merged['baslangic_tarihi'] == null) {
      merged['baslangic_tarihi'] = DateTime.now().toIso8601String();
    }
    if (merged['yenilenme_zamani'] == null) {
      merged['yenilenme_zamani'] = Toothbrush.defaultRenewalPeriodDays;
    }

    if (idx >= 0) {
      rows[idx] = merged;
    } else {
      rows.add(merged);
    }
    await saveRawToothbrushes(deviceId, rows);
    return merged;
  }

  Future<void> updateToothbrushFields({
    required String deviceId,
    String? id,
    String? fircaId,
    required Map<String, dynamic> updates,
  }) async {
    final rows = await getRawToothbrushes(deviceId);
    int idx = -1;
    if (fircaId != null && fircaId.isNotEmpty) {
      idx = rows.indexWhere((r) => r['firca_id']?.toString() == fircaId);
    }
    if (idx < 0 && id != null && id.isNotEmpty) {
      idx = rows.indexWhere((r) => r['id']?.toString() == id);
    }
    if (idx >= 0) {
      rows[idx] = {...rows[idx], ...updates};
      await saveRawToothbrushes(deviceId, rows);
    } else if (fircaId != null && fircaId.isNotEmpty) {
      await upsertToothbrushRow(deviceId, {
        'id': id,
        'firca_id': fircaId,
        ...updates,
      });
    }
  }

  /// Supabase'den çekilen fırçaları yerel önbellekle birleştirir.
  Future<void> mergeRemoteToothbrushes(
    String deviceId,
    List<Map<String, dynamic>> remoteRows,
  ) async {
    final localRows = await getRawToothbrushes(deviceId);
    final queue = await getSyncQueue(deviceId);
    final pendingBrushIds = queue
        .where((q) =>
            q.type == opUpsertToothbrush || q.type == opUploadAvatar)
        .map((q) => q.payload['firca_id']?.toString() ?? '')
        .where((e) => e.isNotEmpty)
        .toSet();

    final Map<String, Map<String, dynamic>> localByFircaId = {};
    for (final l in localRows) {
      final fid = l['firca_id']?.toString() ?? '';
      if (fid.isNotEmpty) {
        localByFircaId[fid] = l;
      }
    }

    final Map<String, Map<String, dynamic>> byFircaId = {};
    for (final r in remoteRows) {
      final fid = r['firca_id']?.toString() ?? '';
      if (fid.isEmpty) continue;
      final copy = Map<String, dynamic>.from(r);
      final existingLocal = localByFircaId[fid];
      if (existingLocal != null) {
        final remoteAvatar = copy['avatar']?.toString() ?? '';
        final cachedUrl = existingLocal['_cached_avatar_url']?.toString() ?? '';
        final cachedPath = existingLocal['local_avatar_path']?.toString() ?? '';
        if (remoteAvatar.isNotEmpty &&
            remoteAvatar == cachedUrl &&
            cachedPath.isNotEmpty &&
            File(cachedPath).existsSync()) {
          copy['local_avatar_path'] = cachedPath;
          copy['_cached_avatar_url'] = cachedUrl;
        }
      }
      byFircaId[fid] = copy;
    }

    // Henüz senkronize edilmemiş yerel değişiklikleri koru
    for (final l in localRows) {
      final fid = l['firca_id']?.toString() ?? '';
      if (fid.isEmpty) continue;
      if (!byFircaId.containsKey(fid) || pendingBrushIds.contains(fid)) {
        byFircaId[fid] = l;
      }
    }

    await saveRawToothbrushes(deviceId, byFircaId.values.toList());
    // Uzak avatar URL'lerini arka planda yerel dosyaya indir
    cacheAllRemoteAvatars(deviceId);
  }

  // ==================== FIRÇALAMA KAYITLARI (fircalama_kayitlari) ====================

  Future<List<Map<String, dynamic>>> getRawBrushingRecords(
    String deviceId,
  ) async {
    return _readJsonList(deviceId, 'brushing_records.json');
  }

  Future<void> saveRawBrushingRecords(
    String deviceId,
    List<Map<String, dynamic>> rows,
  ) async {
    await _writeJsonList(deviceId, 'brushing_records.json', rows);
  }

  Future<Map<String, dynamic>> addBrushingRecord({
    required String deviceId,
    required String brushId,
    required int durationSeconds,
    required DateTime createdAt,
    bool synced = false,
  }) async {
    final rows = await getRawBrushingRecords(deviceId);
    final iso = createdAt.toUtc().toIso8601String();
    final record = <String, dynamic>{
      'id': 'local_rec_${DateTime.now().millisecondsSinceEpoch}_${rows.length}',
      'cihaz_id': deviceId,
      'firca_id': brushId,
      'sure': durationSeconds,
      'created_at': iso,
      '_synced': synced,
    };
    rows.add(record);
    await saveRawBrushingRecords(deviceId, rows);
    return record;
  }

  Future<List<BrushingRecord>> getBrushingRecords({
    required String deviceId,
    String? brushId,
    DateTime? startInclusive,
    DateTime? endInclusive,
  }) async {
    final rows = await getRawBrushingRecords(deviceId);
    final result = <BrushingRecord>[];
    for (final r in rows) {
      if (brushId != null &&
          brushId.isNotEmpty &&
          r['firca_id']?.toString() != brushId) {
        continue;
      }
      try {
        final rec = BrushingRecord.fromJson(r);
        final dt = rec.createdAt.toUtc();
        if (startInclusive != null && dt.isBefore(startInclusive.toUtc())) {
          continue;
        }
        if (endInclusive != null && dt.isAfter(endInclusive.toUtc())) {
          continue;
        }
        result.add(rec);
      } catch (_) {}
    }
    result.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return result;
  }

  /// Supabase'den gelen fırçalama kayıtlarını yerel önbellekle birleştirir
  /// (henüz senkronize edilmemiş yerel kayıtları kaybetmez).
  Future<void> mergeRemoteBrushingRecords({
    required String deviceId,
    required List<Map<String, dynamic>> remoteRows,
    String? brushId,
  }) async {
    final localRows = await getRawBrushingRecords(deviceId);

    String dedupeKey(Map<String, dynamic> r) {
      final fid = r['firca_id']?.toString() ?? '';
      final dt = DateTime.tryParse(r['created_at']?.toString() ?? '')
              ?.toUtc()
              .millisecondsSinceEpoch ??
          0;
      // 2 saniye toleranslı tekillik anahtarı
      return '$fid|${dt ~/ 2000}';
    }

    final Map<String, Map<String, dynamic>> merged = {};

    // Önce başka fırçalara ait veya senkronize edilmemiş yerel kayıtları koru
    for (final l in localRows) {
      final isSameBrush = brushId == null || l['firca_id']?.toString() == brushId;
      final isUnsynced = l['_synced'] == false ||
          (l['id']?.toString().startsWith('local_rec_') ?? false);
      if (!isSameBrush || isUnsynced) {
        merged[dedupeKey(l)] = l;
      }
    }

    // Uzak kayıtları ekle / güncelle
    for (final r in remoteRows) {
      final copy = Map<String, dynamic>.from(r)..['_synced'] = true;
      merged[dedupeKey(copy)] = copy;
    }

    await saveRawBrushingRecords(deviceId, merged.values.toList());
  }

  Future<void> markBrushingRecordSynced(
    String deviceId,
    String localId,
  ) async {
    final rows = await getRawBrushingRecords(deviceId);
    bool changed = false;
    for (int i = 0; i < rows.length; i++) {
      if (rows[i]['id']?.toString() == localId) {
        rows[i]['_synced'] = true;
        changed = true;
      }
    }
    if (changed) {
      await saveRawBrushingRecords(deviceId, rows);
    }
  }

  // ==================== YEREL AVATAR DEPOSU ====================

  Future<String> saveLocalAvatar({
    required File sourceFile,
    required String deviceId,
    required String fircaId,
  }) async {
    final baseDir = await _deviceDir(deviceId);
    final avatarsDir = Directory('${baseDir.path}/local_avatars');
    if (!await avatarsDir.exists()) {
      await avatarsDir.create(recursive: true);
    }
    final cleanBrush = fircaId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final ext = sourceFile.path.contains('.')
        ? sourceFile.path.split('.').last.toLowerCase()
        : 'png';
    final fileName =
        'avatar_${cleanBrush}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final targetPath = '${avatarsDir.path}/$fileName';
    await sourceFile.copy(targetPath);
    return targetPath;
  }

  /// Uzak bir avatar URL'sini (http/https) cihaz içine önbellekler.
  Future<String?> cacheRemoteAvatarToDisk({
    required String deviceId,
    required String fircaId,
    required String remoteUrl,
  }) async {
    final trimmed = remoteUrl.trim();
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return null;
    }
    try {
      final baseDir = await _deviceDir(deviceId);
      final avatarsDir = Directory('${baseDir.path}/local_avatars');
      if (!await avatarsDir.exists()) {
        await avatarsDir.create(recursive: true);
      }

      final cleanBrush = fircaId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final uri = Uri.tryParse(trimmed);
      if (uri == null) return null;

      final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      try {
        final request = await client.getUrl(uri);
        final response = await request.close();
        if (response.statusCode != 200) return null;

        final bytes = await consolidateHttpClientResponseBytes(response);
        if (bytes.isEmpty) return null;

        final ext = uri.path.contains('.')
            ? uri.path.split('.').last.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')
            : 'png';
        final safeExt = (ext.isNotEmpty && ext.length <= 5) ? ext : 'png';
        final fileName =
            'cached_${cleanBrush}_${DateTime.now().millisecondsSinceEpoch}.$safeExt';
        final targetPath = '${avatarsDir.path}/$fileName';
        final file = File(targetPath);
        await file.writeAsBytes(bytes, flush: true);

        // Aynı fırçaya ait eski önbellek dosyalarını diskten temizle
        try {
          final prefixLegacy = 'cached_$cleanBrush.';
          final prefixStamped = 'cached_${cleanBrush}_';
          await for (final entity in avatarsDir.list()) {
            if (entity is File && entity.path != targetPath) {
              final name = entity.uri.pathSegments.last;
              if (name.startsWith(prefixLegacy) ||
                  name.startsWith(prefixStamped)) {
                await entity.delete();
              }
            }
          }
        } catch (_) {}

        return targetPath;
      } finally {
        client.close(force: true);
      }
    } catch (e) {
      debugPrint('LocalDatabaseService avatar cache error ($fircaId): $e');
      return null;
    }
  }

  /// Cihazdaki tüm kullanıcıların uzak avatar URL'lerini yerel dosyalara indirir.
  Future<int> cacheAllRemoteAvatars(String deviceId) async {
    final rows = await getRawToothbrushes(deviceId);
    int downloaded = 0;
    bool changed = false;

    for (int i = 0; i < rows.length; i++) {
      final row = rows[i];
      final fircaId = row['firca_id']?.toString() ?? '';
      final avatarUrl = row['avatar']?.toString() ?? '';
      if (fircaId.isEmpty ||
          (!avatarUrl.startsWith('http://') && !avatarUrl.startsWith('https://'))) {
        continue;
      }

      final cachedUrl = row['_cached_avatar_url']?.toString() ?? '';
      final cachedPath = row['local_avatar_path']?.toString() ?? '';
      if (cachedUrl == avatarUrl &&
          cachedPath.isNotEmpty &&
          File(cachedPath).existsSync()) {
        continue;
      }

      final savedPath = await cacheRemoteAvatarToDisk(
        deviceId: deviceId,
        fircaId: fircaId,
        remoteUrl: avatarUrl,
      );
      if (savedPath != null) {
        rows[i] = {
          ...row,
          'local_avatar_path': savedPath,
          '_cached_avatar_url': avatarUrl,
        };
        downloaded++;
        changed = true;
      }
    }

    if (changed) {
      await saveRawToothbrushes(deviceId, rows);
    }
    return downloaded;
  }

  // ==================== SENKRONİZASYON KUYRUĞU ====================

  Future<List<SyncQueueItem>> getSyncQueue(String deviceId) async {
    final rows = await _readJsonList(deviceId, 'sync_queue.json');
    return rows.map(SyncQueueItem.fromJson).toList();
  }

  Future<void> enqueueSyncOperation({
    required String deviceId,
    required String type,
    required Map<String, dynamic> payload,
  }) async {
    final queue = await getSyncQueue(deviceId);
    final item = SyncQueueItem(
      id: 'q_${DateTime.now().millisecondsSinceEpoch}_${queue.length}',
      type: type,
      deviceId: deviceId,
      payload: payload,
      createdAt: DateTime.now().toUtc(),
    );
    queue.add(item);
    await _writeJsonList(
      deviceId,
      'sync_queue.json',
      queue.map((e) => e.toJson()).toList(),
    );
  }

  Future<void> removeSyncOperation(String deviceId, String opId) async {
    final queue = await getSyncQueue(deviceId);
    queue.removeWhere((e) => e.id == opId);
    await _writeJsonList(
      deviceId,
      'sync_queue.json',
      queue.map((e) => e.toJson()).toList(),
    );
  }

  Future<void> clearSyncQueue(String deviceId) async {
    await _writeJsonList(deviceId, 'sync_queue.json', []);
  }

  Future<int> getPendingCount(String deviceId) async {
    final queue = await getSyncQueue(deviceId);
    return queue.length;
  }

  /// Belirtilen fırçayı, ona ait tüm yerel fırçalama kayıtlarını ve yerel avatar dosyasını kalıcı olarak siler.
  Future<void> deleteToothbrushAndRecords({
    required String deviceId,
    required String fircaId,
  }) async {
    final cleanDevice = deviceId.trim();
    final cleanBrush = fircaId.trim();
    if (cleanDevice.isEmpty || cleanBrush.isEmpty) return;

    // 1. Fırçayı toothbrushes.json'dan sil ve varsa yerel avatar dosyasını kaldır
    final brushes = await _readJsonList(cleanDevice, 'toothbrushes.json');
    for (final row in brushes) {
      if (row['firca_id']?.toString() == cleanBrush) {
        final localAvatar = row['local_avatar_path']?.toString() ?? '';
        final avatarVal = row['avatar']?.toString() ?? '';
        for (final path in [localAvatar, avatarVal]) {
          if (path.isNotEmpty &&
              !path.startsWith('http://') &&
              !path.startsWith('https://')) {
            try {
              final f = File(path);
              if (await f.exists()) {
                await f.delete();
              }
            } catch (_) {}
          }
        }
      }
    }
    brushes.removeWhere((row) => row['firca_id']?.toString() == cleanBrush);
    await _writeJsonList(cleanDevice, 'toothbrushes.json', brushes);

    // 2. Bu fırçaya ait fırçalama kayıtlarını sil
    final records = await _readJsonList(cleanDevice, 'brushing_records.json');
    records.removeWhere((row) => row['firca_id']?.toString() == cleanBrush);
    await _writeJsonList(cleanDevice, 'brushing_records.json', records);

    // 3. Bekleyen kuyrukta bu fırçaya ait eski ekleme/güncelleme işlemlerini temizle
    final queue = await getSyncQueue(cleanDevice);
    queue.removeWhere(
      (op) =>
          op.type != opDeleteToothbrush &&
          op.payload['firca_id']?.toString() == cleanBrush,
    );
    await _writeJsonList(
      cleanDevice,
      'sync_queue.json',
      queue.map((e) => e.toJson()).toList(),
    );
  }

  /// Kullanıcı Local modda varsayılan cihaz ID'sinde (örn. Cihaz1) veri biriktirip
  /// buluta geçerken yeni bir Cihaz ID ile kayıt olursa yerel profilleri ve
  /// fırçalama kayıtlarını hedef cihaza (hedef boşsa) kopyalar.
  Future<void> copyDeviceDataIfTargetEmpty(
    String fromDeviceId,
    String toDeviceId,
  ) async {
    final fromClean = fromDeviceId.trim();
    final toClean = toDeviceId.trim();
    if (fromClean.isEmpty || toClean.isEmpty || fromClean == toClean) return;

    final targetBrushes = await _readJsonList(toClean, 'toothbrushes.json');
    final sourceBrushes = await _readJsonList(fromClean, 'toothbrushes.json');
    if (targetBrushes.isEmpty && sourceBrushes.isEmpty == false) {
      final copiedBrushes = sourceBrushes.map((row) {
        final m = Map<String, dynamic>.from(row);
        m['cihaz_id'] = toClean;
        return m;
      }).toList();
      await _writeJsonList(toClean, 'toothbrushes.json', copiedBrushes);
    }

    final targetRecords = await _readJsonList(toClean, 'brushing_records.json');
    final sourceRecords =
        await _readJsonList(fromClean, 'brushing_records.json');
    if (targetRecords.isEmpty && sourceRecords.isNotEmpty) {
      final copiedRecords = sourceRecords.map((row) {
        final m = Map<String, dynamic>.from(row);
        m['cihaz_id'] = toClean;
        m['synced'] = false;
        return m;
      }).toList();
      await _writeJsonList(toClean, 'brushing_records.json', copiedRecords);
    }
  }
}
