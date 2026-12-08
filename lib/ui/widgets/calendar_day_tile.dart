import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class CalendarDayTile extends StatelessWidget {
  final int day;
  final String morningStatus; // 'success', 'missed', 'none'
  final String eveningStatus; // 'success', 'missed', 'none'
  final bool hasJournalEntry;
  final bool isToday;
  final VoidCallback onTap;

  const CalendarDayTile({
    super.key,
    required this.day,
    required this.morningStatus,
    required this.eveningStatus,
    required this.hasJournalEntry,
    this.isToday = false,
    required this.onTap,
  });

  Color _getStatusColor(String status) {
    switch (status) {
      case 'success':
        return AppColors.greenSuccess;
      case 'missed':
        return AppColors.missedRed;
      default:
        return Colors.grey.withValues(alpha: 0.35);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isToday
        ? AppColors.primary
        : AppColors.primaryLight.withValues(alpha: 0.22);

    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: isToday
            ? AppColors.primary.withValues(alpha: isDarkMode ? 0.16 : 0.08)
            : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: borderColor,
                width: isToday ? 1.8 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        day.toString(),
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isDarkMode
                                  ? AppColors.primaryLight
                                  : AppColors.primary,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.wb_sunny_rounded,
                            size: 14,
                            color: _getStatusColor(morningStatus),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.nightlight_round,
                            size: 14,
                            color: _getStatusColor(eveningStatus),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (hasJournalEntry)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Icon(
                      Icons.edit_rounded,
                      size: 10,
                      color: isDarkMode
                          ? AppColors.primaryLight.withValues(alpha: 0.7)
                          : AppColors.primary.withValues(alpha: 0.7),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
