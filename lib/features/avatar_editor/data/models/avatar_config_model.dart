import 'dart:convert';
import '../../../../core/constants/avatar_palettes.dart';
import '../../domain/entities/avatar_config.dart';

class AvatarConfigModel extends AvatarConfig {
  const AvatarConfigModel({
    super.faceId,
    super.hairId,
    super.eyesId,
    super.mouthId,
    super.clothingId,
    super.jerseyId,
    super.accessoryId,
    super.backgroundId,
    super.skinColor,
    super.hairColor,
    super.eyeColor,
    super.clothingColor,
    super.jerseyPrimaryColor,
    super.jerseySecondaryColor,
    super.accessoryColor,
    super.backgroundColor,
  });

  factory AvatarConfigModel.fromEntity(AvatarConfig entity) {
    return AvatarConfigModel(
      faceId: entity.faceId,
      hairId: entity.hairId,
      eyesId: entity.eyesId,
      mouthId: entity.mouthId,
      clothingId: entity.clothingId,
      jerseyId: entity.jerseyId,
      accessoryId: entity.accessoryId,
      backgroundId: entity.backgroundId,
      skinColor: entity.skinColor,
      hairColor: entity.hairColor,
      eyeColor: entity.eyeColor,
      clothingColor: entity.clothingColor,
      jerseyPrimaryColor: entity.jerseyPrimaryColor,
      jerseySecondaryColor: entity.jerseySecondaryColor,
      accessoryColor: entity.accessoryColor,
      backgroundColor: entity.backgroundColor,
    );
  }

  Map<String, dynamic> toJson() => {
        'faceId': faceId,
        'hairId': hairId,
        'eyesId': eyesId,
        'mouthId': mouthId,
        'clothingId': clothingId,
        'jerseyId': jerseyId,
        'accessoryId': accessoryId,
        'backgroundId': backgroundId,
        'skinColor': AvatarPalettes.colorToHex(skinColor),
        'hairColor': AvatarPalettes.colorToHex(hairColor),
        'eyeColor': AvatarPalettes.colorToHex(eyeColor),
        'clothingColor': AvatarPalettes.colorToHex(clothingColor),
        'jerseyPrimaryColor': AvatarPalettes.colorToHex(jerseyPrimaryColor),
        'jerseySecondaryColor': AvatarPalettes.colorToHex(jerseySecondaryColor),
        'accessoryColor': AvatarPalettes.colorToHex(accessoryColor),
        'backgroundColor': AvatarPalettes.colorToHex(backgroundColor),
      };

  factory AvatarConfigModel.fromJson(Map<String, dynamic> json) {
    const defaults = AvatarConfig();
    return AvatarConfigModel(
      faceId: json['faceId']?.toString() ?? defaults.faceId,
      hairId: json['hairId']?.toString() ?? defaults.hairId,
      eyesId: json['eyesId']?.toString() ?? defaults.eyesId,
      mouthId: json['mouthId']?.toString() ?? defaults.mouthId,
      clothingId: json['clothingId']?.toString() ?? defaults.clothingId,
      jerseyId: json['jerseyId']?.toString() ?? defaults.jerseyId,
      accessoryId: json['accessoryId']?.toString() ?? defaults.accessoryId,
      backgroundId: json['backgroundId']?.toString() ?? defaults.backgroundId,
      skinColor: json['skinColor'] != null
          ? AvatarPalettes.hexToColor(
              json['skinColor'].toString(),
              fallback: defaults.skinColor,
            )
          : defaults.skinColor,
      hairColor: json['hairColor'] != null
          ? AvatarPalettes.hexToColor(
              json['hairColor'].toString(),
              fallback: defaults.hairColor,
            )
          : defaults.hairColor,
      eyeColor: json['eyeColor'] != null
          ? AvatarPalettes.hexToColor(
              json['eyeColor'].toString(),
              fallback: defaults.eyeColor,
            )
          : defaults.eyeColor,
      clothingColor: json['clothingColor'] != null
          ? AvatarPalettes.hexToColor(
              json['clothingColor'].toString(),
              fallback: defaults.clothingColor,
            )
          : defaults.clothingColor,
      jerseyPrimaryColor: json['jerseyPrimaryColor'] != null
          ? AvatarPalettes.hexToColor(
              json['jerseyPrimaryColor'].toString(),
              fallback: defaults.jerseyPrimaryColor,
            )
          : defaults.jerseyPrimaryColor,
      jerseySecondaryColor: json['jerseySecondaryColor'] != null
          ? AvatarPalettes.hexToColor(
              json['jerseySecondaryColor'].toString(),
              fallback: defaults.jerseySecondaryColor,
            )
          : defaults.jerseySecondaryColor,
      accessoryColor: json['accessoryColor'] != null
          ? AvatarPalettes.hexToColor(
              json['accessoryColor'].toString(),
              fallback: defaults.accessoryColor,
            )
          : defaults.accessoryColor,
      backgroundColor: json['backgroundColor'] != null
          ? AvatarPalettes.hexToColor(
              json['backgroundColor'].toString(),
              fallback: defaults.backgroundColor,
            )
          : defaults.backgroundColor,
    );
  }

  String toJsonString() => jsonEncode(toJson());

  factory AvatarConfigModel.fromJsonString(String raw) {
    return AvatarConfigModel.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }
}
