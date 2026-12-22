import 'package:easy_localization/easy_localization.dart';

enum MascotMood {
  sparkling, // 2x/gün, yüksek enerji, etrafta yıldızlar
  happy,     // Son 8 saatte fırçalanmış, mutlu
  sleepy,    // 12-20 saattir fırçalanmamış, yorgun/uykulu
  dirtyMicrobes, // 24+ saattir fırçalanmamış, mikroplar belirdi!
}

class MascotModel {
  final String customName;
  final int happiness; // 0 - 100
  final int hygiene;   // 0 - 100
  final int xp;
  final int streakDays;
  final int maxStreak;
  final String equippedHatId;
  final String equippedCostumeId;
  final String equippedToolId;
  final List<String> unlockedItemIds;
  final DateTime? lastBrushedAt;
  final DateTime? levelResetAt;

  const MascotModel({
    this.customName = 'Pırıl Diş',
    this.happiness = 100,
    this.hygiene = 100,
    this.xp = 0,
    this.streakDays = 0,
    this.maxStreak = 0,
    this.equippedHatId = 'hat_cap',
    this.equippedCostumeId = 'costume_cape',
    this.equippedToolId = 'tool_sparkle_brush',
    this.unlockedItemIds = const ['hat_none', 'hat_cap', 'costume_none', 'costume_cape', 'tool_none', 'tool_sparkle_brush'],
    this.lastBrushedAt,
    this.levelResetAt,
  });

  String get displayName =>
      customName == 'Pırıl Diş' ? 'mascot.default_name'.tr() : customName;

  int get level => (xp / 200).floor() + 1;
  int get xpInCurrentLevel => xp % 200;
  double get levelProgress => (xp % 200) / 200.0;

  MascotMood get mood {
    if (lastBrushedAt == null) {
      return MascotMood.happy;
    }
    final diffHours = DateTime.now().difference(lastBrushedAt!).inHours;

    if (diffHours >= 24 || hygiene <= 30) {
      return MascotMood.dirtyMicrobes;
    } else if (diffHours >= 12 || happiness <= 50) {
      return MascotMood.sleepy;
    } else if (streakDays >= 2 && happiness >= 80) {
      return MascotMood.sparkling;
    } else {
      return MascotMood.happy;
    }
  }

  String get moodMessage {
    switch (mood) {
      case MascotMood.sparkling:
        return 'mascot.mood_sparkling'.tr();
      case MascotMood.happy:
        return 'mascot.mood_happy'.tr();
      case MascotMood.sleepy:
        return 'mascot.mood_sleepy'.tr();
      case MascotMood.dirtyMicrobes:
        return 'mascot.mood_dirty'.tr();
    }
  }

  MascotModel copyWith({
    String? customName,
    int? happiness,
    int? hygiene,
    int? xp,
    int? streakDays,
    int? maxStreak,
    String? equippedHatId,
    String? equippedCostumeId,
    String? equippedToolId,
    List<String>? unlockedItemIds,
    DateTime? lastBrushedAt,
    DateTime? levelResetAt,
    bool clearLevelResetAt = false,
  }) {
    return MascotModel(
      customName: customName ?? this.customName,
      happiness: happiness ?? this.happiness,
      hygiene: hygiene ?? this.hygiene,
      xp: xp ?? this.xp,
      streakDays: streakDays ?? this.streakDays,
      maxStreak: maxStreak ?? this.maxStreak,
      equippedHatId: equippedHatId ?? this.equippedHatId,
      equippedCostumeId: equippedCostumeId ?? this.equippedCostumeId,
      equippedToolId: equippedToolId ?? this.equippedToolId,
      unlockedItemIds: unlockedItemIds ?? this.unlockedItemIds,
      lastBrushedAt: lastBrushedAt ?? this.lastBrushedAt,
      levelResetAt: clearLevelResetAt ? null : (levelResetAt ?? this.levelResetAt),
    );
  }

  Map<String, dynamic> toJson() => {
        'customName': customName,
        'happiness': happiness,
        'hygiene': hygiene,
        'xp': xp,
        'streakDays': streakDays,
        'maxStreak': maxStreak,
        'equippedHatId': equippedHatId,
        'equippedCostumeId': equippedCostumeId,
        'equippedToolId': equippedToolId,
        'unlockedItemIds': unlockedItemIds,
        'lastBrushedAt': lastBrushedAt?.toIso8601String(),
        'levelResetAt': levelResetAt?.toIso8601String(),
      };

  factory MascotModel.fromJson(Map<String, dynamic> json) {
    final rawHatId = json['equippedHatId'] as String? ?? 'hat_cap';
    final safeHatId = rawHatId == 'hat_pirate' ? 'hat_none' : rawHatId;
    final rawUnlocked = (json['unlockedItemIds'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((id) => id != 'hat_pirate')
            .toList() ??
        const [
          'hat_none',
          'hat_cap',
          'costume_none',
          'costume_cape',
          'tool_none',
          'tool_sparkle_brush',
        ];

    return MascotModel(
      customName: json['customName'] as String? ?? 'Pırıl Diş',
      happiness: json['happiness'] as int? ?? 100,
      hygiene: json['hygiene'] as int? ?? 100,
      xp: json['xp'] as int? ?? 0,
      streakDays: json['streakDays'] as int? ?? 0,
      maxStreak: json['maxStreak'] as int? ?? (json['streakDays'] as int? ?? 0),
      equippedHatId: safeHatId,
      equippedCostumeId: json['equippedCostumeId'] as String? ?? 'costume_cape',
      equippedToolId: json['equippedToolId'] as String? ?? 'tool_sparkle_brush',
      unlockedItemIds: rawUnlocked,
      lastBrushedAt: json['lastBrushedAt'] != null
          ? DateTime.tryParse(json['lastBrushedAt'] as String)
          : null,
      levelResetAt: json['levelResetAt'] != null
          ? DateTime.tryParse(json['levelResetAt'] as String)
          : null,
    );
  }
}
