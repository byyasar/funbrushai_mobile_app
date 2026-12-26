import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/device_qr_config.dart';
import '../../core/services/device_config_service.dart';

class DeviceQrImportPreviewSheet extends StatelessWidget {
  final DeviceQrConfig importedConfig;
  final String currentDeviceId;
  final StorageMode currentStorageMode;
  final int pendingSyncCount;

  const DeviceQrImportPreviewSheet({
    super.key,
    required this.importedConfig,
    required this.currentDeviceId,
    required this.currentStorageMode,
    this.pendingSyncCount = 0,
  });

  static Future<bool> show(
    BuildContext context, {
    required DeviceQrConfig importedConfig,
    required String currentDeviceId,
    required StorageMode currentStorageMode,
    int pendingSyncCount = 0,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DeviceQrImportPreviewSheet(
        importedConfig: importedConfig,
        currentDeviceId: currentDeviceId,
        currentStorageMode: currentStorageMode,
        pendingSyncCount: pendingSyncCount,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.cardDark : AppColors.cardLight;
    final surfaceBg =
        isDark ? AppColors.inputFillDark : AppColors.inputFillLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    final storageModeLabel = importedConfig.storageMode == StorageMode.supabase
        ? 'device.mode_supabase'.tr()
        : 'device.mode_local'.tr();

    final serverLabel = importedConfig.customServer
        ? 'device.qr_server_custom'.tr(args: [importedConfig.host ?? ''])
        : 'device.qr_server_default'.tr();

    final maxSheetHeight = MediaQuery.of(context).size.height * 0.88;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: borderColor),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: secondaryTextColor.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.qr_code_2_rounded,
                              color: AppColors.primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'device.qr_import_title'.tr(),
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'device.qr_import_subtitle'.tr(),
                                  style: TextStyle(
                                    color: secondaryTextColor,
                                    fontSize: 13,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: surfaceBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor),
                        ),
                        child: Column(
                          children: [
                            _SummaryRow(
                              label: 'device.qr_field_current_device'.tr(),
                              value: currentDeviceId,
                              textColor: textColor,
                              secondaryTextColor: secondaryTextColor,
                            ),
                            Divider(height: 18, color: borderColor),
                            _SummaryRow(
                              label: 'device.qr_field_new_device'.tr(),
                              value: importedConfig.deviceId,
                              textColor: textColor,
                              secondaryTextColor: secondaryTextColor,
                              highlightValue: true,
                            ),
                            Divider(height: 18, color: borderColor),
                            _SummaryRow(
                              label: 'device.qr_field_storage_mode'.tr(),
                              value: storageModeLabel,
                              textColor: textColor,
                              secondaryTextColor: secondaryTextColor,
                            ),
                            Divider(height: 18, color: borderColor),
                            _SummaryRow(
                              label: 'device.qr_field_server'.tr(),
                              value: serverLabel,
                              textColor: textColor,
                              secondaryTextColor: secondaryTextColor,
                            ),
                            if (importedConfig.customServer) ...[
                              Divider(height: 18, color: borderColor),
                              _SummaryRow(
                                label: 'device.qr_field_api_key'.tr(),
                                value: importedConfig.maskedApiKey ?? '****',
                                textColor: textColor,
                                secondaryTextColor: secondaryTextColor,
                                monospaceValue: true,
                              ),
                            ],
                            if (importedConfig.hasCredentials) ...[
                              Divider(height: 18, color: borderColor),
                              _SummaryRow(
                                label: 'device.qr_field_account'.tr(),
                                value: importedConfig.accountEmail!,
                                textColor: textColor,
                                secondaryTextColor: secondaryTextColor,
                              ),
                              Divider(height: 18, color: borderColor),
                              _SummaryRow(
                                label: 'device.qr_field_password'.tr(),
                                value: '••••••••',
                                textColor: textColor,
                                secondaryTextColor: secondaryTextColor,
                                monospaceValue: true,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (importedConfig.isThirdPartyHost) ...[
                        const SizedBox(height: 12),
                        _BannerBox(
                          icon: Icons.warning_amber_rounded,
                          message: 'device.qr_warning_third_party_host'.tr(
                            args: [importedConfig.host ?? ''],
                          ),
                          accentColor: AppColors.redMissed,
                          isDark: isDark,
                        ),
                      ],
                      if (pendingSyncCount > 0) ...[
                        const SizedBox(height: 12),
                        _BannerBox(
                          icon: Icons.sync_problem_rounded,
                          message: 'device.qr_warning_pending_sync'.tr(
                            args: ['$pendingSyncCount'],
                          ),
                          accentColor: AppColors.amberAccent,
                          isDark: isDark,
                        ),
                      ],
                      const SizedBox(height: 12),
                      if (importedConfig.storageMode == StorageMode.local)
                        _BannerBox(
                          icon: Icons.info_outline_rounded,
                          message: 'device.qr_info_local_only'.tr(),
                          accentColor: AppColors.primary,
                          isDark: isDark,
                        )
                      else if (importedConfig.hasCredentials)
                        _BannerBox(
                          icon: Icons.login_rounded,
                          message: 'device.qr_info_auto_login'.tr(),
                          accentColor: AppColors.greenSuccess,
                          isDark: isDark,
                        )
                      else
                        _BannerBox(
                          icon: Icons.verified_user_outlined,
                          message: 'device.qr_info_cloud_auth_required'.tr(),
                          accentColor: AppColors.primary,
                          isDark: isDark,
                        ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: textColor,
                                side: BorderSide(color: borderColor),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                'common.cancel'.tr(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                'device.qr_import_apply'.tr(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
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
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color textColor;
  final Color secondaryTextColor;
  final bool highlightValue;
  final bool monospaceValue;

  const _SummaryRow({
    required this.label,
    required this.value,
    required this.textColor,
    required this.secondaryTextColor,
    this.highlightValue = false,
    this.monospaceValue = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Text(
            label,
            style: TextStyle(
              color: secondaryTextColor,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: highlightValue ? AppColors.primary : textColor,
              fontSize: 13.5,
              fontWeight: highlightValue ? FontWeight.w700 : FontWeight.w600,
              fontFamily: monospaceValue ? 'monospace' : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _BannerBox extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color accentColor;
  final bool isDark;

  const _BannerBox({
    required this.icon,
    required this.message,
    required this.accentColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: isDark ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accentColor.withValues(alpha: isDark ? 0.45 : 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: accentColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isDark ? AppColors.textDark : AppColors.textLight,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
