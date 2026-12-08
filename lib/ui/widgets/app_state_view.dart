import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class AppStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final bool isError;
  final bool compact;

  const AppStateView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.isError = false,
    this.compact = false,
  });

  factory AppStateView.error({
    Key? key,
    String title = 'Veriler yüklenemedi',
    String? message = 'Bağlantınızı kontrol edip tekrar deneyebilirsiniz.',
    String actionLabel = 'Tekrar Dene',
    VoidCallback? onRetry,
    bool compact = false,
  }) {
    return AppStateView(
      key: key,
      icon: Icons.cloud_off_rounded,
      title: title,
      message: message,
      actionLabel: onRetry != null ? actionLabel : null,
      actionIcon: Icons.refresh_rounded,
      onAction: onRetry,
      isError: true,
      compact: compact,
    );
  }

  factory AppStateView.empty({
    Key? key,
    required IconData icon,
    required String title,
    String? message,
    String? actionLabel,
    IconData? actionIcon,
    VoidCallback? onAction,
    bool compact = false,
  }) {
    return AppStateView(
      key: key,
      icon: icon,
      title: title,
      message: message,
      actionLabel: actionLabel,
      actionIcon: actionIcon,
      onAction: onAction,
      isError: false,
      compact: compact,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isError ? AppColors.redMissed : AppColors.primary;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    final content = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 18 : 24,
        vertical: compact ? 20 : 28,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? AppColors.borderDark.withValues(alpha: 0.45)
              : AppColors.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 52 : 64,
            height: compact ? 52 : 64,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: isDark ? 0.18 : 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: compact ? 26 : 32,
              color: accentColor,
            ),
          ),
          SizedBox(height: compact ? 12 : 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: compact ? 15 : 16,
                ),
          ),
          if (message != null && message!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: mutedColor,
                height: 1.4,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onAction,
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              icon: Icon(actionIcon ?? Icons.refresh_rounded, size: 18),
              label: Text(
                actionLabel!,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (compact) return content;

    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: content,
      ),
    );
  }
}
