import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_locales.dart';
import '../../core/theme/app_button_styles.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/services/device_config_service.dart';
import '../../core/services/sync_service.dart';
import '../../features/avatar_editor/presentation/screens/avatar_editor_screen.dart';
import '../screens/device_settings_screen.dart';
import '../screens/music_editor_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/toothbrush_card_screen.dart';
import 'language_picker_dialog.dart';
import 'parent_gate_dialog.dart';

class AppDrawer extends StatelessWidget {
  final VoidCallback? onRefreshNeeded;

  const AppDrawer({super.key, this.onRefreshNeeded});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Drawer(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [AppColors.primaryDark, AppColors.primaryLightDark]
                    : [AppColors.primary, AppColors.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      image: const DecorationImage(
                        image: AssetImage('assets/icon/app_icon.jpg'),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'FunBrush AI',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Consumer<SyncService>(
                  builder: (context, syncService, _) {
                    final isLocal =
                        syncService.storageMode == StorageMode.local;
                    final accentColor = isLocal
                        ? AppColors.greenSuccess
                        : AppColors.primary;
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                      child: Material(
                        color: accentColor.withValues(
                          alpha: isDark ? 0.16 : 0.09,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () async {
                            final navigator = Navigator.of(context);
                            navigator.pop();
                            final verified = await ParentGateDialog.verify(
                              navigator.context,
                            );
                            if (!verified) return;
                            await navigator.push(
                              MaterialPageRoute(
                                builder: (_) => const DeviceSettingsScreen(),
                              ),
                            );
                            onRefreshNeeded?.call();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isLocal
                                      ? Icons.phone_android_rounded
                                      : Icons.cloud_done_rounded,
                                  color: accentColor,
                                  size: 18,
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isLocal
                                            ? 'drawer.offline_mode'.tr()
                                            : 'drawer.cloud_mode'.tr(),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                          color: accentColor,
                                        ),
                                      ),
                                      Text(
                                        isLocal
                                            ? 'drawer.offline_subtitle'.tr()
                                            : (syncService.pendingCount > 0
                                                ? 'drawer.cloud_pending'.tr(
                                                    args: [
                                                      '${syncService.pendingCount}'
                                                    ],
                                                  )
                                                : 'drawer.cloud_synced'.tr()),
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: isDark
                                              ? AppColors.secondaryTextDark
                                              : AppColors.secondaryTextLight,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 18,
                                  color: accentColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.home_rounded, color: AppColors.primary),
                  title: Text('drawer.home'.tr()),
                  onTap: () {
                    Navigator.pop(context); // Close drawer
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.cleaning_services_rounded, color: Color(0xFF2563EB)),
                  title: Text('drawer.toothbrushes'.tr()),
                  subtitle: Text('drawer.toothbrushes_subtitle'.tr(), style: const TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () async {
                    Navigator.pop(context); // Close drawer
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ToothbrushCardScreen(),
                      ),
                    );
                    onRefreshNeeded?.call();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.settings_input_composite_rounded, color: AppColors.primary),
                  title: Text('drawer.device_settings'.tr()),
                  subtitle: Text('drawer.device_settings_subtitle'.tr(), style: const TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () async {
                    final navigator = Navigator.of(context);
                    navigator.pop(); // Close drawer
                    final verified = await ParentGateDialog.verify(
                      navigator.context,
                    );
                    if (!verified) return;
                    await navigator.push(
                      MaterialPageRoute(
                        builder: (_) => const DeviceSettingsScreen(),
                      ),
                    );
                    onRefreshNeeded?.call();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.account_circle_rounded, color: Color(0xFF059669)),
                  title: Text('drawer.edit_profile'.tr()),
                  subtitle: Text('drawer.edit_profile_subtitle'.tr(), style: const TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () async {
                    final navigator = Navigator.of(context);
                    navigator.pop(); // Close drawer
                    final verified = await ParentGateDialog.verify(
                      navigator.context,
                    );
                    if (!verified) return;
                    await navigator.push(
                      MaterialPageRoute(
                        builder: (_) => const SettingsScreen(),
                      ),
                    );
                    onRefreshNeeded?.call();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.face_retouching_natural_rounded, color: Color(0xFFEC4899)),
                  title: Text('drawer.avatar_creator'.tr()),
                  subtitle: Text('drawer.avatar_creator_subtitle'.tr(), style: const TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () async {
                    Navigator.pop(context);
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AvatarEditorScreen(),
                      ),
                    );
                    onRefreshNeeded?.call();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.music_note_rounded, color: Colors.purple),
                  title: Text('drawer.music_editor'.tr()),
                  subtitle: Text('drawer.music_editor_subtitle'.tr(), style: const TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () async {
                    Navigator.pop(context); // Close drawer
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MusicEditorScreen(),
                      ),
                    );
                    onRefreshNeeded?.call();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.language_rounded, color: Color(0xFF0EA5E9)),
                  title: Text('language.title'.tr()),
                  subtitle: Text(
                    '${AppLocales.flagFor(context.locale)} ${AppLocales.nativeNameFor(context.locale)}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                  onTap: () async {
                    await LanguagePickerDialog.show(context);
                    onRefreshNeeded?.call();
                  },
                ),
                // Theme Toggle
                Consumer<ThemeProvider>(
                  builder: (context, themeProvider, child) {
                    return SwitchListTile(
                      title: Text('drawer.dark_theme'.tr()),
                      secondary: Icon(
                        themeProvider.isDarkMode
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: AppColors.primary,
                      ),
                      value: themeProvider.isDarkMode,
                      onChanged: (bool value) {
                        themeProvider.setThemeMode(
                          value ? ThemeMode.dark : ThemeMode.light,
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
          if (Platform.isAndroid) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(
                Icons.exit_to_app_rounded,
                color: AppColors.redMissed,
              ),
              title: Text(
                'drawer.exit_app'.tr(),
                style: const TextStyle(
                  color: AppColors.redMissed,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => _confirmExit(context),
            ),
          ] else
            const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.only(bottom: 12.0, top: 4.0),
            child: Text(
              'drawer.version'.tr(args: ['1.0.0']),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.grey,
                  ),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }

  Future<void> _confirmExit(BuildContext context) async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('drawer.exit_app'.tr()),
        content: Text('drawer.exit_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('common.cancel'.tr()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: AppButtonStyles.destructive(ctx),
            child: Text('common.exit'.tr()),
          ),
        ],
      ),
    );

    if (shouldExit == true) {
      if (Platform.isAndroid) {
        await SystemNavigator.pop();
      } else {
        exit(0);
      }
    }
  }
}
