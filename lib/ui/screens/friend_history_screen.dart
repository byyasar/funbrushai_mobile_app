import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_button_styles.dart';
import '../../core/utils/avatar_image_helper.dart';
import '../../core/utils/brushing_day_classifier.dart';
import '../../core/providers/mascot_provider.dart';
import '../../core/services/brushing_report_pdf_service.dart';
import '../../data/models/brushing_record.dart';
import '../../data/models/mascot_item.dart';
import '../../data/models/social_user.dart';
import '../../data/models/toothbrush.dart';
import '../../data/services/supabase_service.dart';
import '../widgets/calendar_day_tile.dart';
import '../widgets/day_detail_drawer.dart';
import '../widgets/weekly_stars_table.dart';
import '../widgets/app_banner.dart';
import '../widgets/app_state_view.dart';
import '../widgets/mascot/mascot_home_card.dart';
import '../widgets/toothbrush_icon.dart';
import '../widgets/user_role_badge.dart';
import 'brushing_session_screen.dart';
import 'mascot_wardrobe_screen.dart';
import 'pdf_preview_screen.dart';

class FriendHistoryScreen extends StatefulWidget {
  final SocialUser user;

  const FriendHistoryScreen({super.key, required this.user});

  @override
  State<FriendHistoryScreen> createState() => _FriendHistoryScreenState();
}

class _FriendHistoryScreenState extends State<FriendHistoryScreen> {
  DateTime _currentMonth = DateTime.now();
  Map<int, Map<String, dynamic>> _monthData = {};
  List<BrushingRecord> _monthRecords = [];
  Toothbrush? _brushDetails;
  bool _isLoading = true;
  String? _errorMessage;
  late bool _showMascot;

  @override
  void initState() {
    super.initState();
    _showMascot = widget.user.showMascot;
    _fetchMonthData();
  }

  Future<void> _fetchMonthData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final records = await SupabaseService().getBrushingRecords(
        brushId: widget.user.brushId,
        month: _currentMonth,
      );

