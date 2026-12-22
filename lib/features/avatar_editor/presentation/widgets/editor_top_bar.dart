import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';

class EditorTopBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool canUndo;
  final bool canRedo;
  final bool isSaving;
  final VoidCallback onClose;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onRandomize;
  final VoidCallback onReset;
  final VoidCallback onSave;

  const EditorTopBar({
    super.key,
    required this.title,
    this.subtitle,
    required this.canUndo,
    required this.canRedo,
    required this.isSaving,
    required this.onClose,
    required this.onUndo,
    required this.onRedo,
    required this.onRandomize,
    required this.onReset,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [
                  Color(0xFF0D3B8E),
                  AppColors.primaryDark,
                  Color(0xFF007A87),
                ]
              : const [
                  AppColors.primary,
                  Color(0xFF1AA3FF),
                  AppColors.tealLight,
                ],
          stops: const [0.0, 0.58, 1.0],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(26),
          bottomRight: Radius.circular(26),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: isDark ? 0.30 : 0.24),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(26),
          bottomRight: Radius.circular(26),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -36,
              right: -24,
              child: IgnorePointer(
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -24,
              left: 36,
              child: IgnorePointer(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        _topIconButton(
                          icon: Icons.close_rounded,
                          tooltip: 'common.close'.tr(),
                          onPressed: isSaving
                              ? null
                              : () {
                                  HapticFeedback.selectionClick();
                                  onClose();
                                },
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              if (subtitle != null && subtitle!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.person_rounded,
                                      size: 13,
                                      color: Colors.white.withValues(alpha: 0.85),
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        subtitle!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.88),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildSaveButton(),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            _actionChip(
                              icon: Icons.undo_rounded,
                              label: 'avatar.undo'.tr(),
                              onTap: canUndo && !isSaving
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      onUndo();
                                    }
                                  : null,
                            ),
                            const SizedBox(width: 6),
                            _actionChip(
                              icon: Icons.redo_rounded,
                              label: 'avatar.redo'.tr(),
                              onTap: canRedo && !isSaving
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      onRedo();
                                    }
                                  : null,
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            _actionChip(
                              icon: Icons.auto_awesome_rounded,
                              label: 'avatar.randomize'.tr(),
                              highlighted: true,
                              onTap: isSaving
                                  ? null
                                  : () {
                                      HapticFeedback.lightImpact();
                                      onRandomize();
                                    },
                            ),
                            const SizedBox(width: 6),
                            _actionChip(
                              icon: Icons.restart_alt_rounded,
                              label: 'avatar.reset'.tr(),
                              onTap: isSaving
                                  ? null
                                  : () {
                                      HapticFeedback.selectionClick();
                                      onReset();
                                    },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isSaving
              ? null
              : () {
                  HapticFeedback.mediumImpact();
                  onSave();
                },
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSaving)
                  const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  )
                else
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 17,
                    color: AppColors.primary,
                  ),
                const SizedBox(width: 6),
                Text(
                  isSaving ? 'brushing.saving'.tr() : 'common.save'.tr(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.24),
            width: 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(13),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(icon, color: Colors.white, size: 21),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionChip({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    bool highlighted = false,
  }) {
    final enabled = onTap != null;
    final bgColor = highlighted && enabled
        ? Colors.white.withValues(alpha: 0.28)
        : Colors.white.withValues(alpha: enabled ? 0.16 : 0.07);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: Colors.white.withValues(
            alpha: highlighted && enabled ? 0.40 : (enabled ? 0.18 : 0.08),
          ),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: Colors.white.withValues(alpha: enabled ? 1.0 : 0.4),
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: enabled ? 1.0 : 0.4),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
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
