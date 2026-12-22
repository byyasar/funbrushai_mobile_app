import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/device_config_service.dart';
import '../../core/services/sync_service.dart';
import '../../core/theme/app_button_styles.dart';
import '../../data/services/supabase_service.dart';

/// Apple App Store Guideline 5.1.1(v) uyumlu, e-posta doğrulama kodu (OTP) ile
/// onaylı uygulama içi hesap silme kartı.
class AccountDeletionSettingsCard extends StatefulWidget {
  final VoidCallback? onAccountDeleted;

  const AccountDeletionSettingsCard({
    super.key,
    this.onAccountDeleted,
  });

  @override
  State<AccountDeletionSettingsCard> createState() =>
      _AccountDeletionSettingsCardState();
}

class _AccountDeletionSettingsCardState
    extends State<AccountDeletionSettingsCard> {
  final SupabaseService _supabaseService = SupabaseService();

  Future<void> _openOtpDeletionDialog() async {
    final userEmail = _supabaseService.currentUserEmail;
    if (userEmail == null || userEmail.isEmpty) return;

    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AccountDeletionOtpDialog(
        email: userEmail,
        supabaseService: _supabaseService,
      ),
    );

    if (deleted == true && mounted) {
      await context.read<SyncService>().setStorageMode(StorageMode.local);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('account.delete_success'.tr()),
          backgroundColor: AppColors.greenSuccess,
          duration: const Duration(seconds: 4),
        ),
      );
      widget.onAccountDeleted?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userEmail = _supabaseService.currentUserEmail;
    final hasCloudAccount = userEmail != null && userEmail.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.redMissed.withValues(alpha: isDark ? 0.35 : 0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.redMissed
                      .withValues(alpha: isDark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_remove_rounded,
                  color: AppColors.redMissed,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'account.delete_title'.tr(),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasCloudAccount
                          ? 'account.delete_active_desc'.tr(args: [userEmail])
                          : 'account.delete_inactive_desc'.tr(),
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.secondaryTextDark
                            : AppColors.secondaryTextLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: ElevatedButton.icon(
              onPressed: hasCloudAccount ? _openOtpDeletionDialog : null,
              icon: const Icon(Icons.delete_forever_rounded, size: 18),
              label: Text('account.delete_button'.tr()),
              style: AppButtonStyles.destructive(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountDeletionOtpDialog extends StatefulWidget {
  final String email;
  final SupabaseService supabaseService;

  const _AccountDeletionOtpDialog({
    required this.email,
    required this.supabaseService,
  });

  @override
  State<_AccountDeletionOtpDialog> createState() =>
      _AccountDeletionOtpDialogState();
}

class _AccountDeletionOtpDialogState extends State<_AccountDeletionOtpDialog> {
  final TextEditingController _codeController = TextEditingController();
  bool _codeSent = false;
  bool _isSending = false;
  bool _isVerifying = false;
  String? _errorMessage;
  String? _infoMessage;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    setState(() {
      _isSending = true;
      _errorMessage = null;
      _infoMessage = null;
    });
    try {
      await widget.supabaseService.sendAccountDeletionOtp();
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _infoMessage = 'account.code_sent'.tr(args: [widget.email]);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _verifyAndDelete() async {
    final code = _codeController.text.trim();
    if (code.length < 6) {
      setState(() {
        _errorMessage = 'account.enter_otp_error'.tr();
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });
    try {
      await widget.supabaseService.verifyOtpAndDeleteAccount(code);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isVerifying = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isSending || _isVerifying;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.delete_forever_rounded, color: AppColors.redMissed),
          const SizedBox(width: 8),
          Expanded(child: Text('account.delete_button'.tr())),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'account.delete_confirm_body'.tr(args: [widget.email]),
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
            if (_infoMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.greenSuccess.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.greenSuccess.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  _infoMessage!,
                  style: const TextStyle(fontSize: 12, height: 1.35),
                ),
              ),
            ],
            if (_codeSent) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _codeController,
                enabled: !busy,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(8),
                ],
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                ),
                decoration: InputDecoration(
                  labelText: 'account.otp_label'.tr(),
                  hintText: '123456',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: busy ? null : _sendCode,
                  child: Text('account.resend_code'.tr()),
                ),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: const TextStyle(
                  color: AppColors.redMissed,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.of(context).pop(false),
          child: Text('common.cancel'.tr()),
        ),
        if (!_codeSent)
          ElevatedButton.icon(
            onPressed: busy ? null : _sendCode,
            icon: _isSending
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.mark_email_unread_rounded, size: 17),
            label: Text(
              _isSending ? 'account.sending'.tr() : 'account.send_code'.tr(),
            ),
            style: AppButtonStyles.primary(context),
          )
        else
          ElevatedButton.icon(
            onPressed: busy ? null : _verifyAndDelete,
            icon: _isVerifying
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.delete_forever_rounded, size: 17),
            label: Text(
              _isVerifying
                  ? 'account.deleting'.tr()
                  : 'account.confirm_and_delete'.tr(),
            ),
            style: AppButtonStyles.destructive(context),
          ),
      ],
    );
  }
}
