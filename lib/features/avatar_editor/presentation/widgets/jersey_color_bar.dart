import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/avatar_palettes.dart';

/// Forma sekmesine özel çift renk seçici:
/// 1) Tek dokunuşlu hazır takım renk kombinleri
/// 2) 1. Renk / 2. Renk seçici + Renkleri Değiştir (⇄) + 12 canlı renk paleti
class JerseyColorBar extends StatefulWidget {
  final Color primaryColor;
  final Color secondaryColor;
  final ValueChanged<Color> onPrimaryChanged;
  final ValueChanged<Color> onSecondaryChanged;
  final void Function(Color primary, Color secondary) onPresetSelected;
  final VoidCallback onSwapColors;

  const JerseyColorBar({
    super.key,
    required this.primaryColor,
    required this.secondaryColor,
    required this.onPrimaryChanged,
    required this.onSecondaryChanged,
    required this.onPresetSelected,
    required this.onSwapColors,
  });

  @override
  State<JerseyColorBar> createState() => _JerseyColorBarState();
}

class _JerseyColorBarState extends State<JerseyColorBar> {
  bool _editingSecondary = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor =
        _editingSecondary ? widget.secondaryColor : widget.primaryColor;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Üst satır: 1. Renk / 2. Renk seçici + Swap + Hızlı Takım Presetleri
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _buildSlotPill(
                label: 'avatar.jersey_color_1'.tr(),
                color: widget.primaryColor,
                selected: !_editingSecondary,
                isDark: isDark,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _editingSecondary = false);
                },
              ),
              const SizedBox(width: 6),
              _buildSwapButton(isDark),
              const SizedBox(width: 6),
              _buildSlotPill(
                label: 'avatar.jersey_color_2'.tr(),
                color: widget.secondaryColor,
                selected: _editingSecondary,
                isDark: isDark,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _editingSecondary = true);
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Container(
                  width: 1,
                  color: isDark
                      ? AppColors.borderDark.withValues(alpha: 0.6)
                      : AppColors.borderLight,
                ),
              ),
              ...AvatarPalettes.jerseyPresets.map((preset) {
                final isMatch =
                    preset.primary.toARGB32() == widget.primaryColor.toARGB32() &&
                        preset.secondary.toARGB32() ==
                            widget.secondaryColor.toARGB32();
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Tooltip(
                    message: preset.name.tr(),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onPresetSelected(
                          preset.primary,
                          preset.secondary,
                        );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 32,
                        height: 32,
                        padding: EdgeInsets.all(isMatch ? 2.5 : 1.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isMatch
                                ? AppColors.primary
                                : (isDark
                                    ? Colors.white.withValues(alpha: 0.24)
                                    : Colors.black.withValues(alpha: 0.14)),
                            width: isMatch ? 2.2 : 1.2,
                          ),
                          boxShadow: isMatch
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.35),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: ClipOval(
                          child: Row(
                            children: [
                              Expanded(child: Container(color: preset.primary)),
                              Expanded(
                                child: Container(color: preset.secondary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Alt satır: Seçili slot (1. Renk veya 2. Renk) için 12 canlı forma rengi
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: AvatarPalettes.jerseyColors.length,
            separatorBuilder: (_, __) => const SizedBox(width: 9),
            itemBuilder: (context, index) {
              final color = AvatarPalettes.jerseyColors[index];
              final isSelected = color.toARGB32() == activeColor.toARGB32();
              final isLightSwatch = color.computeLuminance() > 0.72;

              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  if (_editingSecondary) {
                    widget.onSecondaryChanged(color);
                  } else {
                    widget.onPrimaryChanged(color);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: isSelected ? 34 : 30,
                  height: isSelected ? 34 : 30,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.26)
                              : Colors.black.withValues(alpha: 0.14)),
                      width: isSelected ? 2.5 : 1.2,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: isSelected
                      ? Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: isLightSwatch
                              ? const Color(0xFF0F172A)
                              : Colors.white,
                        )
                      : null,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSlotPill({
    required String label,
    required Color color,
    required bool selected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: isDark ? 0.24 : 0.12)
              : (isDark ? AppColors.inputFillDark : AppColors.inputFillLight),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : (isDark
                    ? AppColors.borderDark.withValues(alpha: 0.5)
                    : AppColors.borderLight),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.35)
                      : Colors.black.withValues(alpha: 0.18),
                  width: 1,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected
                    ? (isDark ? AppColors.primaryLight : AppColors.primary)
                    : (isDark ? AppColors.textDark : AppColors.textLight),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwapButton(bool isDark) {
    return Tooltip(
      message: 'avatar.swap_colors'.tr(),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onSwapColors();
        },
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
            shape: BoxShape.circle,
            border: Border.all(
              color: isDark
                  ? AppColors.borderDark.withValues(alpha: 0.55)
                  : AppColors.borderLight,
            ),
          ),
          child: Icon(
            Icons.swap_horiz_rounded,
            size: 18,
            color: isDark ? AppColors.primaryLight : AppColors.primary,
          ),
        ),
      ),
    );
  }
}
