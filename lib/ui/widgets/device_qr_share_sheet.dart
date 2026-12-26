import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/device_qr_config.dart';
import '../../core/services/device_config_service.dart';
import '../../core/services/device_qr_config_codec.dart';
import 'device_qr_code_widget.dart';

/// Bottom sheet displaying a shareable QR code for the active BrushAI device
/// settings, with opt-in support for custom server settings and account
/// credentials, and automatic dismissal when backgrounded while sensitive data
/// is visible.
class DeviceQrShareSheet extends StatefulWidget {
  final String deviceId;
  final StorageMode storageMode;
  final String dbUrl;
  final String apiKey;
  final bool? isCustomServerOverride;
  final String? accountEmail;
  final String? accountPassword;

  const DeviceQrShareSheet({
    super.key,
    required this.deviceId,
    required this.storageMode,
    required this.dbUrl,
    required this.apiKey,
    this.isCustomServerOverride,
    this.accountEmail,
    this.accountPassword,
  });

  static Future<void> show(
    BuildContext context, {
    required String deviceId,
    required StorageMode storageMode,
    required String dbUrl,
    required String apiKey,
    bool? isCustomServerOverride,
    String? accountEmail,
    String? accountPassword,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DeviceQrShareSheet(
        deviceId: deviceId,
        storageMode: storageMode,
        dbUrl: dbUrl,
        apiKey: apiKey,
        isCustomServerOverride: isCustomServerOverride,
        accountEmail: accountEmail,
        accountPassword: accountPassword,
      ),
    );
  }

  @override
  State<DeviceQrShareSheet> createState() => _DeviceQrShareSheetState();
}

