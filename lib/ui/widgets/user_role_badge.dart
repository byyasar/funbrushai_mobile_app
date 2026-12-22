import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class UserRoles {
  static const String parent = 'ebeveyn';
  static const String child = 'cocuk';

  static String? normalize(String? raw) {
    if (raw == null) return null;
    final val = raw.trim().toLowerCase();
    if (val == parent || val == 'parent') return parent;
    if (val == child || val == 'child' || val == 'çocuk') return child;
    return null;
  }

  static String labelOf(String? role) {
    final norm = normalize(role);
    if (norm == parent) return 'roles.parent'.tr();
    if (norm == child) return 'roles.child'.tr();
    return '';
  }

  static Color colorOf(String? role) {
    final norm = normalize(role);
    if (norm == parent) return AppColors.purpleAccent;
    if (norm == child) return AppColors.tealAccent;
    return AppColors.secondaryTextLight;
  }

  static IconData iconOf(String? role) {
    final norm = normalize(role);
    if (norm == parent) return Icons.shield_rounded;
    if (norm == child) return Icons.star_rounded;
    return Icons.person_outline_rounded;
  }
}

class UserRoleBadge extends StatelessWidget {
  final String? role;
  final bool compact;
  final bool iconOnly;

  const UserRoleBadge({
    super.key,
    required this.role,
    this.compact = false,
    this.iconOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = UserRoles.normalize(role);
    if (normalized == null) return const SizedBox.shrink();

    final isParent = normalized == UserRoles.parent;
    final color = isParent ? AppColors.purpleAccent : AppColors.tealAccent;
    final icon = isParent ? Icons.shield_rounded : Icons.star_rounded;
    final label = isParent ? 'roles.parent'.tr() : 'roles.child'.tr();

    if (iconOnly) {
      return Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.5),
        ),
        child: Icon(
          icon,
          size: compact ? 9 : 11,
          color: Colors.white,
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5.5 : 8,
        vertical: compact ? 1.8 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(compact ? 8 : 10),
        border: Border.all(
          color: color.withValues(alpha: 0.32),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: compact ? 10 : 12.5,
            color: color,
          ),
          SizedBox(width: compact ? 2.5 : 4),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 9 : 11,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class UserRoleSelector extends StatelessWidget {
  final String? selectedRole;
  final ValueChanged<String?> onChanged;
  final bool allowClear;

  const UserRoleSelector({
    super.key,
    required this.selectedRole,
    required this.onChanged,
    this.allowClear = true,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = UserRoles.normalize(selectedRole);

    return Row(
      children: [
        Expanded(
          child: _buildOption(
            context,
            value: UserRoles.parent,
            label: 'roles.parent'.tr(),
            icon: Icons.shield_rounded,
            color: AppColors.purpleAccent,
            isSelected: normalized == UserRoles.parent,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildOption(
            context,
            value: UserRoles.child,
            label: 'roles.child'.tr(),
            icon: Icons.star_rounded,
            color: AppColors.tealAccent,
            isSelected: normalized == UserRoles.child,
          ),
        ),
      ],
    );
  }

  Widget _buildOption(
    BuildContext context, {
    required String value,
    required String label,
    required IconData icon,
    required Color color,
    required bool isSelected,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isSelected
        ? color
        : (isDark
            ? AppColors.borderDark.withValues(alpha: 0.5)
            : AppColors.borderLight);

    return Material(
      color: isSelected
          ? color.withValues(alpha: isDark ? 0.24 : 0.12)
          : (isDark ? AppColors.inputFillDark : AppColors.inputFillLight),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor, width: isSelected ? 1.8 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          if (isSelected && allowClear) {
            onChanged(null);
          } else {
            onChanged(value);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: isSelected
                    ? color
                    : (isDark
                        ? AppColors.secondaryTextDark
                        : AppColors.secondaryTextLight),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    color: isSelected
                        ? color
                        : (isDark ? AppColors.textDark : AppColors.textLight),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
