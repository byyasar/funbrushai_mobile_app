import 'package:flutter/material.dart';
import '../constants/avatar_palettes.dart';

/// SVG şablon metinlerindeki renk yer tutucularını (`{{SKIN}}`, `{{HAIR}}`, vb.)
/// dinamik olarak gerçek hex renk kodlarıyla değiştirir.
class SvgColorMapper {
  static const String skinToken = '{{SKIN}}';
  static const String hairToken = '{{HAIR}}';
  static const String eyeToken = '{{EYES}}';
  static const String clothingToken = '{{CLOTHING}}';
  static const String backgroundToken = '{{BG}}';
  static const String accessoryToken = '{{ACCENT}}';

  /// Verilen ham SVG dizesindeki renk etiketlerini boyar.
  static String applyColors(
    String rawSvg, {
    Color? skinColor,
    Color? hairColor,
    Color? eyeColor,
    Color? clothingColor,
    Color? backgroundColor,
    Color? accessoryColor,
  }) {
    String result = rawSvg;
    if (skinColor != null) {
      result = result.replaceAll(skinToken, AvatarPalettes.colorToHex(skinColor));
    }
    if (hairColor != null) {
      result = result.replaceAll(hairToken, AvatarPalettes.colorToHex(hairColor));
    }
    if (eyeColor != null) {
      result = result.replaceAll(eyeToken, AvatarPalettes.colorToHex(eyeColor));
    }
    if (clothingColor != null) {
      result = result.replaceAll(
        clothingToken,
        AvatarPalettes.colorToHex(clothingColor),
      );
    }
    if (backgroundColor != null) {
      result = result.replaceAll(
        backgroundToken,
        AvatarPalettes.colorToHex(backgroundColor),
      );
    }
    if (accessoryColor != null) {
      result = result.replaceAll(
        accessoryToken,
        AvatarPalettes.colorToHex(accessoryColor),
      );
    }
    return result;
  }
}
