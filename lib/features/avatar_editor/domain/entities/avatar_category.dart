import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

enum AvatarCategory {
  face,
  hair,
  eyes,
  mouth,
  clothing,
  jersey,
  accessory,
  background,
}

extension AvatarCategoryX on AvatarCategory {
  String get label {
    switch (this) {
      case AvatarCategory.face:
        return 'avatar.categories.face'.tr();
      case AvatarCategory.hair:
        return 'avatar.categories.hair'.tr();
      case AvatarCategory.eyes:
        return 'avatar.categories.eyes'.tr();
      case AvatarCategory.mouth:
        return 'avatar.categories.mouth'.tr();
      case AvatarCategory.clothing:
        return 'avatar.categories.clothing'.tr();
      case AvatarCategory.jersey:
        return 'avatar.categories.jersey'.tr();
      case AvatarCategory.accessory:
        return 'avatar.categories.accessory'.tr();
      case AvatarCategory.background:
        return 'avatar.categories.background'.tr();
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
      case AvatarCategory.jersey:
        return Icons.sports_soccer_rounded;
      case AvatarCategory.accessory:
        return Icons.auto_awesome_rounded;
      case AvatarCategory.background:
        return Icons.palette_rounded;
    }
  }

  bool get supportsColorPalette {
    switch (this) {
      case AvatarCategory.mouth:
      case AvatarCategory.jersey:
        return false;
      default:
        return true;
    }
  }
}
