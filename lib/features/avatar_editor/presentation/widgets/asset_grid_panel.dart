import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/avatar_category.dart';
import '../../domain/entities/avatar_config.dart';
import '../../domain/entities/avatar_layer_item.dart';
import 'avatar_preview_canvas.dart';

class AssetGridPanel extends StatelessWidget {
  final List<AvatarLayerItem> items;
  final String selectedItemId;
  final AvatarConfig currentConfig;
  final ValueChanged<AvatarLayerItem> onItemSelected;

  const AssetGridPanel({
    super.key,
    required this.items,
    required this.selectedItemId,
    required this.currentConfig,
    required this.onItemSelected,
  });

  AvatarConfig _previewConfigFor(AvatarLayerItem item) {
    switch (item.category) {
      case AvatarCategory.face:
        return currentConfig.copyWith(faceId: item.id);
      case AvatarCategory.hair:
        return currentConfig.copyWith(hairId: item.id);
      case AvatarCategory.eyes:
        return currentConfig.copyWith(eyesId: item.id);
      case AvatarCategory.mouth:
        return currentConfig.copyWith(mouthId: item.id);
      case AvatarCategory.clothing:
        return currentConfig.copyWith(clothingId: item.id);
      case AvatarCategory.accessory:
        return currentConfig.copyWith(accessoryId: item.id);
      case AvatarCategory.background:
        return currentConfig.copyWith(backgroundId: item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.92,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        final isSelected = item.id == selectedItemId;
        final previewConfig = _previewConfigFor(item);

        return Material(
          color: isSelected
              ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.1)
              : (isDark ? AppColors.cardDark : Colors.white),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => onItemSelected(item),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primary
                      : (isDark
                          ? AppColors.borderDark.withValues(alpha: 0.45)
                          : AppColors.borderLight),
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipOval(
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: CustomPaint(
                        painter: AvatarCompositePainter(config: previewConfig),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isSelected ? AppColors.primary : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
