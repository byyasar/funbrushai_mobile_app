import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class DayDetailDrawer extends StatelessWidget {
  final int day;
  final DateTime? date;
  final Map<String, dynamic> data;

  const DayDetailDrawer({
    super.key,
    required this.day,
    this.date,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final morning = data['morning'] ?? {};
    final evening = data['evening'] ?? {};
    final titleText = date != null
        ? DateFormat('d MMMM yyyy, EEEE', context.locale.toString()).format(date!)
        : 'day_detail.day_title'.tr(args: ['$day']);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      decoration: BoxDecoration(
        color: isDarkMode ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(
            color: AppColors.primaryLight.withValues(alpha: 0.5),
            width: 4,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Sürükleme tutamacı (drag handle)
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    titleText,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'common.close'.tr(),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildSessionInfo(
                  context,
                  'home.morning'.tr(),
                  Icons.wb_sunny_rounded,
                  morning,
                ),
                _buildSessionInfo(
                  context,
                  'home.evening'.tr(),
                  Icons.nightlight_round,
                  evening,
                ),
              ],
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'day_detail.notes_label'.tr(),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                data['notes'] ?? 'day_detail.no_notes'.tr(),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionInfo(
    BuildContext context,
    String label,
    IconData icon,
    Map<String, dynamic> sessionData,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = sessionData['status'] ?? 'none';
    final time = sessionData['time'] ?? '-';

    final Color color;
    if (status == 'success') {
      color = AppColors.greenSuccess;
    } else if (status == 'missed') {
      color = AppColors.missedRed;
    } else {
      color = isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    }

    return Column(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: isDark
                    ? AppColors.secondaryTextDark
                    : AppColors.secondaryTextLight,
              ),
        ),
        const SizedBox(height: 8),
        Icon(icon, size: 44, color: color),
        const SizedBox(height: 8),
        Text(
          time,
          style: Theme.of(context)
              .textTheme
              .bodyLarge
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(
          'day_detail.brushing_time'.tr(),
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }
}
