import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/mascot_provider.dart';
import '../../../data/models/mascot_model.dart';
import '../../screens/mascot_wardrobe_screen.dart';
import 'mascot_view.dart';

class MascotHomeCard extends StatelessWidget {
  final String? userName;
  final String? userAvatarUrl;
  final String? brushId;

  const MascotHomeCard({
    super.key,
    this.userName,
    this.userAvatarUrl,
    this.brushId,
  });

  void _showNameDialog(
    BuildContext context,
    MascotProvider provider,
    MascotModel mascot,
  ) {
    final controller = TextEditingController(text: mascot.customName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          userName != null && userName!.isNotEmpty
              ? 'mascot.name_dialog_title_user'.tr(args: [userName!])
              : 'mascot.name_dialog_title'.tr(),
        ),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'mascot.name_label'.tr(),
            hintText: 'mascot.name_hint'.tr(),
          ),
          maxLength: 15,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('common.cancel'.tr()),
          ),
          ElevatedButton(
            onPressed: () {
              provider.setCustomName(controller.text, brushId: brushId);
              Navigator.pop(ctx);
            },
            child: Text('common.save'.tr()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MascotProvider>();
    final mascot = provider.getMascotForBrush(brushId);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color statusColor;
    switch (mascot.mood) {
      case MascotMood.sparkling:
        statusColor = AppColors.amberAccent;
        break;
      case MascotMood.happy:
        statusColor = AppColors.greenSuccess;
        break;
      case MascotMood.sleepy:
        statusColor = const Color(0xFFF59E0B);
        break;
      case MascotMood.dirtyMicrobes:
        statusColor = AppColors.redMissed;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [AppColors.cardDark, const Color(0xFF1D2F38)]
              : [Colors.white, const Color(0xFFF6FAFF)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: mascot.mood == MascotMood.dirtyMicrobes
              ? AppColors.redMissed.withValues(alpha: 0.45)
              : AppColors.primary.withValues(alpha: isDark ? 0.28 : 0.16),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (mascot.mood == MascotMood.dirtyMicrobes
                    ? AppColors.redMissed
                    : AppColors.primary)
                .withValues(alpha: isDark ? 0.16 : 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Üst Başlık: İsim + Düzenle + Seviye Rozeti
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        mascot.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color:
                              isDark ? AppColors.textDark : AppColors.textLight,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Material(
                      color: AppColors.primary
                          .withValues(alpha: isDark ? 0.20 : 0.10),
                      borderRadius: BorderRadius.circular(8),
                      child: InkWell(
                        onTap: () => _showNameDialog(context, provider, mascot),
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.all(5),
                          child: Icon(
                            Icons.edit_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFB300), Color(0xFFFF8F00)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFB300).withValues(alpha: 0.30),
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
                    const SizedBox(width: 3),
                    Text(
                      'mascot.level_short'.tr(args: [mascot.level.toString()]),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Orta Bölüm: Sahneli Maskot + İstatistikler
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 114,
                height: 114,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      statusColor.withValues(alpha: isDark ? 0.22 : 0.14),
                      statusColor.withValues(alpha: 0.02),
                    ],
                  ),
                  border: Border.all(
                    color: statusColor.withValues(alpha: isDark ? 0.25 : 0.16),
                    width: 1.2,
                  ),
                ),
                child: Center(
                  child: MascotView(
                    mascot: mascot,
                    size: 100,
                    onTap: () {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${mascot.displayName}: "${mascot.moodMessage}"',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor
                            .withValues(alpha: isDark ? 0.18 : 0.11),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.25),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        mascot.moodMessage,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.92)
                              : statusColor,
                          height: 1.25,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 9),
                    _buildStatBar(
                      context,
                      label: 'mascot.happiness'.tr(),
                      icon: '💖',
                      value: mascot.happiness / 100.0,
                      color: const Color(0xFFEC4899),
                    ),
                    const SizedBox(height: 7),
                    _buildStatBar(
                      context,
                      label: 'mascot.hygiene'.tr(),
                      icon: '🧼',
                      value: mascot.hygiene / 100.0,
                      color: AppColors.primaryLight,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _buildMiniChip(
                          emoji: '🔥',
                          label: 'mascot.streak_days'
                              .tr(args: [mascot.streakDays.toString()]),
                          color: const Color(0xFFF97316),
                          isDark: isDark,
                        ),
                        _buildMiniChip(
                          emoji: '⚡',
                          label: '${mascot.xpInCurrentLevel}/200 XP',
                          color: AppColors.primary,
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Alt Aksiyon Butonu (Gardırop — Fırçalamayı Başlat ile aynı tema)
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                colors: isDark
                    ? const [Color(0xFF1E6BF1), AppColors.primary, Color(0xFF00ACC1)]
                    : const [AppColors.primary, Color(0xFF1AA3FF), AppColors.tealLight],
                stops: const [0.0, 0.55, 1.0],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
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
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  Positioned(
                    top: -18,
                    right: -12,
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
                      borderRadius: BorderRadius.circular(14),
                      splashColor: Colors.white.withValues(alpha: 0.24),
                      highlightColor: Colors.white.withValues(alpha: 0.10),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MascotWardrobeScreen(
                              brushId: brushId,
                              userName: userName,
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 14,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.checkroom_rounded,
                              size: 19,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'mascot.wardrobe_button'.tr(),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.15,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniChip({
    required String emoji,
    required String label,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.20 : 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 11)),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white.withValues(alpha: 0.9) : color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatBar(
    BuildContext context, {
    required String label,
    required String icon,
    required double value,
    required Color color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(icon, style: const TextStyle(fontSize: 11)),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.secondaryTextDark
                        : AppColors.secondaryTextLight,
                  ),
                ),
              ],
            ),
            Text(
              '%${(value * 100).toInt()}',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: color.withValues(alpha: isDark ? 0.22 : 0.14),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
