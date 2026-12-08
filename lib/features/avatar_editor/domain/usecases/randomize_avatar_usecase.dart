import 'dart:math';
import '../../../../core/constants/avatar_palettes.dart';
import '../entities/avatar_category.dart';
import '../entities/avatar_config.dart';
import '../repositories/avatar_repository.dart';

/// Uyumlu ve estetik kombinasyonlar üreten akıllı rastgeleleştirme use case'i.
class RandomizeAvatarUseCase {
  final AvatarRepository _repository;
  final Random _random;

  RandomizeAvatarUseCase(this._repository, {Random? random})
      : _random = random ?? Random();

  AvatarConfig call() {
    T pick<T>(List<T> items) => items[_random.nextInt(items.length)];

    final faces = _repository.getItemsByCategory(AvatarCategory.face);
    final hairs = _repository.getItemsByCategory(AvatarCategory.hair);
    final eyes = _repository.getItemsByCategory(AvatarCategory.eyes);
    final mouths = _repository.getItemsByCategory(AvatarCategory.mouth);
    final clothings = _repository.getItemsByCategory(AvatarCategory.clothing);
    final accessories = _repository.getItemsByCategory(AvatarCategory.accessory);
    final backgrounds =
        _repository.getItemsByCategory(AvatarCategory.background);

    // %40 olasılıkla aksesuar ekle, %60 sade bırak
    final selectedAccessory = _random.nextDouble() < 0.45
        ? pick(accessories)
        : accessories.first;

    return AvatarConfig(
      faceId: pick(faces).id,
      hairId: pick(hairs).id,
      eyesId: pick(eyes).id,
      mouthId: pick(mouths).id,
      clothingId: pick(clothings).id,
      accessoryId: selectedAccessory.id,
      backgroundId: pick(backgrounds).id,
      skinColor: pick(AvatarPalettes.skinTones),
      hairColor: pick(AvatarPalettes.hairColors),
      eyeColor: pick(AvatarPalettes.eyeColors),
      clothingColor: pick(AvatarPalettes.clothingColors),
      accessoryColor: pick(AvatarPalettes.accessoryColors),
      backgroundColor: pick(AvatarPalettes.backgroundColors),
    );
  }
}
