import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_button_styles.dart';
import '../../core/providers/mascot_provider.dart';
import '../../data/models/mascot_item.dart';
import '../../data/models/mascot_model.dart';
import '../../data/services/supabase_service.dart';
import '../widgets/app_banner.dart';
import '../widgets/mascot/mascot_accessory_icon.dart';
import '../widgets/mascot/mascot_view.dart';

class MascotWardrobeScreen extends StatefulWidget {
  final String? brushId;
  final String? userName;

  const MascotWardrobeScreen({
    super.key,
    this.brushId,
    this.userName,
  });

  @override
  State<MascotWardrobeScreen> createState() => _MascotWardrobeScreenState();
}

class _MascotWardrobeScreenState extends State<MascotWardrobeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  MascotItem? _previewItem;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _syncMascotWithLatestRecords();
  }

  Future<void> _syncMascotWithLatestRecords() async {
    try {
      if (widget.brushId != null && widget.brushId!.isNotEmpty) {
        final records =
            await SupabaseService().getAllRecordsForBrush(widget.brushId!);
        if (mounted && records.isNotEmpty) {
          context.read<MascotProvider>().syncWithBrushingRecords(
                records,
                brushId: widget.brushId,
              );
        }
      } else {
        final records = await SupabaseService().getAllRecordsForDevice();
        if (mounted && records.isNotEmpty) {
          context.read<MascotProvider>().syncWithBrushingRecords(records);
        }
      }
    } catch (e) {
      debugPrint('Error syncing mascot in wardrobe: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MascotProvider>();
    final mascot = provider.getMascotForBrush(widget.brushId);
    final displayMascot = _applyPreview(mascot);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            AppBanner(
              title: widget.userName != null && widget.userName!.isNotEmpty
                  ? '${mascot.displayName} (${widget.userName})'
                  : 'mascot.room_title'.tr(args: [mascot.displayName]),
              showBackButton: true,
            ),
            Expanded(
              child: NestedScrollView(
                physics: const BouncingScrollPhysics(),
                headerSliverBuilder: (context, innerBoxIsScrolled) => [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        children: [
                          // Stüdyo Giyinme Sahnesi
                          _buildStageCard(
                            context,
                            mascot,
                            displayMascot,
                            isDark,
                          ),
                          const SizedBox(height: 16),

                          // Modern Kategori TabBar
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.inputFillDark
                                  : AppColors.inputFillLight,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.borderDark
                                        .withValues(alpha: 0.45)
                                    : AppColors.borderLight,
                              ),
                            ),
                            child: TabBar(
                              controller: _tabController,
                              dividerColor: Colors.transparent,
                              indicatorSize: TabBarIndicatorSize.tab,
                              labelPadding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              indicator: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.primary,
                                    Color(0xFF1AA3FF),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.28),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              labelColor: Colors.white,
                              unselectedLabelColor: isDark
                                  ? AppColors.secondaryTextDark
                                  : AppColors.secondaryTextLight,
                              labelStyle: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                              unselectedLabelStyle: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                              tabs: [
                                Tab(
                                  height: 44,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.auto_awesome_rounded,
                                          size: 15,
                                        ),
                                        const SizedBox(width: 4),
                                        Text('mascot.tab_hats'.tr()),
                                      ],
                                    ),
                                  ),
                                ),
                                Tab(
                                  height: 44,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.checkroom_rounded,
                                          size: 15,
                                        ),
                                        const SizedBox(width: 4),
                                        Text('mascot.tab_costumes'.tr()),
                                      ],
                                    ),
                                  ),
                                ),
                                Tab(
                                  height: 44,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.auto_fix_high_rounded,
                                          size: 15,
                                        ),
                                        const SizedBox(width: 4),
                                        Text('mascot.tab_tools'.tr()),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                body: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildItemGrid(
                        context,
                        provider,
                        MascotItemCategory.hat,
                      ),
                      _buildItemGrid(
                        context,
                        provider,
                        MascotItemCategory.costume,
                      ),
                      _buildItemGrid(
                        context,
                        provider,
                        MascotItemCategory.tool,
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

  MascotModel _applyPreview(MascotModel mascot) {
    final preview = _previewItem;
    if (preview == null) return mascot;
    switch (preview.category) {
      case MascotItemCategory.hat:
        return mascot.copyWith(equippedHatId: preview.id);
      case MascotItemCategory.costume:
        return mascot.copyWith(equippedCostumeId: preview.id);
      case MascotItemCategory.tool:
        return mascot.copyWith(equippedToolId: preview.id);
    }
  }

  Widget _buildStageCard(
    BuildContext context,
    MascotModel mascot,
    MascotModel displayMascot,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [const Color(0xFF1D3342), AppColors.cardDark]
              : [const Color(0xFFEAF6FF), Colors.white],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: isDark ? 0.28 : 0.16),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.10),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Üst bilgi satırı: Seviye & Seri
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFB300), Color(0xFFFF8F00)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFB300).withValues(alpha: 0.28),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Colors.white,
                      size: 15,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'mascot.level_label'.tr(args: [mascot.level.toString()]),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF97316)
                      .withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                    Text(
                      'mascot.streak_days'
                          .tr(args: [mascot.streakDays.toString()]),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: isDark
                            ? Colors.orange.shade200
                            : const Color(0xFFEA580C),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Stüdyo ışıklı maskot vitrini
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 168,
                height: 168,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primaryLight
                          .withValues(alpha: isDark ? 0.22 : 0.24),
                      AppColors.primary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              MascotView(
                mascot: displayMascot,
                size: 168,
                showSpeechBubble: true,
              ),
            ],
          ),
          if (_previewItem != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.amberAccent
                    .withValues(alpha: isDark ? 0.22 : 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.amberAccent.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.visibility_rounded,
                    size: 14,
                    color: AppColors.amberAccent,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'mascot.preview_label'.tr(args: [_previewItem!.name]),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? Colors.amber.shade200
                            : const Color(0xFFB45309),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => setState(() => _previewItem = null),
                    child: Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: isDark
                          ? Colors.amber.shade200
                          : const Color(0xFFB45309),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),

          // XP İlerleme Çubuğu
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'mascot.level_progress'.tr(),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.secondaryTextDark
                      : AppColors.secondaryTextLight,
                ),
              ),
              Text(
                '${mascot.xpInCurrentLevel} / 200 XP',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.amberAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: mascot.levelProgress,
              minHeight: 8,
              backgroundColor: Colors.amber.withValues(alpha: 0.20),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFFB300)),
            ),
          ),
          const SizedBox(height: 14),

          // Mutluluk & Temizlik Barları
          Row(
            children: [
              Expanded(
                child: _buildWardrobeStatBar(
                  label: 'mascot.happiness'.tr(),
                  icon: '💖',
                  value: mascot.happiness / 100.0,
                  color: const Color(0xFFEC4899),
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildWardrobeStatBar(
                  label: 'mascot.hygiene'.tr(),
                  icon: '🧼',
                  value: mascot.hygiene / 100.0,
                  color: AppColors.primaryLight,
                  isDark: isDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemGrid(
    BuildContext context,
    MascotProvider provider,
    MascotItemCategory category,
  ) {
    final items =
        MascotItem.allItems.where((i) => i.category == category).toList();
    final mascot = provider.getMascotForBrush(widget.brushId);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.96,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isUnlocked = mascot.unlockedItemIds.contains(item.id);

        bool isEquipped = false;
        switch (category) {
          case MascotItemCategory.hat:
            isEquipped = mascot.equippedHatId == item.id;
            break;
          case MascotItemCategory.costume:
            isEquipped = mascot.equippedCostumeId == item.id;
            break;
          case MascotItemCategory.tool:
            isEquipped = mascot.equippedToolId == item.id;
            break;
        }

        final accentColor = _categoryAccent(category);
        final isPreviewing = _previewItem?.id == item.id;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: isEquipped
                ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.08)
                : isPreviewing
                    ? AppColors.amberAccent
                        .withValues(alpha: isDark ? 0.20 : 0.08)
                    : (isDark ? AppColors.cardDark : Colors.white),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isEquipped
                  ? AppColors.primary
                  : isPreviewing
                      ? AppColors.amberAccent
                      : (isDark
                          ? AppColors.borderDark.withValues(alpha: 0.45)
                          : AppColors.borderLight),
              width: (isEquipped || isPreviewing) ? 2.2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isEquipped
                    ? AppColors.primary.withValues(alpha: isDark ? 0.26 : 0.16)
                    : isPreviewing
                        ? AppColors.amberAccent
                            .withValues(alpha: isDark ? 0.24 : 0.16)
                        : Colors.black.withValues(alpha: isDark ? 0.14 : 0.04),
                blurRadius: (isEquipped || isPreviewing) ? 14 : 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () {
                HapticFeedback.selectionClick();
                if (isUnlocked) {
                  if (_previewItem != null) {
                    setState(() => _previewItem = null);
                  }
                  if (!isEquipped) {
                    provider.equipItem(item, brushId: widget.brushId);
                  }
                } else {
                  setState(() {
                    _previewItem = isPreviewing ? null : item;
                  });
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Üst satır: Gerçek vektör önizleme rozeti + Durum etiketi
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isUnlocked
                                ? accentColor
                                    .withValues(alpha: isDark ? 0.20 : 0.12)
                                : (isDark
                                    ? Colors.white.withValues(alpha: 0.06)
                                    : Colors.grey.withValues(alpha: 0.12)),
                            border: Border.all(
                              color: isEquipped
                                  ? AppColors.primary.withValues(alpha: 0.55)
                                  : isPreviewing
                                      ? AppColors.amberAccent
                                          .withValues(alpha: 0.65)
                                      : accentColor.withValues(
                                          alpha: isUnlocked ? 0.24 : 0.10,
                                        ),
                            ),
                          ),
                          child: Center(
                            child: Opacity(
                              opacity: isUnlocked || isPreviewing ? 1.0 : 0.65,
                              child: MascotAccessoryIcon(
                                item: item,
                                size: 44,
                                emptyIconColor: isDark
                                    ? AppColors.secondaryTextDark
                                    : AppColors.secondaryTextLight,
                              ),
                            ),
                          ),
                        ),
                        if (isEquipped)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppColors.primary, Color(0xFF1AA3FF)],
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 12,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  'mascot.equipped_badge'.tr(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (!isUnlocked)
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.amber
                                  .withValues(alpha: isDark ? 0.20 : 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.lock_rounded,
                              size: 15,
                              color: AppColors.amberAccent,
                            ),
                          ),
                      ],
                    ),

                    // Orta: İsim + Açıklama / Kilit koşulu
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: isUnlocked
                                ? (isDark
                                    ? AppColors.textDark
                                    : AppColors.textLight)
                                : (isDark
                                    ? AppColors.secondaryTextDark
                                    : AppColors.secondaryTextLight),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isUnlocked
                              ? item.description
                              : _buildUnlockRequirementText(item, mascot),
                          style: TextStyle(
                            fontSize: 10.5,
                            height: 1.25,
                            color: isUnlocked
                                ? (isDark
                                    ? AppColors.secondaryTextDark
                                    : AppColors.secondaryTextLight)
                                : AppColors.amberAccent,
                            fontWeight: isUnlocked
                                ? FontWeight.w500
                                : FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),

                    // Alt: Aksiyon butonu
                    SizedBox(
                      width: double.infinity,
                      height: 36,
                      child: ElevatedButton(
                        style: isEquipped
                            ? AppButtonStyles.tonal(
                                context,
                                color: AppColors.greenSuccess,
                                size: AppButtonSize.compact,
                              ).copyWith(
                                backgroundColor: WidgetStatePropertyAll(
                                  AppColors.greenSuccess
                                      .withValues(alpha: isDark ? 0.24 : 0.14),
                                ),
                                foregroundColor: const WidgetStatePropertyAll(
                                  AppColors.greenSuccess,
                                ),
                              )
                            : (isUnlocked
                                ? AppButtonStyles.primary(
                                    context,
                                    size: AppButtonSize.compact,
                                  )
                                : (isPreviewing
                                    ? AppButtonStyles.warning(
                                        context,
                                        size: AppButtonSize.compact,
                                      )
                                    : AppButtonStyles.tonal(
                                        context,
                                        color: isDark
                                            ? Colors.amber.shade300
                                            : AppColors.amberAccent,
                                        size: AppButtonSize.compact,
                                      ))),
                        onPressed: isEquipped
                            ? null
                            : () {
                                HapticFeedback.selectionClick();
                                if (isUnlocked) {
                                  if (_previewItem != null) {
                                    setState(() => _previewItem = null);
                                  }
                                  provider.equipItem(
                                    item,
                                    brushId: widget.brushId,
                                  );
                                } else {
                                  setState(() {
                                    _previewItem = isPreviewing ? null : item;
                                  });
                                }
                              },
                        child: Text(
                          isEquipped
                              ? 'mascot.equipped_check'.tr()
                              : (isUnlocked
                                  ? 'mascot.equip'.tr()
                                  : (isPreviewing
                                      ? 'mascot.previewing'.tr()
                                      : 'common.preview'.tr())),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Color _categoryAccent(MascotItemCategory category) {
    switch (category) {
      case MascotItemCategory.hat:
        return AppColors.amberAccent;
      case MascotItemCategory.costume:
        return AppColors.purpleAccent;
      case MascotItemCategory.tool:
        return AppColors.tealAccent;
    }
  }

  String _buildUnlockRequirementText(MascotItem item, MascotModel mascot) {
    final bestStreak = mascot.maxStreak > mascot.streakDays
        ? mascot.maxStreak
        : mascot.streakDays;
    final parts = <String>[];
    if (item.requiredStreak > 0) {
      parts.add(
        'mascot.req_streak'.tr(
          args: [
            item.requiredStreak.toString(),
            bestStreak.toString(),
            item.requiredStreak.toString(),
          ],
        ),
      );
    }
    if (item.requiredXp > 0) {
      parts.add('${item.requiredXp} XP (${mascot.xp}/${item.requiredXp})');
    }
    if (parts.isEmpty) return item.description;
    return parts.join(' • ');
  }

  Widget _buildWardrobeStatBar({
    required String label,
    required String icon,
    required double value,
    required Color color,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(icon, style: const TextStyle(fontSize: 12)),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.textDark : AppColors.textLight,
                  ),
                ),
              ],
            ),
            Text(
              '%${(value * 100).toInt()}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: color.withValues(alpha: isDark ? 0.22 : 0.15),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
