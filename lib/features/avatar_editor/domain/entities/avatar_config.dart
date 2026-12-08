import 'package:flutter/material.dart';

/// Değişmez (immutable) avatar konfigürasyon durumu.
class AvatarConfig {
  final String faceId;
  final String hairId;
  final String eyesId;
  final String mouthId;
  final String clothingId;
  final String accessoryId;
  final String backgroundId;

  final Color skinColor;
  final Color hairColor;
  final Color eyeColor;
  final Color clothingColor;
  final Color accessoryColor;
  final Color backgroundColor;

  const AvatarConfig({
    this.faceId = 'face_oval',
    this.hairId = 'hair_short',
    this.eyesId = 'eyes_normal',
    this.mouthId = 'mouth_smile',
    this.clothingId = 'cloth_tshirt',
    this.accessoryId = 'acc_none',
    this.backgroundId = 'bg_solid',
    this.skinColor = const Color(0xFFFBD5B8),
    this.hairColor = const Color(0xFF3F2A1D),
    this.eyeColor = const Color(0xFF1E293B),
    this.clothingColor = const Color(0xFF2563EB),
    this.accessoryColor = const Color(0xFF334155),
    this.backgroundColor = const Color(0xFFDBEAFE),
  });

  AvatarConfig copyWith({
    String? faceId,
    String? hairId,
    String? eyesId,
    String? mouthId,
    String? clothingId,
    String? accessoryId,
    String? backgroundId,
    Color? skinColor,
    Color? hairColor,
    Color? eyeColor,
    Color? clothingColor,
    Color? accessoryColor,
    Color? backgroundColor,
  }) {
    return AvatarConfig(
      faceId: faceId ?? this.faceId,
      hairId: hairId ?? this.hairId,
      eyesId: eyesId ?? this.eyesId,
      mouthId: mouthId ?? this.mouthId,
      clothingId: clothingId ?? this.clothingId,
      accessoryId: accessoryId ?? this.accessoryId,
      backgroundId: backgroundId ?? this.backgroundId,
      skinColor: skinColor ?? this.skinColor,
      hairColor: hairColor ?? this.hairColor,
      eyeColor: eyeColor ?? this.eyeColor,
      clothingColor: clothingColor ?? this.clothingColor,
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
        other.accessoryId == accessoryId &&
        other.backgroundId == backgroundId &&
        other.skinColor == skinColor &&
        other.hairColor == hairColor &&
        other.eyeColor == eyeColor &&
        other.clothingColor == clothingColor &&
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
        accessoryId,
        backgroundId,
        skinColor,
        hairColor,
        eyeColor,
        clothingColor,
        accessoryColor,
        backgroundColor,
      );
}
