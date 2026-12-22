import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/avatar_image_helper.dart';
import '../../data/models/family_member_score.dart';
import '../../data/services/supabase_service.dart';
import '../widgets/app_banner.dart';
import '../widgets/app_state_view.dart';
import '../widgets/user_role_badge.dart';
import 'friend_history_screen.dart';

class FamilyLeaderboardScreen extends StatefulWidget {
  const FamilyLeaderboardScreen({super.key});

  @override
  State<FamilyLeaderboardScreen> createState() => _FamilyLeaderboardScreenState();
}

class _FamilyLeaderboardScreenState extends State<FamilyLeaderboardScreen> {
  List<FamilyMemberScore> _leaderboard = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadLeaderboard();
  }

  Future<void> _loadLeaderboard() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final data = await SupabaseService().getWeeklyFamilyLeaderboard();
      if (mounted) {
        setState(() {
          _leaderboard = data;
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'leaderboard.load_error'.tr();
        });
      }
    }
  }

  Color _goldTextColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? Colors.amber : AppColors.amberAccent;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            AppBanner(
              title: 'leaderboard.title'.tr(),
              showBackButton: true,
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null && _leaderboard.isEmpty
                      ? AppStateView.error(
                          message: _errorMessage,
                          onRetry: _loadLeaderboard,
                        )
                      : _leaderboard.isEmpty
                          ? AppStateView.empty(
                              icon: Icons.emoji_events_outlined,
                              title: 'leaderboard.empty_title'.tr(),
                              message: 'leaderboard.empty_message'.tr(),
                              actionLabel: 'home.refresh'.tr(),
                              onAction: _loadLeaderboard,
                            )
                          : RefreshIndicator(
                          onRefresh: _loadLeaderboard,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Haftalık Aile Ortak Hedefi Kartı
                                _buildFamilyGoalCard(context, isDark),
                                const SizedBox(height: 16),

                                // Podyum (1., 2., 3. Sıralar)
                                _buildPodium(context),
                                const SizedBox(height: 16),

                                // Puanlama Bilgi Kartı
                                _buildInfoCard(context, isDark),
                                const SizedBox(height: 18),

                                // Tüm Aile Sıralaması Başlığı
                                Row(
                                  children: [
                                    const Icon(Icons.leaderboard, color: AppColors.primary, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      'leaderboard.all_ranking'.tr(),
                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                // Sıralama Listesi
                                ListView.separated(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _leaderboard.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    return _buildRankCard(context, _leaderboard[index]);
                                  },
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

  Widget _buildFamilyGoalCard(BuildContext context, bool isDark) {
    final totalBrushings = _leaderboard.fold<int>(
      0,
      (sum, item) => sum + item.weeklyBrushingCount,
    );
    final goalTarget = (_leaderboard.length * 10).clamp(10, 999);
    final progress = (totalBrushings / goalTarget).clamp(0.0, 1.0);
    final isGoalReached = totalBrushings >= goalTarget;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isGoalReached
              ? AppColors.greenSuccess.withValues(alpha: 0.45)
              : AppColors.primary.withValues(alpha: 0.2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (isGoalReached
                          ? AppColors.greenSuccess
                          : AppColors.primary)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isGoalReached
                      ? Icons.celebration_rounded
                      : Icons.groups_rounded,
                  color: isGoalReached
                      ? AppColors.greenSuccess
                      : AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isGoalReached
                          ? 'leaderboard.weekly_goal_done'.tr()
                          : 'leaderboard.weekly_goal'.tr(),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isGoalReached
                                ? AppColors.greenSuccess
                                : null,
                          ),
                    ),
                    Text(
                      isGoalReached
                          ? 'leaderboard.goal_done_subtitle'.tr()
                          : 'leaderboard.goal_target_subtitle'.tr(args: ['$goalTarget']),
                      style: TextStyle(fontSize: 11.5, color: mutedColor),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (isGoalReached
                          ? AppColors.greenSuccess
                          : AppColors.primary)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$totalBrushings / $goalTarget',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isGoalReached
                        ? AppColors.greenSuccess
                        : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.1)
                  : AppColors.borderLight,
              valueColor: AlwaysStoppedAnimation<Color>(
                isGoalReached ? AppColors.greenSuccess : AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodium(BuildContext context) {
    if (_leaderboard.isEmpty) return const SizedBox.shrink();

    final activeScorers =
        _leaderboard.where((e) => e.weeklyScore > 0).toList();
    final goldText = _goldTextColor(context);

    if (activeScorers.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.primary.withValues(alpha: 0.08),
              Colors.amber.withValues(alpha: 0.08),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.25),
            width: 1.2,
          ),
        ),
        child: Column(
          children: [
            const Text('👑', style: TextStyle(fontSize: 28)),
            const SizedBox(height: 8),
            Text(
              'leaderboard.race_not_started'.tr(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'leaderboard.race_not_started_subtitle'.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.secondaryTextDark
                    : AppColors.secondaryTextLight,
              ),
            ),
          ],
        ),
      );
    }

    // Podyuma girecek üyeleri belirle:
    // İlk 3 kişi + son dahil edilen puanla aynı puanda (berabere) olan tüm üyeler
    final List<FamilyMemberScore> podiumItems = [];
    if (activeScorers.length <= 3) {
      podiumItems.addAll(activeScorers);
    } else {
      final cutoffScore = activeScorers[2].weeklyScore;
      for (final item in activeScorers) {
        if (podiumItems.length < 3 || item.weeklyScore == cutoffScore) {
          podiumItems.add(item);
        } else {
          break;
        }
      }
    }

    // Benzersiz puan seviyeleri (0: Altın, 1: Gümüş, 2: Bronz)
    final distinctScores = <int>[];
    for (final item in podiumItems) {
      if (!distinctScores.contains(item.weeklyScore)) {
        distinctScores.add(item.weeklyScore);
      }
    }

    final leaderCount =
        podiumItems.where((e) => e.weeklyScore == distinctScores.first).length;
    final hasAnyTie = distinctScores.length < podiumItems.length;

    // Klasik 2-1-3 dizilimi sadece beraberlik yoksa uygulanır;
    // beraberlik varsa aynı puandakiler aynı seviyede yan yana dizilir.
    final List<FamilyMemberScore?> orderedSlots;
    if (!hasAnyTie && podiumItems.length <= 3) {
      final first = podiumItems.isNotEmpty ? podiumItems[0] : null;
      final second = podiumItems.length > 1 ? podiumItems[1] : null;
      final third = podiumItems.length > 2 ? podiumItems[2] : null;
      orderedSlots = [second, first, third];
    } else {
      orderedSlots = podiumItems;
    }

    final isCompact = orderedSlots.length >= 4;
    final useHorizontalScroll = orderedSlots.length > 4;

    Widget buildSlotWidget(FamilyMemberScore item) {
      final tierIndex = distinctScores.indexOf(item.weeklyScore);
      final bool isGold = tierIndex == 0;
      final bool isSilver = tierIndex == 1;
      final double height = isGold ? 125 : (isSilver ? 95 : 75);
      final Color color = isGold
          ? Colors.amber
          : (isSilver ? Colors.blueGrey.shade300 : Colors.brown.shade300);
      final String badge = isGold ? '👑' : (isSilver ? '🥈' : '🥉');

      return _buildPodiumColumn(
        context,
        item: item,
        rankNumber: '${item.rank}',
        badge: badge,
        height: height,
        color: color,
        isChampion: isGold,
        compact: isCompact,
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.08),
            Colors.amber.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.amber.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          // Şampiyon Başlığı
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('👑', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  leaderCount > 1
                      ? 'leaderboard.leaders_banner'.tr()
                      : 'leaderboard.leader_banner'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                    color: goldText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text('👑', style: TextStyle(fontSize: 22)),
            ],
          ),
          const SizedBox(height: 24),

          // Podyum Sütunları (Beraberlikte aynı seviyede yan yana)
          if (useHorizontalScroll)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (int i = 0; i < orderedSlots.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    SizedBox(
                      width: 84,
                      child: orderedSlots[i] != null
                          ? buildSlotWidget(orderedSlots[i]!)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (int i = 0; i < orderedSlots.length; i++) ...[
                  if (i > 0) SizedBox(width: isCompact ? 6 : 8),
                  Expanded(
                    child: orderedSlots[i] != null
                        ? buildSlotWidget(orderedSlots[i]!)
                        : const SizedBox(),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildPodiumColumn(
    BuildContext context, {
    required FamilyMemberScore item,
    required String rankNumber,
    required String badge,
    required double height,
    required Color color,
    bool isChampion = false,
    bool compact = false,
  }) {
    final avatarRadius = compact
        ? (isChampion ? 22.0 : 19.0)
        : (isChampion ? 28.0 : 22.0);
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FriendHistoryScreen(user: item.user),
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Rozet & Avatar
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: EdgeInsets.all(isChampion ? 3 : 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: isChampion ? 3 : 2),
                    boxShadow: isChampion
                        ? [
                            BoxShadow(
                              color: Colors.amber.withValues(alpha: 0.4),
                              blurRadius: 12,
                              spreadRadius: 2,
                            )
                          ]
                        : null,
                  ),
                  child: CircleAvatar(
                    radius: avatarRadius,
                    backgroundImage: resolveAvatarImage(item.user.avatarUrl),
                    onBackgroundImageError:
                        resolveAvatarImage(item.user.avatarUrl) != null
                            ? (_, __) {}
                            : null,
                    child: resolveAvatarImage(item.user.avatarUrl) == null
                        ? Text(item.user.name.isNotEmpty ? item.user.name[0].toUpperCase() : '?')
                        : null,
                  ),
                ),
                Positioned(
                  top: -14,
                  child: Text(badge, style: TextStyle(fontSize: isChampion ? (compact ? 17 : 20) : 16)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // İsim
          Text(
            item.user.name,
            style: TextStyle(
              fontSize: compact ? 11 : (isChampion ? 13 : 11),
              fontWeight: FontWeight.bold,
              color: isChampion ? _goldTextColor(context) : null,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          // Puan
          Text(
            'leaderboard.points'.tr(args: ['${item.weeklyScore}']),
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),

          // Podyum Basamağı Blok
          Container(
            height: height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: 0.85),
                  color.withValues(alpha: 0.45),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Text(
                rankNumber,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankCard(BuildContext context, FamilyMemberScore score) {
    final goldText = _goldTextColor(context);
    Widget rankIcon;

    if (score.weeklyScore == 0) {
      rankIcon = Text(
        '-',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.secondaryTextDark
              : AppColors.secondaryTextLight,
        ),
      );
    } else {
      switch (score.rank) {
        case 1:
          rankIcon = const Text('👑', style: TextStyle(fontSize: 20));
          break;
        case 2:
          rankIcon = const Text('🥈', style: TextStyle(fontSize: 18));
          break;
        case 3:
          rankIcon = const Text('🥉', style: TextStyle(fontSize: 18));
          break;
        default:
          rankIcon = Text(
            '#${score.rank}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          );
      }
    }

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FriendHistoryScreen(user: score.user),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: score.isLeader
                ? Colors.amber.withValues(alpha: 0.5)
                : Colors.transparent,
            width: score.isLeader ? 2 : 0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Sıra Sütunu
            SizedBox(
              width: 32,
              child: Center(child: rankIcon),
            ),
            const SizedBox(width: 8),

            // Profil Avatarı
            CircleAvatar(
              radius: 20,
              backgroundImage: resolveAvatarImage(score.user.avatarUrl),
              onBackgroundImageError:
                  resolveAvatarImage(score.user.avatarUrl) != null
                      ? (_, __) {}
                      : null,
              child: resolveAvatarImage(score.user.avatarUrl) == null
                  ? Text(score.user.name.isNotEmpty ? score.user.name[0].toUpperCase() : '?')
                  : null,
            ),
            const SizedBox(width: 12),

            // İsim ve Alt Bilgiler
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          score.user.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: score.isLeader ? goldText : null,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (UserRoles.normalize(score.user.role) != null) ...[
                        const SizedBox(width: 6),
                        UserRoleBadge(role: score.user.role, compact: true),
                      ],
                      if (score.isLeader) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'leaderboard.leader_badge'.tr(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: goldText,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        '🪥 ${'leaderboard.brushing_count'.tr(args: ['${score.weeklyBrushingCount}'])}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '🔥 ${'leaderboard.active_streak'.tr(args: ['${score.streakDays}'])}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Haftalık Puan Rozeti
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: score.isLeader
                    ? Colors.amber.withValues(alpha: 0.18)
                    : AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'leaderboard.points_short'.tr(args: ['${score.weeklyScore}']),
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: score.isLeader ? goldText : AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.blue.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'leaderboard.scoring_info'.tr(),
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).textTheme.bodyMedium?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
