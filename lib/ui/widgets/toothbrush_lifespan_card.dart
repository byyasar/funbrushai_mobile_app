import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/avatar_image_helper.dart';
import '../../data/models/toothbrush.dart';
import '../../data/models/social_user.dart';
import '../screens/friend_history_screen.dart';
import 'user_role_badge.dart';

class ToothbrushLifespanCard extends StatelessWidget {
  final Toothbrush toothbrush;
  final double? width;

  const ToothbrushLifespanCard({
    super.key,
    required this.toothbrush,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveStartDate = toothbrush.renewalDate ?? toothbrush.startDate;
    final daysUsed = DateTime.now().difference(effectiveStartDate).inDays;
    final totalDays = toothbrush.renewalPeriodDays;
    final remainingDays = totalDays - daysUsed;
    final progress = (daysUsed / totalDays).clamp(0.0, 1.0);
    final percentage = (progress * 100).toInt();

    // Determine color based on usage
    Color progressColor = AppColors.primary;
    if (progress > 0.9) {
      progressColor = Colors.red;
    } else if (progress > 0.75) {
      progressColor = Colors.orange;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        final socialUser = SocialUser(
          id: toothbrush.id,
          name: toothbrush.userName,
          avatarUrl: toothbrush.avatar ?? '',
          brushId: toothbrush.fircaId,
          mascotName: toothbrush.mascotName,
          role: toothbrush.role,
          showMascot: toothbrush.showMascot,
        );
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FriendHistoryScreen(user: socialUser),
          ),
        );
      },
      child: Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.borderDark.withValues(alpha: 0.45)
                : AppColors.borderLight.withValues(alpha: 0.85),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: Theme.of(context).brightness == Brightness.dark ? 0.28 : 0.06,
              ),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                _CircularProgressBar(
                  progress: progress,
                  color: progressColor,
                  size: 72,
                  strokeWidth: 4.0,
                  child: CircleAvatar(
                    radius: 30,
                    backgroundImage: resolveAvatarImage(toothbrush.avatar),
                    onBackgroundImageError:
                        resolveAvatarImage(toothbrush.avatar) != null
                            ? (_, __) {}
                            : null,
                    backgroundColor: Colors.grey.shade300,
                    child: resolveAvatarImage(toothbrush.avatar) == null
                        ? Text(
                            toothbrush.userName.isNotEmpty
                                ? toothbrush.userName[0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          )
                        : null,
                  ),
                ),
                Positioned(
                  bottom: -2,
                  right: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: progressColor,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Text(
                      '$percentage%',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              toothbrush.userName,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            if (UserRoles.normalize(toothbrush.role) != null) ...[
              const SizedBox(height: 3),
              UserRoleBadge(role: toothbrush.role, compact: true),
            ],
            const SizedBox(height: 4),
            Text(
              'toothbrush.usage_duration'.tr(),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.secondaryTextDark
                        : AppColors.secondaryTextLight,
                    fontWeight: FontWeight.w500,
                    fontSize: 10.5,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            Text(
              remainingDays > 0
                  ? 'toothbrush.days_ratio'.tr(
                      args: ['${daysUsed < 0 ? 0 : daysUsed}', '$totalDays'],
                    )
                  : 'toothbrush.days_overdue'.tr(args: ['${remainingDays.abs()}']),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: remainingDays > 0
                        ? (Theme.of(context).brightness == Brightness.dark
                            ? AppColors.textDark
                            : AppColors.textLight)
                        : AppColors.redMissed,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
  );
  }
}

class _CircularProgressBar extends StatelessWidget {
  final double progress;
  final Color color;
  final double size;
  final double strokeWidth;
  final Widget? child;

  const _CircularProgressBar({
    required this.progress,
    required this.color,
    required this.size,
    this.strokeWidth = 3.5,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: 1.0,
            valueColor: AlwaysStoppedAnimation<Color>(
              isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : AppColors.borderLight,
            ),
            strokeWidth: strokeWidth,
            strokeCap: StrokeCap.round,
          ),
          CircularProgressIndicator(
            value: progress,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            strokeWidth: strokeWidth,
            strokeCap: StrokeCap.round,
          ),
          if (child != null) Center(child: child),
        ],
      ),
    );
  }
}
