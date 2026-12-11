import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
        return currentConfig.copyWith(
          clothingId: item.id,
          jerseyId: 'jersey_none',
        );
      case AvatarCategory.jersey:
        return currentConfig.copyWith(jerseyId: item.id);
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
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 142,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.88,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        final isSelected = item.id == selectedItemId;
        final previewConfig = _previewConfigFor(item);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.09)
                : (isDark ? AppColors.inputFillDark : Colors.white),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : (isDark
                      ? AppColors.borderDark.withValues(alpha: 0.45)
                      : AppColors.borderLight),
              width: isSelected ? 2 : 1,
            ),
            boxShadow: [
              if (isSelected)
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: isDark ? 0.26 : 0.16),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              else
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.12 : 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onItemSelected(item);
              },
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
                    child: Column(
                      children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final double diameter = (math.min(
                                        constraints.maxWidth,
                                        constraints.maxHeight,
                                      ) *
                                      0.92)
                                  .clamp(48.0, 140.0);
                              final double innerSize = (diameter - 8.0)
                                  .clamp(40.0, 132.0);
                              return Center(
                                child: Container(
                                  width: diameter,
                                  height: diameter,
                                  padding: const EdgeInsets.all(2.5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.primary
                                              .withValues(alpha: 0.65)
                                          : (isDark
                                              ? Colors.white
                                                  .withValues(alpha: 0.10)
                                              : Colors.black
                                                  .withValues(alpha: 0.06)),
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: SizedBox(
                                      width: innerSize,
                                      height: innerSize,
                                      child: CustomPaint(
                                        painter: AvatarCompositePainter(
                                          config: previewConfig,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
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
                                isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected
                                ? AppColors.primary
                                : (isDark
                                    ? AppColors.textDark
                                    : AppColors.textLight),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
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
