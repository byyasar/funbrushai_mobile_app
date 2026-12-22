import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/avatar_image_helper.dart';
import '../../data/models/brushing_record.dart';
import '../../data/models/social_user.dart';
import '../../data/services/supabase_service.dart';
import '../widgets/app_banner.dart';
import '../widgets/app_state_view.dart';
import '../widgets/user_role_badge.dart';
import 'friend_history_screen.dart';

enum _WallSortOption {
  brushingCount,
  role,
  nameAsc,
  nameDesc,
  brushId,
}

class SocialAccountabilityScreen extends StatefulWidget {
  const SocialAccountabilityScreen({super.key});

  @override
  State<SocialAccountabilityScreen> createState() =>
      _SocialAccountabilityScreenState();
}

class _SocialAccountabilityScreenState
    extends State<SocialAccountabilityScreen> {
  List<SocialUser> _users = [];
  Map<String, List<BrushingRecord>> _recordsByBrushId = {};
  _WallSortOption _sortOption = _WallSortOption.nameAsc;
  bool _isLoading = true;
  String? _errorMessage;

  int _roleOrder(String? role) {
    final normalized = UserRoles.normalize(role);
    if (normalized == UserRoles.parent) return 0;
    if (normalized == UserRoles.child) return 1;
    return 2;
  }

  int _compareBrushIds(String a, String b) {
    final numA = int.tryParse(a.replaceAll(RegExp(r'[^0-9]'), ''));
    final numB = int.tryParse(b.replaceAll(RegExp(r'[^0-9]'), ''));
    if (numA != null && numB != null && numA != numB) {
      return numA.compareTo(numB);
    }
    return a.toLowerCase().compareTo(b.toLowerCase());
  }

  List<SocialUser> get _sortedUsers {
    final list = List<SocialUser>.from(_users);
    list.sort((a, b) {
      switch (_sortOption) {
        case _WallSortOption.brushingCount:
          final countA = _recordsByBrushId[a.brushId]?.length ?? 0;
          final countB = _recordsByBrushId[b.brushId]?.length ?? 0;
          final cmp = countB.compareTo(countA);
          if (cmp != 0) return cmp;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case _WallSortOption.role:
          final cmp = _roleOrder(a.role).compareTo(_roleOrder(b.role));
          if (cmp != 0) return cmp;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case _WallSortOption.nameAsc:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case _WallSortOption.nameDesc:
          return b.name.toLowerCase().compareTo(a.name.toLowerCase());
        case _WallSortOption.brushId:
          return _compareBrushIds(a.brushId, b.brushId);
      }
    });
    return list;
  }

  Widget _buildSortSelector(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final options = [
      (_WallSortOption.nameAsc, 'social.sort_name_asc'.tr()),
      (_WallSortOption.nameDesc, 'social.sort_name_desc'.tr()),
      (_WallSortOption.brushingCount, 'social.sort_7days'.tr()),
      (_WallSortOption.role, 'social.sort_role'.tr()),
      (_WallSortOption.brushId, 'social.sort_brush_id'.tr()),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            for (int i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Builder(
                builder: (_) {
                  final option = options[i].$1;
                  final label = options[i].$2;
                  final isSelected = _sortOption == option;
                  return Material(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: isDark ? 0.24 : 0.12)
                        : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        if (_sortOption != option) {
                          setState(() => _sortOption = option);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : (isDark
                                    ? AppColors.borderDark.withValues(alpha: 0.5)
                                    : AppColors.borderLight),
                            width: isSelected ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 16,
                              color: isSelected
                                  ? AppColors.primary
                                  : (isDark
                                      ? AppColors.secondaryTextDark
                                      : AppColors.secondaryTextLight),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppColors.primary
                                    : (isDark ? Colors.white : Colors.black87),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final service = SupabaseService();
      final users = await service.getSocialUsers();
      final recordsEntries = await Future.wait(
        users.map((u) async {
          try {
            final recs = await service.getLast7DaysRecords(u.brushId);
            return MapEntry(u.brushId, recs);
          } catch (_) {
            return MapEntry(u.brushId, <BrushingRecord>[]);
          }
        }),
      );
      if (mounted) {
        setState(() {
          _users = users;
          _recordsByBrushId = Map.fromEntries(recordsEntries);
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'social.load_error'.tr();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            AppBanner(
              title: 'home.social_wall'.tr(),
              subtitle: 'home.social_wall_subtitle'.tr(),
              showBackButton: true,
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null && _users.isEmpty
                      ? AppStateView.error(
                          message: _errorMessage,
                          onRetry: _fetchUsers,
                        )
                      : _users.isEmpty
                          ? AppStateView.empty(
                              icon: Icons.fact_check_outlined,
                              title: 'social.empty_title'.tr(),
                              message: 'social.empty_message'.tr(),
                              actionLabel: 'home.refresh'.tr(),
                              onAction: _fetchUsers,
                            )
                          : Column(
                              children: [
                                _buildSortSelector(context),
                                Expanded(
                                  child: RefreshIndicator(
                                    onRefresh: _fetchUsers,
                                    child: Builder(
                                      builder: (_) {
                                        final sorted = _sortedUsers;
                                        return ListView.separated(
                                          physics:
                                              const AlwaysScrollableScrollPhysics(),
                                          padding: const EdgeInsets.fromLTRB(
                                            16,
                                            8,
                                            16,
                                            16,
                                          ),
                                          itemCount: sorted.length,
                                          separatorBuilder: (_, __) =>
                                              const SizedBox(height: 14),
                                          itemBuilder: (context, index) {
                                            return _buildUserCard(sorted[index]);
                                          },
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserCard(SocialUser user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final records = _recordsByBrushId[user.brushId] ?? const [];

    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(20),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FriendHistoryScreen(user: user),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark
                  ? AppColors.borderDark.withValues(alpha: 0.45)
                  : AppColors.borderLight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: isDark
                          ? AppColors.cardDark
                          : Colors.grey.shade200,
                      backgroundImage: resolveAvatarImage(user.avatarUrl),
                      onBackgroundImageError:
                          resolveAvatarImage(user.avatarUrl) != null
                              ? (_, __) {}
                              : null,
                      child: resolveAvatarImage(user.avatarUrl) == null
                          ? Text(
                              user.name.isNotEmpty
                                  ? user.name[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                user.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (UserRoles.normalize(user.role) != null) ...[
                              const SizedBox(width: 8),
                              UserRoleBadge(role: user.role, compact: true),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'social.last_7_days'.tr(),
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildMiniCalendar(records, mutedColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniCalendar(List<BrushingRecord> records, Color mutedColor) {
    final now = DateTime.now();
    final last7Days = List.generate(7, (index) {
      return now.subtract(Duration(days: 6 - index));
    });
    final days = [
      'history.weekday_mon'.tr(),
      'history.weekday_tue'.tr(),
      'history.weekday_wed'.tr(),
      'history.weekday_thu'.tr(),
      'history.weekday_fri'.tr(),
      'history.weekday_sat'.tr(),
      'history.weekday_sun'.tr(),
    ];

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: last7Days.map((date) {
            final dayName = days[date.weekday - 1];
            return Expanded(
              child: Center(
                child: Text(
                  dayName,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: mutedColor,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: last7Days.map((date) {
            final dayCount = records.where((r) {
              final rDate = r.createdAt.toLocal();
              return rDate.year == date.year &&
                  rDate.month == date.month &&
                  rDate.day == date.day;
            }).length;

            final isPast =
                date.isBefore(DateTime(now.year, now.month, now.day));

            Color bgColor;
            Color iconColor;
            IconData? icon;

            if (dayCount >= 2) {
              bgColor = AppColors.greenSuccess.withValues(alpha: 0.18);
              iconColor = AppColors.greenSuccess;
              icon = Icons.check_circle_rounded;
            } else if (dayCount == 1) {
              bgColor = AppColors.amberAccent.withValues(alpha: 0.18);
              iconColor = AppColors.amberAccent;
              icon = Icons.check_circle_rounded;
            } else if (isPast) {
              bgColor = AppColors.redMissed.withValues(alpha: 0.18);
              iconColor = AppColors.redMissed;
              icon = Icons.cancel_rounded;
            } else {
              bgColor = Colors.grey.withValues(alpha: 0.18);
              iconColor = Colors.transparent;
              icon = null;
            }

            return Expanded(
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: icon != null
                      ? Icon(
                          icon,
                          color: iconColor,
                          size: 18,
                        )
                      : null,
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 12,
              color: AppColors.greenSuccess,
            ),
            const SizedBox(width: 3),
            Text('social.legend_2x'.tr(), style: TextStyle(fontSize: 10.5, color: mutedColor)),
            const SizedBox(width: 10),
            const Icon(
              Icons.check_circle_rounded,
              size: 12,
              color: AppColors.amberAccent,
            ),
            const SizedBox(width: 3),
            Text('social.legend_1x'.tr(), style: TextStyle(fontSize: 10.5, color: mutedColor)),
            const SizedBox(width: 10),
            const Icon(
              Icons.cancel_rounded,
              size: 12,
              color: AppColors.redMissed,
            ),
            const SizedBox(width: 3),
            Text('social.legend_none'.tr(), style: TextStyle(fontSize: 10.5, color: mutedColor)),
          ],
        ),
      ],
    );
  }
}
