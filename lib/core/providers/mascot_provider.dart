import 'dart:convert';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/mascot_item.dart';
import '../../data/models/mascot_model.dart';
import '../../data/models/brushing_record.dart';
import '../../data/services/supabase_service.dart';
import '../utils/brushing_day_classifier.dart';

class MascotProvider extends ChangeNotifier {
  static const String _defaultStorageKey = 'funbrush_mascot_data_v1';
  
  String? _activeBrushId;
  final Map<String, MascotModel> _mascotsByBrush = {};
  List<MascotItem> _recentUnlockedItems = [];

  String? get activeBrushId => _activeBrushId;
  MascotModel get mascot => getMascotForBrush(_activeBrushId);
  List<MascotItem> get recentUnlockedItems => _recentUnlockedItems;

  List<MascotItem> consumeRecentUnlockedItems() {
    if (_recentUnlockedItems.isEmpty) return const [];
    final items = List<MascotItem>.from(_recentUnlockedItems);
    _recentUnlockedItems = [];
    return items;
  }

  MascotProvider() {
    _loadFromPrefs();
  }

  String _sanitizeKey(String? brushId) {
    if (brushId == null || brushId.trim().isEmpty) {
      return 'default';
    }
    return brushId.trim();
  }

  String _storageKey(String sanitizedKey) {
    if (sanitizedKey == 'default') {
      return _defaultStorageKey;
    }
    return '${_defaultStorageKey}_$sanitizedKey';
  }

  MascotModel getMascotForBrush(String? brushId) {
    final key = _sanitizeKey(brushId);
    return _mascotsByBrush[key] ?? const MascotModel();
  }

