import 'dart:io';

class SocialUser {
  final String id;
  final String name;
  final String avatarUrl;
  final String brushId;
  final int currentStreak;
  final String? mascotName;
  final String? role; // 'ebeveyn' | 'cocuk' | null
  final bool showMascot;

  SocialUser({
    required this.id,
    required this.name,
    required this.avatarUrl,
    required this.brushId,
    this.currentStreak = 0,
    this.mascotName,
    this.role,
    this.showMascot = true,
  });

  SocialUser copyWith({
    String? id,
    String? name,
    String? avatarUrl,
    String? brushId,
    int? currentStreak,
    String? mascotName,
    String? role,
    bool? showMascot,
  }) {
    return SocialUser(
      id: id ?? this.id,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      brushId: brushId ?? this.brushId,
      currentStreak: currentStreak ?? this.currentStreak,
      mascotName: mascotName ?? this.mascotName,
      role: role ?? this.role,
      showMascot: showMascot ?? this.showMascot,
    );
  }

  factory SocialUser.fromJson(Map<String, dynamic> json) {
    final localAvatarPath = json['local_avatar_path']?.toString();
    final hasLocalAvatar = localAvatarPath != null &&
        localAvatarPath.isNotEmpty &&
        File(localAvatarPath).existsSync();
    final resolvedAvatar = hasLocalAvatar
        ? localAvatarPath
        : (json['avatar']?.toString() ??
            json['resim_url']?.toString() ??
            '');

    return SocialUser(
      id: json['id'].toString(),
      name: json['kullanici_adi'] ?? json['ad_soyad'] ?? 'Unknown User',
      avatarUrl: resolvedAvatar,
      brushId: json['firca_id']?.toString() ?? '',
      currentStreak: json['seri_gun'] ?? 0,
      mascotName: json['maskot_adi']?.toString(),
      role: json['rol']?.toString(),
      showMascot: json['maskot_goster'] != false,
    );
  }
}
