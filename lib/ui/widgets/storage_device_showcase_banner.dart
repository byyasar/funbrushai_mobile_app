import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Çoklu cihaz (Supabase) seçim kartında "Cihaz'a sahip olan kullanıcılar için"
/// bilgisini ve akıllı cihaz görselini gösteren vurgulu vitrin kutusu.
class StorageDeviceShowcaseBanner extends StatelessWidget {
  final bool isDark;
  final bool isSelected;
  final bool compact;
  final String? badgeText;
  final String? noteText;

  const StorageDeviceShowcaseBanner({
    super.key,
    required this.isDark,
    this.isSelected = false,
    this.compact = false,
    this.badgeText,
    this.noteText,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedBadge = badgeText ?? 'storage.device_owners_badge'.tr();
    final resolvedNote = noteText ?? 'storage.device_owners_note'.tr();

    final padding = compact
        ? const EdgeInsets.fromLTRB(10, 8, 8, 8)
        : const EdgeInsets.fromLTRB(12, 10, 10, 10);
    final borderRadius = BorderRadius.circular(compact ? 13 : 16);

    final gradientColors = isDark
        ? (isSelected
            ? [
                AppColors.primary.withValues(alpha: 0.18),
                AppColors.primaryLight.withValues(alpha: 0.27),
              ]
            : [
                AppColors.primary.withValues(alpha: 0.11),
                AppColors.primaryLight.withValues(alpha: 0.18),
              ])
        : (isSelected
            ? const [Color(0xFFE6F0FF), Color(0xFFD2E5FF)]
            : const [Color(0xFFF2F7FF), Color(0xFFE3EEFF)]);

    final borderColor = isDark
        ? AppColors.primaryLight.withValues(alpha: isSelected ? 0.52 : 0.26)
        : AppColors.primary.withValues(alpha: isSelected ? 0.48 : 0.24);
    final borderWidth = isSelected ? 1.3 : 1.0;

    final eyebrowColor = isDark
        ? (isSelected ? const Color(0xFF80D8FF) : AppColors.primaryLight)
        : (isSelected ? AppColors.primaryDark : AppColors.primary);

    final noteColor = isDark
        ? (isSelected ? Colors.white : AppColors.textDark)
        : (isSelected ? AppColors.primaryDark : AppColors.textLight);

    final platterColor = isDark
        ? (isSelected ? const Color(0xFFF0F6FC) : const Color(0xFFEAF2FA))
        : Colors.white;

    final platterBorderColor = isDark
        ? (isSelected
            ? AppColors.primaryLight.withValues(alpha: 0.55)
            : Colors.white.withValues(alpha: 0.28))
        : AppColors.primary.withValues(alpha: isSelected ? 0.36 : 0.18);
    final platterBorderWidth = isSelected ? (isDark ? 1.2 : 1.1) : 1.0;

    final platterShadow = isDark
        ? BoxShadow(
            color: Colors.black.withValues(alpha: isSelected ? 0.32 : 0.26),
            blurRadius: isSelected ? 10 : 8,
            offset: const Offset(0, 3),
          )
        : BoxShadow(
            color: AppColors.primary.withValues(alpha: isSelected ? 0.18 : 0.10),
            blurRadius: isSelected ? 10 : 8,
            offset: const Offset(0, 3),
          );

    final decoration = BoxDecoration(
      borderRadius: borderRadius,
      gradient: LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: gradientColors,
      ),
      border: Border.all(
        color: borderColor,
        width: borderWidth,
      ),
    );

    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.memory_rounded,
                    size: compact ? 11.5 : 13,
                    color: eyebrowColor,
                  ),
                  SizedBox(width: compact ? 4 : 4.5),
                  Flexible(
                    child: Text(
                      resolvedBadge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 9.2 : 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: compact ? 0.55 : 0.7,
                        height: 1.1,
                        color: eyebrowColor,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 3 : 4),
              Text(
                resolvedNote,
                softWrap: true,
                style: TextStyle(
                  fontSize: compact ? 11.8 : 13,
                  fontWeight: FontWeight.w700,
                  height: compact ? 1.28 : 1.3,
                  letterSpacing: -0.1,
                  color: noteColor,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: compact ? 10 : 12),
        Container(
          width: compact ? 48 : 60,
          height: compact ? 42 : 52,
          padding: EdgeInsets.all(compact ? 3 : 4),
          decoration: BoxDecoration(
            color: platterColor,
            borderRadius: BorderRadius.circular(compact ? 10 : 12),
            border: Border.all(
              color: platterBorderColor,
              width: platterBorderWidth,
            ),
            boxShadow: [platterShadow],
          ),
          child: Image.asset(
            'assets/icon/cihaz.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ],
    );

    if (compact) {
      return Container(
        padding: padding,
        decoration: decoration,
        child: content,
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: padding,
      decoration: decoration,
      child: content,
    );
  }
}
