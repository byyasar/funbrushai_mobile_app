import 'avatar_category.dart';

/// Avatarı oluşturan tek bir görsel parça tanımı.
class AvatarLayerItem {
  final String id;
  final String label;
  final AvatarCategory category;
  final String assetPath;
  final int zIndex;
  final String? svgTemplate;

  const AvatarLayerItem({
    required this.id,
    required this.label,
    required this.category,
    required this.assetPath,
    required this.zIndex,
    this.svgTemplate,
  });
}
