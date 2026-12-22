import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_locales.dart';

/// "Sistem Varsayılanı" + 10 desteklenen dil arasından seçim yapılabilen diyalog.
class LanguagePickerDialog extends StatelessWidget {
  final bool useSystemLocale;

  const LanguagePickerDialog({
    super.key,
    required this.useSystemLocale,
  });

  static Future<void> show(BuildContext context) async {
    final useSystem = await AppLocales.isUsingSystemLocale();
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => LanguagePickerDialog(useSystemLocale: useSystem),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentLocale = context.locale;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.language_rounded, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'language.picker_title'.tr(),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            _LanguageTile(
              leading: const Text('🌐', style: TextStyle(fontSize: 20)),
              title: 'language.system_default'.tr(),
              subtitle: 'language.system_default_subtitle'.tr(),
              selected: useSystemLocale,
              isDark: isDark,
              onTap: () async {
                await AppLocales.setUsingSystemLocale(true);
                if (!context.mounted) return;
                await context.resetLocale();
                if (!context.mounted) return;
                AppLocales.setActiveLocale(context.locale);
                Navigator.of(context).pop();
              },
            ),
            const Divider(height: 16),
            for (final opt in AppLocales.options)
              _LanguageTile(
                leading: Text(opt.flag, style: const TextStyle(fontSize: 20)),
                title: opt.nativeName,
                subtitle: opt.englishName,
                selected: !useSystemLocale &&
                    currentLocale.languageCode == opt.locale.languageCode &&
                    currentLocale.countryCode == opt.locale.countryCode,
                isDark: isDark,
                onTap: () async {
                  await AppLocales.setUsingSystemLocale(false);
                  if (!context.mounted) return;
                  await context.setLocale(opt.locale);
                  AppLocales.setActiveLocale(opt.locale);
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('common.close'.tr()),
        ),
      ],
    );
  }
}

class _LanguageTile extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _LanguageTile({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.primary.withValues(alpha: isDark ? 0.20 : 0.10)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? AppColors.primary : Colors.transparent,
        ),
      ),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: leading,
        title: Text(
          title,
          style: TextStyle(
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: selected ? AppColors.primary : null,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 11.5),
        ),
        trailing: selected
            ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
            : null,
        onTap: onTap,
      ),
    );
  }
}