      // Maskotu bu kişinin veritabanındaki fırçalama geçmişiyle senkronize et
      final allRecords =
          await SupabaseService().getAllRecordsForBrush(widget.user.brushId);
      final brushDetails =
          await SupabaseService().getToothbrushDetails(widget.user.brushId);
      final shouldShowMascot =
          brushDetails?.showMascot ?? widget.user.showMascot;
      if (mounted) {
        _showMascot = shouldShowMascot;
        if (shouldShowMascot) {
          final mascotProvider = context.read<MascotProvider>();
          await mascotProvider.loadForBrush(
            widget.user.brushId,
            records: allRecords,
            initialName: brushDetails?.mascotName ?? widget.user.mascotName,
          );
          final unlocked = mascotProvider.consumeRecentUnlockedItems();
          if (unlocked.isNotEmpty && mounted) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _showUnlockedItemsDialog(unlocked);
            });
          }
        }
      }

      final Map<int, Map<String, dynamic>> newData = {};
      final now = DateTime.now();
      final todayStart = BrushingDayClassifier.logicalDateOf(now);

      final daysInMonth =
          DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
      for (int i = 1; i <= daysInMonth; i++) {
        final dayDate = DateTime(_currentMonth.year, _currentMonth.month, i);
        final isPastDay = dayDate.isBefore(todayStart);
        final defaultStatus = isPastDay ? 'missed' : 'none';
        newData[i] = {
          'morning': {'status': defaultStatus, 'time': '-'},
          'evening': {'status': defaultStatus, 'time': '-'},
          'notes': isPastDay
              ? 'history.no_record_found'.tr()
              : 'history.no_record_yet'.tr(),
          'hasJournal': false,
        };
      }

      final classifiedMonth = BrushingDayClassifier.classifyForMonth(
        records,
        _currentMonth,
      );
      String formatTimes(List<BrushingRecord> list) => list
          .map((r) => DateFormat('HH:mm').format(r.createdAt.toLocal()))
          .join(', ');

      for (final entry in classifiedMonth.entries) {
        final day = entry.key;
        final sessions = entry.value;
        if (newData[day] == null) continue;

        if (sessions.hasMorning) {
          newData[day]!['morning'] = {
            'status': 'success',
            'time': formatTimes(sessions.morning),
          };
        }
        if (sessions.hasEvening) {
          newData[day]!['evening'] = {
            'status': 'success',
            'time': formatTimes(sessions.evening),
          };
        }
        if (!sessions.isEmpty) {
          newData[day]!['notes'] = 'history.record_taken'.tr();
          newData[day]!['hasJournal'] = true;
        }
      }

      if (mounted) {
        setState(() {
          _monthData = newData;
          _monthRecords = records;
          _brushDetails = brushDetails;
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'history.monthly_load_error'.tr();
        });
      }
    }
  }

  void _changeMonth(int offset) {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + offset);
    });
    _fetchMonthData();
  }

  void _showUnlockedItemsDialog(List<MascotItem> items) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              const Text('🎉', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'history.new_accessory_title'.tr(),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'history.new_accessory_subtitle'.tr(),
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              ...items.map(
                (item) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Text(item.icon, style: const TextStyle(fontSize: 24)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              item.description,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text('history.awesome'.tr()),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MascotWardrobeScreen(
                      brushId: widget.user.brushId,
                      userName: widget.user.name,
                    ),
                  ),
                );
              },
              style: AppButtonStyles.primary(dialogContext),
              icon: const Icon(Icons.checkroom_rounded, size: 18),
              label: Text('history.go_to_wardrobe'.tr()),
            ),
          ],
        );
      },
    );
  }

  void _openDayDrawer(int day) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DayDetailDrawer(
        day: day,
        date: DateTime(_currentMonth.year, _currentMonth.month, day),
        data: _monthData[day] ?? {},
      ),
    );
  }

  void _openMonthlyReportPreview() {
    final effectiveName = _brushDetails?.userName.trim().isNotEmpty == true
        ? _brushDetails!.userName
        : widget.user.name;
    final effectiveRole = _brushDetails?.role ?? widget.user.role;
    final effectiveAvatar =
        (_brushDetails?.avatar != null && _brushDetails!.avatar!.isNotEmpty)
            ? _brushDetails!.avatar
            : widget.user.avatarUrl;
    final effectiveStartDate =
        _brushDetails?.renewalDate ?? _brushDetails?.startDate;
    final monthLabel = DateFormat('MMMM yyyy', context.locale.toString()).format(_currentMonth);
    final fileName = BrushingReportPdfService.buildSafeFileName(
      'aylik_fircalama_raporu',
      effectiveName,
      _currentMonth,
    );
    final plainTextSummary =
        BrushingReportPdfService.buildMonthlyPlainTextSummary(
      userName: effectiveName,
      month: _currentMonth,
      records: _monthRecords,
      brushId: widget.user.brushId,
      role: effectiveRole,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewScreen(
          title: 'pdf.monthly_report_title'.tr(),
          subtitle: '$effectiveName • $monthLabel',
          fileName: fileName,
          plainTextSummary: plainTextSummary,
          buildPdf: (format) =>
              BrushingReportPdfService.generateMonthlyBrushingReportPdf(
            userName: effectiveName,
            month: _currentMonth,
            records: _monthRecords,
            avatarUrl: effectiveAvatar,
            brushId: widget.user.brushId,
            role: effectiveRole,
            brushStartDate: effectiveStartDate,
            renewalPeriodDays: _brushDetails?.renewalPeriodDays,
            pageFormat: format,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            AppBanner(
              title: 'history.monthly_view_title'.tr(),
              showBackButton: true,
            ),
            _buildHeader(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null && _monthData.isEmpty
                      ? AppStateView.error(
                          message: _errorMessage,
                          onRetry: _fetchMonthData,
                        )
                      : RefreshIndicator(
                          onRefresh: _fetchMonthData,
                          child: _buildCalendar(),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openBrushingSession() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BrushingSessionScreen(user: widget.user),
      ),
    );
    if (saved == true && mounted) {
      await _fetchMonthData();
    }
  }

  Widget _buildHeader() {
    final effectiveRole = _brushDetails?.role ?? widget.user.role;
    final avatarImage = resolveAvatarImage(widget.user.avatarUrl);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundImage: avatarImage,
            onBackgroundImageError: avatarImage != null ? (_, __) {} : null,
            child: avatarImage == null ? const Icon(Icons.person) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: AppColors.primary,
                  ),
                ),
                if (UserRoles.normalize(effectiveRole) != null) ...[
                  const SizedBox(height: 4),
                  UserRoleBadge(role: effectiveRole, compact: true),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buildStartBrushingButton(),
        ],
      ),
    );
  }

  Widget _buildStartBrushingButton() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(16);

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [
                  Color(0xFF1E6BF1),
                  AppColors.primary,
                  Color(0xFF00ACC1),
                ]
              : const [
                  AppColors.primary,
                  Color(0xFF1AA3FF),
                  AppColors.tealLight,
                ],
          stops: const [0.0, 0.55, 1.0],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.20 : 0.32),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: isDark ? 0.38 : 0.30),
            blurRadius: 12,
            spreadRadius: -2,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: AppColors.primaryLight.withValues(alpha: isDark ? 0.14 : 0.20),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          children: [
            Positioned(
              top: -16,
              right: -10,
              child: IgnorePointer(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: borderRadius,
                splashColor: Colors.white.withValues(alpha: 0.24),
                highlightColor: Colors.white.withValues(alpha: 0.10),
                onTap: () {
                  HapticFeedback.lightImpact();
                  _openBrushingSession();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 1,
                          ),
                        ),
                        child: const Center(
                          child: ToothbrushIcon(
                            size: 17,
                            color: Colors.white,
                            pasteColor: Color(0xFFB9F6CA),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'history.start_brushing_multiline'.tr(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.1,
                          height: 1.12,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 4,
                              offset: const Offset(0, 1.5),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: AppColors.primary,
                          size: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendar() {
    final daysInMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 0).day;
    final firstWeekday = DateTime(_currentMonth.year, _currentMonth.month, 1).weekday;
    final offset = firstWeekday - 1; 

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        children: [
          if (_showMascot) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              child: MascotHomeCard(
                userName: widget.user.name,
                userAvatarUrl: widget.user.avatarUrl,
                brushId: widget.user.brushId,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildCalendarHeader(),
                const SizedBox(height: 16),
                _buildWeekDaysHeader(),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    childAspectRatio: 0.8,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemCount: daysInMonth + offset,
                  itemBuilder: (context, index) {
                    if (index < offset) {
                      return const SizedBox();
                    }
                    final day = index - offset + 1;
                    final now = DateTime.now();
                    final isToday = _currentMonth.year == now.year &&
                        _currentMonth.month == now.month &&
                        day == now.day;
                    final data = _monthData[day] ?? {
                      'morning': {'status': 'none'},
                      'evening': {'status': 'none'},
                      'hasJournal': false,
                    };
                    return CalendarDayTile(
                      day: day,
                      morningStatus: data['morning']['status'],
                      eveningStatus: data['evening']['status'],
                      hasJournalEntry: data['hasJournal'],
                      isToday: isToday,
                      onTap: () => _openDayDrawer(day),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          WeeklyStarsTable(
            month: _currentMonth,
            monthData: _monthData,
            userName: widget.user.name,
            avatarUrl: widget.user.avatarUrl,
            brushId: widget.user.brushId,
            role: _brushDetails?.role ?? widget.user.role,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildCalendarHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            DateFormat('MMMM yyyy', context.locale.toString()).format(_currentMonth),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 18),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: () => _changeMonth(-1),
              icon: const Icon(Icons.chevron_left_rounded, color: AppColors.primary),
              tooltip: 'history.prev_month'.tr(),
            ),
            IconButton(
              onPressed: () => _changeMonth(1),
              icon: const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
              tooltip: 'history.next_month'.tr(),
            ),
            IconButton(
              onPressed: _isLoading ? null : _openMonthlyReportPreview,
              icon: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.primary),
              tooltip: 'history.monthly_report_tooltip'.tr(),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWeekDaysHeader() {
    final days = [
      'history.weekday_mon'.tr(),
      'history.weekday_tue'.tr(),
      'history.weekday_wed'.tr(),
      'history.weekday_thu'.tr(),
      'history.weekday_fri'.tr(),
      'history.weekday_sat'.tr(),
      'history.weekday_sun'.tr(),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: days.map((day) => Expanded(
        child: Center(
          child: Text(
            day,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 10),
          ),
        ),
      )).toList(),
    );
  }
}