class _DeviceQrShareSheetState extends State<DeviceQrShareSheet>
    with WidgetsBindingObserver {
  late bool _hasCustomServer;
  bool _includeCustomServer = false;
  bool _includeCredentials = false;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _hasCustomServer = _resolveHasCustomServer();
    _emailController = TextEditingController(text: widget.accountEmail ?? '');
    _passwordController =
        TextEditingController(text: widget.accountPassword ?? '');
  }

  @override
  void didUpdateWidget(covariant DeviceQrShareSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    final updated = _resolveHasCustomServer();
    if (updated != _hasCustomServer) {
      _hasCustomServer = updated;
      if (!_hasCustomServer) {
        _includeCustomServer = false;
      }
    }
    if (widget.storageMode != StorageMode.supabase && _includeCredentials) {
      _includeCredentials = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final hasSensitiveVisible =
        (_hasCustomServer && _includeCustomServer) || _includeCredentials;
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.inactive) &&
        hasSensitiveVisible &&
        mounted) {
      Navigator.of(context).maybePop();
    }
  }

  bool _resolveHasCustomServer() {
    return widget.isCustomServerOverride ??
        DeviceQrConfigCodec.isCustomServer(
          dbUrl: widget.dbUrl,
          apiKey: widget.apiKey,
        );
  }

  String _errorMessageFor(DeviceQrDecodeError error) {
    switch (error) {
      case DeviceQrDecodeError.forbiddenSecretKey:
        return 'device.qr_err_forbidden_secret'.tr();
      case DeviceQrDecodeError.insecureUrl:
        return 'device.qr_err_insecure_url'.tr();
      case DeviceQrDecodeError.blockedHost:
        return 'device.qr_err_blocked_host'.tr();
      case DeviceQrDecodeError.invalidCredentials:
        return 'device.qr_err_invalid_credentials'.tr();
      default:
        return 'device.qr_err_invalid_data'.tr();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.cardDark : AppColors.cardLight;
    final primaryTextColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final chipBgColor =
        isDark ? AppColors.inputFillDark : AppColors.inputFillLight;

    final bool customServerActive = _hasCustomServer && _includeCustomServer;
    final bool isSupabaseMode = widget.storageMode == StorageMode.supabase;
    final bool credentialsActive = isSupabaseMode && _includeCredentials;

    final String trimmedEmail = _emailController.text.trim();
    final String trimmedPassword = _passwordController.text.trim();
    final bool credentialsIncomplete =
        credentialsActive && (trimmedEmail.isEmpty || trimmedPassword.isEmpty);

    final config = DeviceQrConfig(
      deviceId: widget.deviceId,
      storageMode: widget.storageMode,
      customServer: customServerActive,
      dbUrl: customServerActive ? widget.dbUrl : null,
      apiKey: customServerActive ? widget.apiKey : null,
      accountEmail: credentialsActive ? trimmedEmail : null,
      accountPassword: credentialsActive ? trimmedPassword : null,
    );
    final encodeResult = DeviceQrConfigCodec.encode(config);
    final bool canShowQr = !credentialsIncomplete && encodeResult.isSuccess;
    final String? qrErrorMessage = credentialsIncomplete
        ? 'device.qr_credentials_hint'.tr()
        : (encodeResult.error != null
            ? _errorMessageFor(encodeResult.error!)
            : null);

    final storageLabel = widget.storageMode == StorageMode.local
        ? 'device.mode_local'.tr()
        : 'device.mode_supabase'.tr();

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'device.qr_share_title'.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: primaryTextColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'device.qr_share_subtitle'.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: secondaryTextColor,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _SummaryChip(
                  icon: Icons.devices_rounded,
                  label: widget.deviceId.trim(),
                  backgroundColor: chipBgColor,
                  borderColor: borderColor,
                  textColor: primaryTextColor,
                  iconColor: AppColors.primary,
                ),
                _SummaryChip(
                  icon: widget.storageMode == StorageMode.local
                      ? Icons.phone_android_rounded
                      : Icons.cloud_done_rounded,
                  label: storageLabel,
                  backgroundColor: chipBgColor,
                  borderColor: borderColor,
                  textColor: primaryTextColor,
                  iconColor: widget.storageMode == StorageMode.local
                      ? AppColors.greenSuccess
                      : AppColors.primary,
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (canShowQr)
              Center(
                child: DeviceQrCodeWidget(
                  data: encodeResult.payload!,
                  size: 240,
                ),
              )
            else
              _ErrorBox(
                message: qrErrorMessage ?? 'device.qr_err_invalid_data'.tr(),
                isDark: isDark,
              ),
            const SizedBox(height: 16),
            if (isSupabaseMode) ...[
              Material(
                color: chipBgColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: borderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: SwitchListTile(
                  value: _includeCredentials,
                  onChanged: (value) {
                    setState(() {
                      _includeCredentials = value;
                      if (!value) {
                        _passwordController.clear();
                      }
                    });
                  },
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.amberAccent,
                  title: Text(
                    'device.qr_include_credentials'.tr(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: primaryTextColor,
                    ),
                  ),
                  subtitle: Text(
                    'device.qr_include_credentials_sub'.tr(),
                    style: TextStyle(
                      fontSize: 12,
                      color: secondaryTextColor,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
              if (credentialsActive) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(fontSize: 13.5, color: primaryTextColor),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: chipBgColor,
                    labelText: 'device.qr_credentials_email_label'.tr(),
                    labelStyle:
                        TextStyle(fontSize: 13, color: secondaryTextColor),
                    prefixIcon: Icon(
                      Icons.email_outlined,
                      size: 18,
                      color: secondaryTextColor,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(fontSize: 13.5, color: primaryTextColor),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: chipBgColor,
                    labelText: 'device.qr_credentials_password_label'.tr(),
                    labelStyle:
                        TextStyle(fontSize: 13, color: secondaryTextColor),
                    prefixIcon: Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: secondaryTextColor,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                        color: secondaryTextColor,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
            ],
            if (_hasCustomServer) ...[
              Material(
                color: chipBgColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: borderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: SwitchListTile(
                  value: _includeCustomServer,
                  onChanged: (value) {
                    setState(() {
                      _includeCustomServer = value;
                    });
                  },
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.amberAccent,
                  title: Text(
                    'device.qr_include_custom_server'.tr(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: primaryTextColor,
                    ),
                  ),
                  subtitle: Text(
                    'device.qr_include_custom_server_sub'.tr(),
                    style: TextStyle(
                      fontSize: 12,
                      color: secondaryTextColor,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (credentialsActive) ...[
              _StatusBanner(
                isWarning: true,
                isDanger: true,
                message: 'device.qr_credentials_warning'.tr(),
                isDark: isDark,
              ),
              if (customServerActive) const SizedBox(height: 10),
            ],
            if (!credentialsActive || customServerActive)
              _StatusBanner(
                isWarning: customServerActive,
                message: customServerActive
                    ? 'device.qr_custom_server_warning'.tr()
                    : 'device.qr_standard_info'.tr(),
                isDark: isDark,
              ),
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'common.close'.tr(),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final Color iconColor;

  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final bool isWarning;
  final bool isDanger;
  final String message;
  final bool isDark;

  const _StatusBanner({
    required this.isWarning,
    this.isDanger = false,
    required this.message,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = isDanger
        ? AppColors.redMissed
        : (isWarning ? AppColors.amberAccent : AppColors.primary);
    final bgColor = accentColor.withValues(alpha: isDark ? 0.16 : 0.10);
    final borderColor = accentColor.withValues(alpha: isDark ? 0.45 : 0.30);
    final textColor = isDark
        ? (isDanger
            ? const Color(0xFFFCA5A5)
            : (isWarning ? AppColors.amberLight : AppColors.primaryLight))
        : (isDanger
            ? const Color(0xFFB91C1C)
            : (isWarning ? const Color(0xFF92400E) : const Color(0xFF1E40AF)));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isWarning
                ? Icons.warning_amber_rounded
                : Icons.info_outline_rounded,
            size: 20,
            color: isDark ? textColor : accentColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                color: textColor,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  final bool isDark;

  const _ErrorBox({
    required this.message,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark
        ? AppColors.redMissed.withValues(alpha: 0.18)
        : AppColors.missedLight;
    final borderColor =
        AppColors.redMissed.withValues(alpha: isDark ? 0.55 : 0.40);
    final textColor = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: isDark ? textColor : AppColors.redMissed,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: textColor,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
