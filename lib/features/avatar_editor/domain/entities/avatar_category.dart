import 'package:flutter/material.dart';

enum AvatarCategory {
  face,
  hair,
  eyes,
  mouth,
  clothing,
  accessory,
  background,
}

extension AvatarCategoryX on AvatarCategory {
  String get label {
    switch (this) {
      case AvatarCategory.face:
        return 'Yüz';
      case AvatarCategory.hair:
        return 'Saç';
      case AvatarCategory.eyes:
        return 'Göz';
      case AvatarCategory.mouth:
        return 'İfade';
      case AvatarCategory.clothing:
        return 'Kıyafet';
      case AvatarCategory.accessory:
        return 'Aksesuar';
      case AvatarCategory.background:
        return 'Arka Plan';
    }
  }

  IconData get icon {
    switch (this) {
      case AvatarCategory.face:
        return Icons.face_rounded;
      case AvatarCategory.hair:
        return Icons.content_cut_rounded;
      case AvatarCategory.eyes:
        return Icons.visibility_rounded;
      case AvatarCategory.mouth:
        return Icons.sentiment_satisfied_alt_rounded;
      case AvatarCategory.clothing:
        return Icons.checkroom_rounded;
      case AvatarCategory.accessory:
        return Icons.auto_awesome_rounded;
      case AvatarCategory.background:
        return Icons.palette_rounded;
    }
  }

  bool get supportsColorPalette {
    switch (this) {
      case AvatarCategory.mouth:
        return false;
      default:
        return true;
    }
  }
}