  void setActiveBrushId(String? brushId) {
    _activeBrushId = brushId;
    notifyListeners();
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Varsayılan anahtarı yükle
      final defaultJson = prefs.getString(_defaultStorageKey);
      if (defaultJson != null) {
        final Map<String, dynamic> data = jsonDecode(defaultJson);
        _mascotsByBrush['default'] = MascotModel.fromJson(data);
      } else {
        _mascotsByBrush['default'] = MascotModel(
          lastBrushedAt: DateTime.now().subtract(const Duration(hours: 4)),
        );
      }

      // Kullanıcı/fırça bazlı anahtarları tara ve belleğe yükle
      final prefix = '${_defaultStorageKey}_';
      final allKeys = prefs.getKeys().where((k) => k.startsWith(prefix));
      for (final storageKey in allKeys) {
        final jsonStr = prefs.getString(storageKey);
        if (jsonStr != null) {
          final Map<String, dynamic> data = jsonDecode(jsonStr);
          final brushKey = storageKey.substring(prefix.length);
          _mascotsByBrush[brushKey] = MascotModel.fromJson(data);
        }
      }

      _recalculateStats();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading mascot data: $e');
    }
  }

  Future<void> _saveToPrefs(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final target = _mascotsByBrush[key];
      if (target != null) {
        final jsonString = jsonEncode(target.toJson());
        await prefs.setString(_storageKey(key), jsonString);
      }
    } catch (e) {
      debugPrint('Error saving mascot data for $key: $e');
    }
  }

  /// Belirli bir fırça için maskotu SharedPreferences veya varsayılandan yükler
  Future<void> loadForBrush(String? brushId, {List<BrushingRecord>? records, String? initialName}) async {
    _activeBrushId = brushId;
    final key = _sanitizeKey(brushId);

    if (!_mascotsByBrush.containsKey(key)) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final jsonString = prefs.getString(_storageKey(key));
        if (jsonString != null) {
          final Map<String, dynamic> data = jsonDecode(jsonString);
          _mascotsByBrush[key] = MascotModel.fromJson(data);
        } else {
          _mascotsByBrush[key] = MascotModel(
            customName: (initialName != null && initialName.trim().isNotEmpty)
                ? initialName.trim()
                : 'mascot.default_name'.tr(),
            lastBrushedAt: DateTime.now().subtract(const Duration(hours: 4)),
          );
        }
      } catch (e) {
        debugPrint('Error loading mascot for brush $brushId: $e');
        _mascotsByBrush[key] = const MascotModel();
      }
    }

    // Veritabanından gelen isim varsa ve yerelde farklıysa güncelle
    if (initialName != null && initialName.trim().isNotEmpty) {
      final current = getMascotForBrush(brushId);
      if (current.customName != initialName.trim()) {
        _mascotsByBrush[key] = current.copyWith(customName: initialName.trim());
        await _saveToPrefs(key);
      }
    }

    if (records != null) {
      await syncWithBrushingRecords(records, brushId: brushId);
    } else {
      _recalculateStats(brushId: brushId);
      notifyListeners();
    }
  }

  /// Zaman geçtikçe mutluluk ve hijyeni doğal olarak azaltan hesaplama
  void _recalculateStats({String? brushId}) {
    final targetBrushId = brushId ?? _activeBrushId;
    final key = _sanitizeKey(targetBrushId);
    final targetMascot = getMascotForBrush(targetBrushId);

    if (targetMascot.lastBrushedAt == null) return;
    
    final elapsedHours = DateTime.now().difference(targetMascot.lastBrushedAt!).inMinutes / 60.0;
    
    double calculatedHygiene;
    if (elapsedHours <= 2.0) {
      calculatedHygiene = 100.0;
    } else if (elapsedHours <= 10.0) {
      calculatedHygiene = 100.0 - ((elapsedHours - 2.0) * 4.0);
    } else if (elapsedHours <= 20.0) {
      calculatedHygiene = 68.0 - ((elapsedHours - 10.0) * 3.5);
    } else {
      calculatedHygiene = (33.0 - ((elapsedHours - 20.0) * 1.0)).clamp(10.0, 33.0);
    }

    // Kümülatif düşüşü önlemek için sabit taban (90) üzerinden hesapla
    double calculatedHappiness = 90.0;
    if (elapsedHours > 8.0) {
      calculatedHappiness -= (elapsedHours - 8.0) * 2.5;
    }
    if (calculatedHygiene < 30.0) {
      calculatedHappiness -= 10.0;
    }

    _mascotsByBrush[key] = targetMascot.copyWith(
      hygiene: calculatedHygiene.round().clamp(10, 100),
      happiness: calculatedHappiness.round().clamp(10, 100),
    );
  }

  /// Veritabanındaki gerçek fırçalama kayıtlarına göre maskot durumunu senkronize eder
  Future<void> syncWithBrushingRecords(List<BrushingRecord> records, {String? brushId}) async {
    final targetBrushId = brushId ?? _activeBrushId;
    final key = _sanitizeKey(targetBrushId);

    if (!_mascotsByBrush.containsKey(key)) {
      await loadForBrush(targetBrushId);
    }
    final currentMascot = getMascotForBrush(targetBrushId);

    if (records.isEmpty) {
      _mascotsByBrush[key] = currentMascot.copyWith(
        xp: 0,
        streakDays: 0,
      );
      _recalculateStats(brushId: targetBrushId);
      notifyListeners();
      return;
    }

    // Kayıtları tarihe göre sırala (en eski -> en yeni)
    final sortedRecords = List<BrushingRecord>.from(records)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final lastRecord = sortedRecords.last;
    final lastBrushedAt = lastRecord.createdAt.toLocal();
    final now = DateTime.now();

    // Mantıksal gün (04:00 - 03:59) bazında geçerli oturum sayılarını grupla
    final classifiedAll = BrushingDayClassifier.classifyByDay(sortedRecords);
    final Map<DateTime, int> dailyCounts = {
      for (final e in classifiedAll.entries) e.key: e.value.effectiveSessionCount,
    };

    // Seviye, XP ve seri hesabı: sıfırlama tarihi varsa sadece sonrasındaki kayıtları say
    final resetAt = currentMascot.levelResetAt;
    final levelRecords = resetAt == null
        ? sortedRecords
        : sortedRecords
            .where((r) => r.createdAt.toLocal().isAfter(resetAt))
            .toList();

    final classifiedLevel = BrushingDayClassifier.classifyByDay(levelRecords);
    final Map<DateTime, int> levelDailyCounts = {
      for (final e in classifiedLevel.entries)
        e.key: e.value.effectiveSessionCount,
    };

    final uniqueDays = levelDailyCounts.keys.toList()..sort();

    // Güncel ardışık seri (streak) hesapla
    final logicalToday = BrushingDayClassifier.logicalDateOf(now);
    int streak = 0;
    if (uniqueDays.isNotEmpty) {
      final yesterday = logicalToday.subtract(const Duration(days: 1));

      final lastDay = uniqueDays.last;
      if (lastDay == logicalToday || lastDay == yesterday) {
        streak = 1;
        for (int i = uniqueDays.length - 1; i > 0; i--) {
          final diff = uniqueDays[i].difference(uniqueDays[i - 1]).inDays;
          if (diff == 1) {
            streak++;
          } else {
            break;
          }
        }
      }
    }

    // Tüm zamanların en uzun ardışık serisini (maxStreak) hesapla
    int bestStreak = uniqueDays.isNotEmpty ? 1 : 0;
    int runningStreak = uniqueDays.isNotEmpty ? 1 : 0;
    for (int i = 1; i < uniqueDays.length; i++) {
      final diff = uniqueDays[i].difference(uniqueDays[i - 1]).inDays;
      if (diff == 1) {
        runningStreak++;
        if (runningStreak > bestStreak) bestStreak = runningStreak;
      } else {
        runningStreak = 1;
      }
    }
    final int maxStreak = bestStreak > currentMascot.maxStreak
        ? bestStreak
        : currentMascot.maxStreak;

    // Adil XP hesabı: Günde en fazla 2 fırçalama XP kazandırır (100 XP / seans)
    int totalXp = 0;
    for (final count in levelDailyCounts.values) {
      final effective = count > 2 ? 2 : count;
      totalXp += effective * 100;
    }

    // Kilit açma kontrolü (geçmişte kazanılan rekor seri korunur)
    final int effectiveStreakForUnlock = maxStreak > streak ? maxStreak : streak;
    final List<String> currentUnlocked = List.from(currentMascot.unlockedItemIds);
    final List<MascotItem> newlyUnlocked = [];
    for (final item in MascotItem.allItems) {
      if (!currentUnlocked.contains(item.id)) {
        final streakCondition =
            item.requiredStreak == 0 || effectiveStreakForUnlock >= item.requiredStreak;
        final xpCondition = item.requiredXp == 0 || totalXp >= item.requiredXp;
        if (streakCondition && xpCondition) {
          currentUnlocked.add(item.id);
          newlyUnlocked.add(item);
        }
      }
    }
    if (newlyUnlocked.isNotEmpty) {
      _recentUnlockedItems = newlyUnlocked;
    }

    // --- TEMİZLİK (HİJYEN) HESABI (Pürüzsüz sürekli eğri) ---
    final elapsedMinutes = now.difference(lastBrushedAt).inMinutes;
    final elapsedHours = (elapsedMinutes < 0 ? 0 : elapsedMinutes) / 60.0;

    double calculatedHygiene;
    if (elapsedHours <= 2.0) {
      calculatedHygiene = 100.0;
    } else if (elapsedHours <= 10.0) {
      calculatedHygiene = 100.0 - ((elapsedHours - 2.0) * 4.0); // 100 -> 68
    } else if (elapsedHours <= 20.0) {
      calculatedHygiene = 68.0 - ((elapsedHours - 10.0) * 3.5); // 68 -> 33
    } else if (elapsedHours <= 36.0) {
      calculatedHygiene = 33.0 - ((elapsedHours - 20.0) * 1.4375); // 33 -> 10
    } else {
      calculatedHygiene = 10.0;
    }
    final int finalHygiene = calculatedHygiene.round().clamp(10, 100);

    // --- MUTLULUK HESABI ---
    final int todayCount = dailyCounts[logicalToday] ?? 0;
    double calculatedHappiness = 40.0;

    if (todayCount >= 2) {
      calculatedHappiness = 95.0;
    } else if (todayCount == 1) {
      calculatedHappiness = 75.0;
      if (elapsedHours <= 4.0) {
        calculatedHappiness += 10.0;
      }
    } else {
      if (elapsedHours <= 14.0) {
        calculatedHappiness = 55.0;
      } else if (elapsedHours <= 24.0) {
        calculatedHappiness = 40.0;
      } else {
        calculatedHappiness = 20.0;
      }
    }

    if (streak >= 7) {
      calculatedHappiness += 10.0;
    } else if (streak >= 3) {
      calculatedHappiness += 5.0;
    }

    if (finalHygiene <= 25) {
      calculatedHappiness -= 20.0;
    } else if (finalHygiene <= 45) {
      calculatedHappiness -= 10.0;
    }

    final int finalHappiness = calculatedHappiness.round().clamp(10, 100);

    // Kişiye özel customName korunur
    _mascotsByBrush[key] = currentMascot.copyWith(
      lastBrushedAt: lastBrushedAt,
      streakDays: streak,
      maxStreak: maxStreak,
      xp: totalXp,
      hygiene: finalHygiene,
      happiness: finalHappiness,
      unlockedItemIds: currentUnlocked,
    );

    await _saveToPrefs(key);
    notifyListeners();
  }

  /// Çocuk dişini fırçaladığında çağrılır (Tamagotchi besleme/temizleme)
  Future<List<MascotItem>> recordBrushing({String? brushId}) async {
    final targetBrushId = brushId ?? _activeBrushId;
    final key = _sanitizeKey(targetBrushId);
    final currentMascot = getMascotForBrush(targetBrushId);

    final now = DateTime.now();
    int newStreak = currentMascot.streakDays;

    if (currentMascot.lastBrushedAt != null) {
      final logicalNow = BrushingDayClassifier.logicalDateOf(now);
      final logicalLast =
          BrushingDayClassifier.logicalDateOf(currentMascot.lastBrushedAt!);
      final diffDays = logicalNow.difference(logicalLast).inDays;
      if (diffDays == 1) {
        newStreak += 1;
      } else if (diffDays > 1) {
        newStreak = 1;
      }
    } else {
      newStreak = 1;
    }

    final newXp = currentMascot.xp + 100;
    final List<String> currentUnlocked = List.from(currentMascot.unlockedItemIds);
    final List<MascotItem> newlyUnlocked = [];

    // Kilit açma kontrolü
    for (final item in MascotItem.allItems) {
      if (!currentUnlocked.contains(item.id)) {
        final streakCondition = item.requiredStreak == 0 || newStreak >= item.requiredStreak;
        final xpCondition = item.requiredXp == 0 || newXp >= item.requiredXp;
        if (streakCondition && xpCondition) {
          currentUnlocked.add(item.id);
          newlyUnlocked.add(item);
        }
      }
    }

    _recentUnlockedItems = newlyUnlocked;
    _mascotsByBrush[key] = currentMascot.copyWith(
      happiness: 100,
      hygiene: 100,
      xp: newXp,
      streakDays: newStreak,
      lastBrushedAt: now,
      unlockedItemIds: currentUnlocked,
    );

    await _saveToPrefs(key);
    notifyListeners();
    return newlyUnlocked;
  }

  /// Aksesuar kuşanma
  Future<void> equipItem(MascotItem item, {String? brushId}) async {
    final targetBrushId = brushId ?? _activeBrushId;
    final key = _sanitizeKey(targetBrushId);
    final currentMascot = getMascotForBrush(targetBrushId);

    if (!currentMascot.unlockedItemIds.contains(item.id)) return;

    MascotModel updated = currentMascot;
    switch (item.category) {
      case MascotItemCategory.hat:
        updated = currentMascot.copyWith(equippedHatId: item.id);
        break;
      case MascotItemCategory.costume:
        updated = currentMascot.copyWith(equippedCostumeId: item.id);
        break;
      case MascotItemCategory.tool:
        updated = currentMascot.copyWith(equippedToolId: item.id);
        break;
    }

    _mascotsByBrush[key] = updated;
    await _saveToPrefs(key);
    notifyListeners();
  }

  /// İsim değiştirme (Kişiye/fırçaya özel ve Supabase ile senkronize)
  Future<void> setCustomName(String name, {String? brushId}) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return;
    final targetBrushId = brushId ?? _activeBrushId;
    final key = _sanitizeKey(targetBrushId);

    if (!_mascotsByBrush.containsKey(key)) {
      await loadForBrush(targetBrushId);
    }

    final currentMascot = getMascotForBrush(targetBrushId);
    _mascotsByBrush[key] = currentMascot.copyWith(customName: trimmedName);
    await _saveToPrefs(key);
    notifyListeners();

    // Veritabanına kaydet
    if (targetBrushId != null && targetBrushId.isNotEmpty && targetBrushId != 'default') {
      try {
        await SupabaseService().updateToothbrushMascotName(
          brushId: targetBrushId,
          mascotName: trimmedName,
        );
      } catch (e) {
        debugPrint('Supabase mascot name update skipped or failed: $e');
      }
    }
  }

  /// Seçili fırça/kullanıcı için maskot seviyesini, XP'sini, serisini ve açılan eşyaları sıfırlar.
  /// Gerçek diş fırçalama geçmişi korunur; sadece sıfırlama anından sonraki kayıtlar yeni XP kazandırır.
  Future<void> resetLevel({String? brushId}) async {
    final targetBrushId = brushId ?? _activeBrushId;
    final key = _sanitizeKey(targetBrushId);

    if (!_mascotsByBrush.containsKey(key)) {
      await loadForBrush(targetBrushId);
    }

    final currentMascot = getMascotForBrush(targetBrushId);
    const defaultUnlocked = [
      'hat_none',
      'hat_cap',
      'costume_none',
      'costume_cape',
      'tool_none',
      'tool_sparkle_brush',
    ];

    _mascotsByBrush[key] = currentMascot.copyWith(
      xp: 0,
      streakDays: 0,
      maxStreak: 0,
      equippedHatId: 'hat_cap',
      equippedCostumeId: 'costume_cape',
      equippedToolId: 'tool_sparkle_brush',
      unlockedItemIds: defaultUnlocked,
      levelResetAt: DateTime.now(),
    );

    _recentUnlockedItems = [];
    await _saveToPrefs(key);
    notifyListeners();
  }

  void clearRecentUnlocked() {
    _recentUnlockedItems = [];
    notifyListeners();
  }
}
