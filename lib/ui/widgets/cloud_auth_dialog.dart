import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/kvkk_constants.dart';
import '../../core/theme/app_button_styles.dart';
import '../../core/utils/cloud_connection_error_helper.dart';
import '../../data/services/supabase_service.dart';

class CloudAuthResult {
  final String deviceId;
  final bool isNewRegistration;

  const CloudAuthResult({
    required this.deviceId,
    required this.isNewRegistration,
  });
}

/// Local moddan Supabase Bulut moduna geçişte Cihaz ID & 8 haneli parola
/// doğrulaması ve kayıtlı olmayan cihazlar için kayıt ol akışı sunan diyalog.
/// Kullanıcı vazgeçerse `null` döner ve uygulama Local modda kalır.
class CloudAuthDialog extends StatefulWidget {
  final String? initialDeviceId;

  const CloudAuthDialog({super.key, this.initialDeviceId});

  static Future<CloudAuthResult?> show(
    BuildContext context, {
    String? initialDeviceId,
  }) {
    return showDialog<CloudAuthResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CloudAuthDialog(initialDeviceId: initialDeviceId),
    );
  }

  @override
  State<CloudAuthDialog> createState() => _CloudAuthDialogState();
}

class _CloudAuthDialogState extends State<CloudAuthDialog> {
  final SupabaseService _supabaseService = SupabaseService();
  final TextEditingController _deviceIdController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  bool _isRegisterTab = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _isResendingConfirmation = false;
  bool _notRegisteredPrompt = false;
  String? _pendingConfirmationEmail;
  String? _infoMessage;
  String? _errorMessage;
  String _activeHost = '';

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDeviceId?.trim() ?? '';
    if (initial.isNotEmpty) {
      _deviceIdController.text = initial;
    }
    _loadActiveHost();
  }

  Future<void> _loadActiveHost() async {
    final host = await _supabaseService.getActiveSupabaseHost();
    if (mounted) {
      setState(() => _activeHost = host);
    }
  }

  @override
  void dispose() {
    _deviceIdController.dispose();
    _passwordController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());
  }

  void _switchTab(bool register) {
    if (_isSubmitting) return;
    setState(() {
      _isRegisterTab = register;
      _errorMessage = null;
      _notRegisteredPrompt = false;
    });
  }

  Future<void> _handleLogin() async {
    final id = _deviceIdController.text.trim();
    final email = _emailController.text.trim();
    final pass = _passwordController.text.trim();

    if (!_isValidEmail(email)) {
      setState(() => _errorMessage = 'cloud.invalid_email'.tr());
      return;
    }
    if (pass.length < 8) {
      setState(() => _errorMessage = 'cloud.short_password'.tr());
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _notRegisteredPrompt = false;
    });

    try {
      final resolvedDeviceId = await _supabaseService.signInWithEmail(
        email: email,
        password: pass,
        deviceId: id.isEmpty ? null : id,
      );
      if (!mounted) return;
      Navigator.of(context).pop(
        CloudAuthResult(deviceId: resolvedDeviceId, isNewRegistration: false),
      );
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString().toLowerCase();
      final isUnconfirmed =
          raw.contains('email not confirmed') || raw.contains('email_not_confirmed');
      setState(() {
        if (isUnconfirmed) {
          _pendingConfirmationEmail = email;
          _errorMessage = 'cloud.email_not_confirmed'.tr();
        } else {
          _errorMessage = CloudConnectionErrorHelper.analyze(e).toInlineMessage();
        }
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _handleRegister() async {
    final id = _deviceIdController.text.trim();
    final email = _emailController.text.trim();
    final pass = _passwordController.text.trim();

    if (id.isEmpty) {
      setState(() => _errorMessage = 'cloud.device_id_required'.tr());
      return;
    }
    if (!_isValidEmail(email)) {
      setState(() => _errorMessage = 'cloud.invalid_email'.tr());
      return;
    }
    if (pass.length < 8) {
      setState(() => _errorMessage = 'cloud.short_password'.tr());
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _notRegisteredPrompt = false;
    });

    try {
      final res = await _supabaseService.signUpWithEmail(
        email: email,
        password: pass,
        deviceId: id,
      );
      if (!mounted) return;
      if (res.needsEmailConfirmation) {
        setState(() {
          _isRegisterTab = false;
          _pendingConfirmationEmail = email;
          _errorMessage = null;
          _infoMessage = 'cloud.register_confirm_sent'.tr(args: [email]);
        });
        return;
      }
      Navigator.of(context).pop(
        CloudAuthResult(deviceId: res.deviceId, isNewRegistration: true),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = CloudConnectionErrorHelper.analyze(e).toInlineMessage();
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _handleResendConfirmationEmail() async {
    final targetEmail =
        (_pendingConfirmationEmail ?? _emailController.text).trim();
    if (!_isValidEmail(targetEmail)) {
      setState(() {
        _errorMessage = 'cloud.invalid_email'.tr();
      });
      return;
    }

    setState(() {
      _isResendingConfirmation = true;
      _errorMessage = null;
    });
    try {
      await _supabaseService.resendSignupConfirmationEmail(targetEmail);
      if (!mounted) return;
      setState(() {
        _pendingConfirmationEmail = targetEmail;
        _infoMessage = 'cloud.confirmation_resent'.tr(args: [targetEmail]);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isResendingConfirmation = false);
      }
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final deviceIdCtrl = TextEditingController(text: _deviceIdController.text);
    final emailCtrl = TextEditingController();
    bool isSending = false;
    String? errMsg;

    final sentMessage = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('cloud.forgot_password'.tr()),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'cloud.forgot_password_desc'.tr(),
                  style: const TextStyle(fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: deviceIdCtrl,
                  decoration: InputDecoration(
                    labelText: 'device.device_id'.tr(),
                    prefixIcon: const Icon(Icons.tag),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'cloud.registered_email'.tr(),
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                if (errMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errMsg!,
                    style: const TextStyle(
                      color: AppColors.redMissed,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSending ? null : () => Navigator.of(ctx).pop(),
              child: Text('common.close'.tr()),
            ),
            ElevatedButton(
              onPressed: isSending
                  ? null
                  : () async {
                      setModalState(() {
                        isSending = true;
                        errMsg = null;
                      });
                      try {
                        final res = await _supabaseService
                            .sendDevicePasswordToEmail(
                          deviceId: deviceIdCtrl.text.trim(),
                          email: emailCtrl.text.trim(),
                          forceRemote: true,
                        );
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop(res.message);
                        }
                      } catch (e) {
                        setModalState(() {
                          isSending = false;
                          errMsg = CloudConnectionErrorHelper.analyze(e)
                              .toInlineMessage();
                        });
                      }
                    },
              style: AppButtonStyles.primary(ctx),
              child: isSending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text('cloud.send'.tr()),
            ),
          ],
        ),
      ),
    );

    deviceIdCtrl.dispose();
    emailCtrl.dispose();

    if (sentMessage != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(sentMessage),
          backgroundColor: AppColors.greenSuccess,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.cloud_done_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'cloud.switch_to_cloud_title'.tr(),
                  style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
                ),
                Text(
                  'cloud.switch_to_cloud_subtitle'.tr(),
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.normal),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Giriş Yap / Kayıt Ol sekmeleri
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TabPill(
                      label: 'cloud.login'.tr(),
                      selected: !_isRegisterTab,
                      onTap: () => _switchTab(false),
                    ),
                  ),
                  Expanded(
                    child: _TabPill(
                      label: 'cloud.register'.tr(),
                      selected: _isRegisterTab,
                      onTap: () => _switchTab(true),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _emailController,
              enabled: !_isSubmitting,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'cloud.email_label'.tr(),
                hintText: 'ornek@mail.com',
                prefixIcon: const Icon(Icons.email_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 10),
            TextField(
              controller: _deviceIdController,
              enabled: !_isSubmitting,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: _isRegisterTab
                    ? 'cloud.device_id_label'.tr()
                    : 'cloud.device_id_optional_label'.tr(),
                hintText: 'cloud.device_id_hint'.tr(),
                prefixIcon: const Icon(Icons.tag),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 10),
            TextField(
              controller: _passwordController,
              enabled: !_isSubmitting,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!_isSubmitting) {
                  _isRegisterTab ? _handleRegister() : _handleLogin();
                }
              },
              decoration: InputDecoration(
                labelText: 'cloud.password_min_label'.tr(),
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() => _obscurePassword = !_obscurePassword);
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            if (!_isRegisterTab)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _isSubmitting ? null : _showForgotPasswordDialog,
                  style: AppButtonStyles.text(context, compact: true),
                  child: Text('cloud.forgot_password'.tr()),
                ),
              ),

            if (_notRegisteredPrompt) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.amberAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.amberAccent.withValues(alpha: 0.55),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.amberAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'cloud.device_not_registered'.tr(
                              args: [_deviceIdController.text.trim()],
                            ),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'cloud.device_not_registered_desc'.tr(),
                      style: TextStyle(fontSize: 11.5, color: mutedColor, height: 1.35),
                    ),
                    if (_activeHost.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        'cloud.connected_host_hint'.tr(args: [_activeHost]),
                        style: TextStyle(
                          fontSize: 10.5,
                          color: mutedColor,
                          height: 1.3,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () => _switchTab(true),
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                      label: Text('cloud.register_with_device_id'.tr()),
                      style: AppButtonStyles.warning(
                        context,
                        size: AppButtonSize.compact,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_isRegisterTab) ...[
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(KvkkConstants.title),
                      content: SingleChildScrollView(
                        child: SelectableText(
                          KvkkConstants.fullText,
                          style: const TextStyle(fontSize: 12.5, height: 1.45),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: Text('common.close'.tr()),
                        ),
                      ],
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.privacy_tip_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'cloud.view_kvkk_link'.tr(),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.primary,
                            decoration: TextDecoration.underline,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (_infoMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.greenSuccess.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.greenSuccess.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.mark_email_read_outlined,
                      color: AppColors.greenSuccess,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _infoMessage!,
                        style: const TextStyle(
                          color: AppColors.greenSuccess,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.redMissed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.redMissed,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: AppColors.redMissed,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_pendingConfirmationEmail != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: (_isSubmitting || _isResendingConfirmation)
                    ? null
                    : _handleResendConfirmationEmail,
                icon: _isResendingConfirmation
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 17),
                label: Text(
                  _isResendingConfirmation
                      ? 'account.sending'.tr()
                      : 'cloud.resend_confirmation'.tr(),
                ),
                style: AppButtonStyles.outlined(
                  context,
                  size: AppButtonSize.compact,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(null),
          child: Text('cloud.stay_local'.tr()),
        ),
        ElevatedButton.icon(
          onPressed: _isSubmitting
              ? null
              : (_isRegisterTab ? _handleRegister : _handleLogin),
          icon: _isSubmitting
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(
                  _isRegisterTab
                      ? Icons.how_to_reg_rounded
                      : Icons.login_rounded,
                  size: 18,
                ),
          label: Text(_isRegisterTab ? 'cloud.register'.tr() : 'cloud.login'.tr()),
          style: AppButtonStyles.primary(context),
        ),
      ],
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: selected
                  ? Colors.white
                  : Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
        ),
      ),
    );
  }
}
