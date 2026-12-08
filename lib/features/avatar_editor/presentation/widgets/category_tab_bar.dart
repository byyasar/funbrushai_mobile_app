import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/avatar_category.dart';

class CategoryTabBar extends StatelessWidget {
  final AvatarCategory activeCategory;
  final ValueChanged<AvatarCategory> onCategorySelected;

  const CategoryTabBar({
    super.key,
    required this.activeCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: AvatarCategory.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = AvatarCategory.values[index];
          final isSelected = category == activeCategory;

          return Material(
            color: isSelected
                ? AppColors.primary
                : (isDark ? AppColors.cardDark : AppColors.inputFillLight),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () => onCategorySelected(category),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      category.icon,
                      size: 17,
                      color: isSelected
                          ? Colors.white
                          : (isDark
                              ? AppColors.secondaryTextDark
                              : AppColors.secondaryTextLight),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      category.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : (isDark ? AppColors.textDark : AppColors.textLight),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
