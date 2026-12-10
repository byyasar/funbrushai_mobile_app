import 'package:flutter/material.dart';

/// Değişmez (immutable) avatar konfigürasyon durumu.
class AvatarConfig {
  final String faceId;
  final String hairId;
  final String eyesId;
  final String mouthId;
  final String clothingId;
  final String jerseyId;
  final String accessoryId;
  final String backgroundId;

  final Color skinColor;
  final Color hairColor;
  final Color eyeColor;
  final Color clothingColor;
  final Color jerseyPrimaryColor;
  final Color jerseySecondaryColor;
  final Color accessoryColor;
  final Color backgroundColor;

  const AvatarConfig({
    this.faceId = 'face_oval',
    this.hairId = 'hair_short',
    this.eyesId = 'eyes_normal',
    this.mouthId = 'mouth_smile',
    this.clothingId = 'cloth_tshirt',
    this.jerseyId = 'jersey_none',
    this.accessoryId = 'acc_none',
    this.backgroundId = 'bg_solid',
    this.skinColor = const Color(0xFFFBD5B8),
    this.hairColor = const Color(0xFF3F2A1D),
    this.eyeColor = const Color(0xFF1E293B),
    this.clothingColor = const Color(0xFF2563EB),
    this.jerseyPrimaryColor = const Color(0xFFFACC15),
    this.jerseySecondaryColor = const Color(0xFF1E3A8A),
    this.accessoryColor = const Color(0xFF334155),
    this.backgroundColor = const Color(0xFFDBEAFE),
  });

  bool get hasJersey => jerseyId != 'jersey_none' && jerseyId.isNotEmpty;

  AvatarConfig copyWith({
    String? faceId,
    String? hairId,
    String? eyesId,
    String? mouthId,
    String? clothingId,
    String? jerseyId,
    String? accessoryId,
    String? backgroundId,
    Color? skinColor,
    Color? hairColor,
    Color? eyeColor,
    Color? clothingColor,
    Color? jerseyPrimaryColor,
    Color? jerseySecondaryColor,
    Color? accessoryColor,
    Color? backgroundColor,
  }) {
    return AvatarConfig(
      faceId: faceId ?? this.faceId,
      hairId: hairId ?? this.hairId,
      eyesId: eyesId ?? this.eyesId,
      mouthId: mouthId ?? this.mouthId,
      clothingId: clothingId ?? this.clothingId,
      jerseyId: jerseyId ?? this.jerseyId,
      accessoryId: accessoryId ?? this.accessoryId,
      backgroundId: backgroundId ?? this.backgroundId,
      skinColor: skinColor ?? this.skinColor,
      hairColor: hairColor ?? this.hairColor,
      eyeColor: eyeColor ?? this.eyeColor,
      clothingColor: clothingColor ?? this.clothingColor,
      jerseyPrimaryColor: jerseyPrimaryColor ?? this.jerseyPrimaryColor,
      jerseySecondaryColor: jerseySecondaryColor ?? this.jerseySecondaryColor,
      accessoryColor: accessoryColor ?? this.accessoryColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AvatarConfig &&
        other.faceId == faceId &&
        other.hairId == hairId &&
        other.eyesId == eyesId &&
        other.mouthId == mouthId &&
        other.clothingId == clothingId &&
        other.jerseyId == jerseyId &&
        other.accessoryId == accessoryId &&
        other.backgroundId == backgroundId &&
        other.skinColor == skinColor &&
        other.hairColor == hairColor &&
        other.eyeColor == eyeColor &&
        other.clothingColor == clothingColor &&
        other.jerseyPrimaryColor == jerseyPrimaryColor &&
        other.jerseySecondaryColor == jerseySecondaryColor &&
        other.accessoryColor == accessoryColor &&
        other.backgroundColor == backgroundColor;
  }

  @override
  int get hashCode => Object.hash(
        faceId,
        hairId,
        eyesId,
        mouthId,
        clothingId,
        jerseyId,
        accessoryId,
        backgroundId,
        skinColor,
        hairColor,
        eyeColor,
        clothingColor,
        jerseyPrimaryColor,
        jerseySecondaryColor,
        accessoryColor,
        backgroundColor,
      );
}
