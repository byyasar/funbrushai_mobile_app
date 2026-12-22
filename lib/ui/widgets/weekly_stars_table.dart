import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/brushing_report_pdf_service.dart';
import '../screens/pdf_preview_screen.dart';

class WeeklyStarsTable extends StatelessWidget {
  final DateTime month;
  final Map<int, Map<String, dynamic>> monthData;
  final String userName;
  final String? avatarUrl;
  final String? brushId;
  final String? role;

  const WeeklyStarsTable({
    super.key,
    required this.month,
    required this.monthData,
    required this.userName,
    this.avatarUrl,
    this.brushId,
    this.role,
  });

  @override
  Widget build(BuildContext context) {
    final periods = _calculatePeriods();
    int fullStarCount = 0;
    int morningOnlyCount = 0;
    int eveningOnlyCount = 0;
    for (final p in periods) {
      for (final s in p.dailyStatus) {
        if (s == AchievementStarStatus.full) fullStarCount++;
        if (s == AchievementStarStatus.morningOnly) morningOnlyCount++;
        if (s == AchievementStarStatus.eveningOnly) eveningOnlyCount++;
      }
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'stars.board_title'.tr(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              IconButton(
                onPressed: () => _openPreview(context, periods),
                icon: const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: AppColors.primary,
                ),
                tooltip: 'stars.preview_share'.tr(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Table(
            border: TableBorder(
              horizontalInside: BorderSide(
                color: Theme.of(context).dividerColor,
              ),
            ),
            columnWidths: const {
              0: FlexColumnWidth(1.3),
              1: FlexColumnWidth(2.7),
            },
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'stars.period'.tr(),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: Text(
                        'stars.stars'.tr(),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ...periods.map((period) => _buildPeriodRow(context, period)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              _buildLegendItem(
                context,
                status: AchievementStarStatus.full,
                label: 'stars.full_count'.tr(args: ['$fullStarCount']),
                mutedColor: mutedColor,
              ),
              _buildLegendItem(
                context,
                status: AchievementStarStatus.morningOnly,
                label: 'stars.morning_only_count'.tr(args: ['$morningOnlyCount']),
                mutedColor: mutedColor,
              ),
              _buildLegendItem(
                context,
                status: AchievementStarStatus.eveningOnly,
                label: 'stars.evening_only_count'.tr(args: ['$eveningOnlyCount']),
                mutedColor: mutedColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStarIcon(
    BuildContext context,
    AchievementStarStatus status, {
    double size = 20,
  }) {
    switch (status) {
      case AchievementStarStatus.full:
        return Icon(Icons.star_rounded, color: Colors.amber, size: size);
      case AchievementStarStatus.morningOnly:
        return Icon(Icons.star_half_rounded, color: Colors.amber, size: size);
      case AchievementStarStatus.eveningOnly:
        return Transform.flip(
          flipX: true,
          child: Icon(Icons.star_half_rounded, color: Colors.amber, size: size),
        );
      case AchievementStarStatus.none:
        return Icon(
          Icons.star_border_rounded,
          color: Theme.of(context).colorScheme.outline,
          size: size,
        );
    }
  }

  Widget _buildLegendItem(
    BuildContext context, {
    required AchievementStarStatus status,
    required String label,
    required Color mutedColor,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildStarIcon(context, status, size: 16),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: mutedColor,
          ),
        ),
      ],
    );
  }

  TableRow _buildPeriodRow(BuildContext context, AchievementPeriodData period) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            '${period.startDay}-${period.endDay} ${DateFormat('MMMM', context.locale.toString()).format(month)}',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: period.dailyStatus.map((status) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: _buildStarIcon(context, status, size: 20),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  List<AchievementPeriodData> _calculatePeriods() {
    final periods = <AchievementPeriodData>[];
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;

    int currentDay = 1;
    while (currentDay <= daysInMonth) {
      int endDay = currentDay + 6; // 7-day period
      if (endDay > daysInMonth) endDay = daysInMonth;

      final dailyStatus = <AchievementStarStatus>[];

      for (int i = currentDay; i <= endDay; i++) {
        final dayData = monthData[i];
        AchievementStarStatus status = AchievementStarStatus.none;

        if (dayData != null) {
          final bool morningSuccess = dayData['morning']['status'] == 'success';
          final bool eveningSuccess = dayData['evening']['status'] == 'success';

          if (morningSuccess && eveningSuccess) {
            status = AchievementStarStatus.full;
          } else if (morningSuccess) {
            status = AchievementStarStatus.morningOnly;
          } else if (eveningSuccess) {
            status = AchievementStarStatus.eveningOnly;
          }
        }
        dailyStatus.add(status);
      }

      periods.add(
        AchievementPeriodData(
          startDay: currentDay,
          endDay: endDay,
          dailyStatus: dailyStatus,
        ),
      );

      currentDay = endDay + 1;
    }
    return periods;
  }

  void _openPreview(BuildContext context, List<AchievementPeriodData> periods) {
    final monthLabel = DateFormat('MMMM yyyy', context.locale.toString()).format(month);
    final fileName = BrushingReportPdfService.buildSafeFileName(
      'basari_panosu',
      userName,
      month,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewScreen(
          title: 'stars.board_title'.tr(),
          subtitle: '$userName • $monthLabel',
          fileName: fileName,
          buildPdf: (format) =>
              BrushingReportPdfService.generateAchievementBoardPdf(
            userName: userName,
            month: month,
            periods: periods,
            avatarUrl: avatarUrl,
            brushId: brushId,
            role: role,
            pageFormat: format,
          ),
        ),
      ),
    );
  }
}
