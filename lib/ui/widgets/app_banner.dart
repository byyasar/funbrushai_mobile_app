import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_button_styles.dart';

class AppBanner extends StatelessWidget {
  final VoidCallback? onSettingsPressed;
  final VoidCallback? onMenuPressed;
  final VoidCallback? onBackPressed;
  final String? title;
  final String? subtitle;
  final bool showBackButton;
  final Widget? trailing;

  const AppBanner({
    super.key,
    this.onSettingsPressed,
    this.onMenuPressed,
    this.onBackPressed,
    this.title,
    this.subtitle,
    this.showBackButton = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    const borderRadius = BorderRadius.only(
      bottomLeft: Radius.circular(30),
      bottomRight: Radius.circular(30),
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: AppButtonStyles.primaryGradient(isDark),
          stops: const [0.0, 0.55, 1.0],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: borderRadius,
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: isDark ? 0.20 : 0.32),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: isDark ? 0.36 : 0.28),
            offset: const Offset(0, 6),
            blurRadius: 16,
            spreadRadius: -2,
          ),
          BoxShadow(
            color: AppColors.primaryLight.withValues(
              alpha: isDark ? 0.14 : 0.20,
            ),
            offset: const Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          children: [
            // Sağ üst parlama dairesi (Fırçalamayı Başlat temasının gloss orb'u)
            Positioned(
              top: -36,
              right: -24,
              child: IgnorePointer(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.13),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -28,
              right: 56,
              child: IgnorePointer(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: SafeArea(
                bottom: false,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          if (showBackButton)
                            Padding(
                              padding: const EdgeInsets.only(right: 12.0),
                              child: _buildGlassIconButton(
                                tooltip: 'common.back'.tr(),
                                icon: Icons.arrow_back_ios_new_rounded,
                                iconSize: 20,
                                onTap: onBackPressed ??
                                    () => Navigator.of(context).pop(),
                              ),
                            )
                          else if (onMenuPressed != null)
                            Padding(
                              padding: const EdgeInsets.only(right: 12.0),
                              child: _buildGlassIconButton(
                                tooltip: 'common.menu'.tr(),
                                icon: Icons.menu_rounded,
                                iconSize: 24,
                                onTap: onMenuPressed!,
                              ),
                            )
                          else ...[
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.45),
                                  width: 1.2,
                                ),
                                image: const DecorationImage(
                                  image: AssetImage('assets/icon/app_icon.jpg'),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  title ?? 'FunBrush AI',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.4,
                                        fontSize: title != null ? 21 : 23,
                                      ),
                                ),
                                if (subtitle != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.88),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (trailing != null)
                      trailing!
                    else if (onSettingsPressed != null)
                      _buildGlassIconButton(
                        tooltip: 'common.profile'.tr(),
                        icon: Icons.person_rounded,
                        iconSize: 23,
                        isCircle: true,
                        onTap: onSettingsPressed!,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassIconButton({
    required String tooltip,
    required IconData icon,
    required double iconSize,
    required VoidCallback onTap,
    bool isCircle = false,
  }) {
    final radius = BorderRadius.circular(isCircle ? 22 : 14);
    return Tooltip(
      message: tooltip,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.20),
          shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: isCircle ? null : radius,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.34),
            width: 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            splashColor: Colors.white.withValues(alpha: 0.24),
            highlightColor: Colors.white.withValues(alpha: 0.10),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                icon,
                color: Colors.white,
                size: iconSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
