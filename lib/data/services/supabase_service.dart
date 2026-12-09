import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/device_config_service.dart';
import '../models/brushing_record.dart';
import '../models/dental_appointment.dart';
import '../models/social_user.dart';
import '../models/toothbrush.dart';
import '../models/family_member_score.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient? _customClient;
  String? _currentDeviceId;

  SupabaseClient get _client => _customClient ?? Supabase.instance.client;

  void updateClient(String url, String anonKey, {String? deviceId}) {
    _customClient = SupabaseClient(url, anonKey);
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
    final clientToTest = (url != null && anonKey != null && url.isNotEmpty && anonKey.isNotEmpty)
        ? SupabaseClient(url, anonKey)
        : _client;

    final targetDeviceId = deviceId ?? await _getDeviceId();

    var query = clientToTest.from('dis_fircalari').select();
    if (targetDeviceId.isNotEmpty) {
      query = query.eq('cihaz_id', targetDeviceId);
    }
    await query.limit(1);
  }

  Future<List<BrushingRecord>> getBrushingRecords({
    required String brushId,
    required DateTime month,
  }) async {
    final startOfMonth = DateTime(month.year, month.month, 1);
    final endOfMonth = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    final deviceId = await _getDeviceId();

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
      return data.map((json) => BrushingRecord.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching records: $e');
      return [];
    }
  }

  Future<List<BrushingRecord>> getAllRecordsForBrush(String brushId) async {
    final deviceId = await _getDeviceId();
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
      return data.map((json) => BrushingRecord.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching all records for brush: $e');
      return [];
    }
  }

  /// Seçili kullanıcı (firca_id) için yeni bir fırçalama kaydını veritabanına ekler.
  Future<void> addBrushingRecord({
    required String brushId,
    required int durationSeconds,
    DateTime? brushedAt,
  }) async {
    await _checkKvkkConsent();
    final deviceId = await _getDeviceId();
    final timestamp = (brushedAt ?? DateTime.now()).toUtc().toIso8601String();

    final payload = <String, dynamic>{
      'firca_id': brushId,
      'sure': durationSeconds,
      'created_at': timestamp,
      if (deviceId.isNotEmpty) 'cihaz_id': deviceId,
    };

    await _client.from('fircalama_kayitlari').insert(payload);
  }

  Future<List<BrushingRecord>> getAllRecordsForDevice({String? deviceId}) async {
    final targetDeviceId = deviceId ?? await _getDeviceId();
    try {
      var query = _client.from('fircalama_kayitlari').select();

      if (targetDeviceId.isNotEmpty) {
        query = query.eq('cihaz_id', targetDeviceId);
      }

      final response = await query.order('created_at', ascending: true);

      final List<dynamic> data = response as List<dynamic>;
      return data.map((json) => BrushingRecord.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching all records for device: $e');
      return [];
    }
  }

  Future<void> linkBrushToUser(String userId, String brushId) async {
    // No-op for now
  }

  Future<List<SocialUser>> getSocialUsers() async {
    final deviceId = await _getDeviceId();
    try {
      var query = _client.from('dis_fircalari').select();

      if (deviceId.isNotEmpty) {
        query = query.eq('cihaz_id', deviceId);
      }

      final response = await query;

      final inactiveSet = await DeviceConfigService.getInactiveBrushIds(deviceId);

      final List<dynamic> data = response as List<dynamic>;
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
        if (json is Map && json['maskot_goster'] is bool) {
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
      return users;
    } catch (e) {
      debugPrint('Error fetching social users: $e');
      return [];
    }
  }

  Future<List<BrushingRecord>> getLast7DaysRecords(String brushId) async {
    final deviceId = await _getDeviceId();
    final now = DateTime.now();
    // Bugün dahil tam 7 takvim günü (6 gün önce 00:00 -> şimdi)
    final sixDaysAgo = now.subtract(const Duration(days: 6));
    final startDate =
        DateTime(sixDaysAgo.year, sixDaysAgo.month, sixDaysAgo.day);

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
      return data.map((json) => BrushingRecord.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error fetching last 7 days records: $e');
      return [];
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
        final Map<String, int> dayCountMap = {};

        for (final r in records) {
          final local = r.createdAt.toLocal();
          final dayKey =
              '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
          dayCountMap[dayKey] = (dayCountMap[dayKey] ?? 0) + 1;
        }

        // Adil puanlama: Günde en fazla 2 fırçalama puanlanır (+15/fırçalama),
        // günde 2 kez tamamlanan günlere +10 bonus.
        int countedBrushings = 0;
        for (final count in dayCountMap.values) {
          final effectiveCount = count > 2 ? 2 : count;
          countedBrushings += effectiveCount;
          totalScore += effectiveCount * 15;
          if (effectiveCount >= 2) {
            totalScore += 10;
          }
        }

        // Son 7 gündeki aktif gün sayısı
        final activeDays = dayCountMap.keys.length;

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

  Future<Toothbrush?> getToothbrushDetails(String brushId) async {
    debugPrint('Fetching toothbrush details for brushId: $brushId');
    final deviceId = await _getDeviceId();
    try {
      var query = _client
          .from('dis_fircalari')
          .select()
          .eq('firca_id', brushId);

      if (deviceId.isNotEmpty) {
        query = query.eq('cihaz_id', deviceId);
      }

      final response = await query.single();

      debugPrint('Toothbrush details response: $response');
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
      debugPrint('Error fetching toothbrush details: $e');
      return null;
    }
  }

  /// Belirtilen cihaz ID'si için veritabanını kontrol eder.
  /// 5 adet fırça (Firca1, Firca2, Firca3, Firca4, Firca5) yoksa eksik olanları
  /// kullanici_adi boş olacak şekilde dis_fircalari tablosuna ekler.
  Future<void> ensureDeviceToothbrushesExist(String deviceId) async {
    final cleanDeviceId = deviceId.trim();
    if (cleanDeviceId.isEmpty) return;

    try {
      final response = await _client
          .from('dis_fircalari')
          .select('firca_id')
          .eq('cihaz_id', cleanDeviceId);

      final List<dynamic> existingList = response as List<dynamic>;
      final Set<String> existingBrushIds = existingList
          .map((item) => item['firca_id']?.toString() ?? '')
          .toSet();

      final requiredBrushes = ['Firca1', 'Firca2', 'Firca3', 'Firca4', 'Firca5'];
      final missingBrushes = requiredBrushes
          .where((brushId) => !existingBrushIds.contains(brushId))
          .toList();

      if (missingBrushes.isNotEmpty) {
        debugPrint('Adding ${missingBrushes.length} missing brushes for device: $cleanDeviceId');
        
        // En yüksek ID'yi bularak primary key çakışmalarını önleyelim
        int nextId = 1;
        try {
          final maxIdRes = await _client
              .from('dis_fircalari')
              .select('id')
              .order('id', ascending: false)
              .limit(1);
          if (maxIdRes.isNotEmpty && maxIdRes.first['id'] != null) {
            nextId = (int.tryParse(maxIdRes.first['id'].toString()) ?? 0) + 1;
          }
        } catch (e) {
          debugPrint('Error finding max id: $e');
        }

        final now = DateTime.now();
        final renewalDate = now.add(
          const Duration(days: Toothbrush.defaultRenewalPeriodDays),
        );
        final renewalDateStr = '${renewalDate.day.toString().padLeft(2, '0')}.${renewalDate.month.toString().padLeft(2, '0')}.${renewalDate.year}';

        final newRecords = missingBrushes.map((brushId) {
          return {
            'id': nextId++,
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

  Future<List<Toothbrush>> getAllToothbrushes({String? targetDeviceId}) async {
    final deviceId = targetDeviceId ?? await _getDeviceId();
    try {
      if (deviceId.isNotEmpty) {
        await ensureDeviceToothbrushesExist(deviceId);
      }

      var query = _client.from('dis_fircalari').select();

      if (deviceId.isNotEmpty) {
        query = query.eq('cihaz_id', deviceId);
      }

      final response = await query.order('id', ascending: true);

      final inactiveSet = await DeviceConfigService.getInactiveBrushIds(deviceId);

      final List<dynamic> data = response as List<dynamic>;
      // Veritabanında hâlâ 180 gün (6 ay) kayıtlı fırçaları 120 güne (4 ay) çek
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

      final List<Toothbrush> result = [];
      for (final json in data) {
        final brush = Toothbrush.fromJson(json);
        final isActive = !inactiveSet.contains(brush.fircaId);
        String? resolvedRole = brush.role;
        if (resolvedRole != null && resolvedRole.trim().isNotEmpty) {
          await DeviceConfigService.setBrushRole(deviceId, brush.fircaId, resolvedRole);
        } else {
          resolvedRole = await DeviceConfigService.getBrushRole(deviceId, brush.fircaId);
        }
        bool resolvedShowMascot = brush.showMascot;
        if (json is Map && json['maskot_goster'] is bool) {
          resolvedShowMascot = json['maskot_goster'] as bool;
          await DeviceConfigService.setBrushShowMascot(
            deviceId,
            brush.fircaId,
            resolvedShowMascot,
          );
        } else {
          resolvedShowMascot =
              await DeviceConfigService.getBrushShowMascot(deviceId, brush.fircaId) ??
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
      return result;
    } catch (e) {
      debugPrint('Error fetching all toothbrushes: $e');
      return [];
    }
  }

  Future<void> updateToothbrushRenewalDate(String id, DateTime newDate) async {
    try {
      await _checkKvkkConsent();
      // Format as DD.MM.YYYY to match existing data format
      final dateStr = '${newDate.day.toString().padLeft(2, '0')}.${newDate.month.toString().padLeft(2, '0')}.${newDate.year}';
      
      await _client
          .from('dis_fircalari')
          .update({
            'yenilenme_tarihi': dateStr,
            'yenilenme_zamani': '${Toothbrush.defaultRenewalPeriodDays}',
          })
          .eq('id', id);
          
      debugPrint('Updated renewal date for brush $id to $dateStr');
    } catch (e) {
      debugPrint('Error updating renewal date: $e');
      throw e; // Re-throw to handle in UI
    }
  }

  Future<void> updateToothbrushUserName(String id, String newName) async {
    try {
      await _checkKvkkConsent();
      await _client
          .from('dis_fircalari')
          .update({'kullanici_adi': newName})
          .eq('id', id);
          
      debugPrint('Updated user name for brush $id to $newName');
    } catch (e) {
      debugPrint('Error updating user name: $e');
      throw e;
    }
  }

  Future<void> updateToothbrushUserRole({
    required String id,
    required String fircaId,
    required String? role,
  }) async {
    final deviceId = await _getDeviceId();
    await DeviceConfigService.setBrushRole(deviceId, fircaId, role);
    try {
      await _checkKvkkConsent();
      await _client
          .from('dis_fircalari')
          .update({'rol': role})
          .eq('id', id);
      debugPrint('Updated role for brush $id ($fircaId) to $role');
    } catch (e) {
      debugPrint('Error updating role in Supabase (cached locally): $e');
    }
  }

  Future<void> updateToothbrushShowMascot({
    required String id,
    required String fircaId,
    required bool showMascot,
  }) async {
    final deviceId = await _getDeviceId();
    await DeviceConfigService.setBrushShowMascot(deviceId, fircaId, showMascot);
    try {
      await _checkKvkkConsent();
      await _client
          .from('dis_fircalari')
          .update({'maskot_goster': showMascot})
          .eq('id', id);
      debugPrint('Updated showMascot for brush $id ($fircaId) to $showMascot');
    } catch (e) {
      debugPrint('Error updating showMascot in Supabase (cached locally): $e');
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
    try {
      await _checkKvkkConsent();
      await _client
          .from('dis_fircalari')
          .update({
            'kullanici_adi': newName,
            'rol': role,
          })
          .eq('id', id);
      debugPrint('Updated user profile for brush $id to name=$newName, role=$role');
    } catch (e) {
      debugPrint('Role/profile combined update failed, falling back to name only: $e');
      await updateToothbrushUserName(id, newName);
    }
  }

  Future<String?> uploadBrushAvatar(File imageFile, String brushId) async {
    try {
      await _checkKvkkConsent();
      final fileExt = imageFile.path.split('.').last;
      final fileName = '${brushId}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
      final filePath = 'avatars/$fileName';

      await _client.storage.from('brush_avatars').upload(
            filePath,
            imageFile,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
          );

      final imageUrl = _client.storage.from('brush_avatars').getPublicUrl(filePath);
      debugPrint('Uploaded avatar: $imageUrl');
      return imageUrl;
    } catch (e) {
      debugPrint('Error uploading avatar: $e');
      throw Exception('Upload failed: $e');
    }
  }

  Future<void> updateToothbrushAvatar(String id, String avatarUrl) async {
    try {
      await _checkKvkkConsent();
      await _client
          .from('dis_fircalari')
          .update({'avatar': avatarUrl})
          .eq('id', id);
          
      debugPrint('Updated avatar for brush $id to $avatarUrl');
    } catch (e) {
      debugPrint('Error updating avatar: $e');
      throw e;
    }
  }

  Future<void> updateToothbrushMascotName({
    required String brushId,
    required String mascotName,
    String? id,
  }) async {
    final deviceId = await _getDeviceId();
    try {
      await _checkKvkkConsent();
      if (id != null && id.isNotEmpty) {
        await _client
            .from('dis_fircalari')
            .update({'maskot_adi': mascotName})
            .eq('id', id);
      } else {
        var query = _client
            .from('dis_fircalari')
            .update({'maskot_adi': mascotName})
            .eq('firca_id', brushId);

        if (deviceId.isNotEmpty) {
          query = query.eq('cihaz_id', deviceId);
        }

        await query;
      }
      debugPrint('Updated mascot name for brush $brushId to $mascotName');
    } catch (e) {
      debugPrint('Error updating mascot name in Supabase: $e');
    }
  }

  // --- Diş Randevuları (dis_randevulari) ---

  Future<List<DentalAppointment>> getDentalAppointments({
    String? targetDeviceId,
  }) async {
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
    await _checkKvkkConsent();
    final deviceId = (targetDeviceId ?? await _getDeviceId()).trim();
    var query = _client.from('dis_randevulari').delete().eq('id', id);
    if (deviceId.isNotEmpty) {
      query = query.eq('cihaz_id', deviceId);
    }
    await query;
  }
}
