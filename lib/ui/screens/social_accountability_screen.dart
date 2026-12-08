import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/brushing_record.dart';
import '../../data/models/social_user.dart';
import '../../data/services/supabase_service.dart';
import '../widgets/app_banner.dart';
import '../widgets/app_state_view.dart';
import '../widgets/user_role_badge.dart';
import 'friend_history_screen.dart';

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
  bool _isLoading = true;
  String? _errorMessage;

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
          _errorMessage = 'Fırçalama geçmişi yüklenemedi.';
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
            const AppBanner(
              title: 'Sorumluluk Duvarı',
              subtitle: 'Son 7 günlük fırçalama takibi',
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
                              title: 'Henüz kullanıcı bulunamadı',
                              message:
                                  'Aktif diş fırçaları eklendiğinde son 7 günlük takip burada görünür.',
                              actionLabel: 'Yenile',
                              onAction: _fetchUsers,
                            )
                          : RefreshIndicator(
                              onRefresh: _fetchUsers,
                              child: ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(16),
                                itemCount: _users.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 14),
                                itemBuilder: (context, index) {
                                  return _buildUserCard(_users[index]);
                                },
                              ),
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
                      backgroundImage: user.avatarUrl.isNotEmpty
                          ? NetworkImage(user.avatarUrl)
                          : null,
                      onBackgroundImageError:
                          user.avatarUrl.isNotEmpty ? (_, __) {} : null,
                      child: user.avatarUrl.isEmpty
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
                          'Son 7 gün',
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
    final days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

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
              icon = Icons.star_half_rounded;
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
            Text('2x Tam', style: TextStyle(fontSize: 10.5, color: mutedColor)),
            const SizedBox(width: 10),
            const Icon(
              Icons.star_half_rounded,
              size: 13,
              color: AppColors.amberAccent,
            ),
            const SizedBox(width: 3),
            Text('1x Tek', style: TextStyle(fontSize: 10.5, color: mutedColor)),
            const SizedBox(width: 10),
            const Icon(
              Icons.cancel_rounded,
              size: 12,
              color: AppColors.redMissed,
            ),
            const SizedBox(width: 3),
            Text('Yok', style: TextStyle(fontSize: 10.5, color: mutedColor)),
          ],
        ),
      ],
    );
  }
}
