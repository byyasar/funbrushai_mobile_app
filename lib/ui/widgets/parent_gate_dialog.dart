import 'dart:math';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/device_config_service.dart';

/// Çocuk kilidi açık olduğunda ayarlar ekranlarına erişimi şifreyle koruyan
/// ebeveyn doğrulama diyaloğu.
///
/// - Çocuk kilidi kapalıysa doğrulama sormadan `true` döner.
/// - Çocuk kilidi açıksa belirlenen şifreyi sorar; şifre unutulduğunda
///   ebeveyn çarpma işlemi ile kurtarma imkânı sunar.
class ParentGateDialog extends StatefulWidget {
  final String? expectedPin;
  final String? subtitle;

  const ParentGateDialog({
    super.key,
    this.expectedPin,
    this.subtitle,
  });

  /// Çocuk kilidi açıksa şifre sorar; kapalıysa doğrudan `true` döner.
  static Future<bool> verify(
    BuildContext context, {
    String? subtitle,
  }) async {
    final enabled = await DeviceConfigService.isChildLockEnabled();
    if (!enabled) return true;

    final pin = await DeviceConfigService.getChildLockPin();
    if (!context.mounted) return false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ParentGateDialog(
        expectedPin: pin,
        subtitle: subtitle,
      ),
    );
    return result == true;
  }

  /// Yeni çocuk kilidi şifresi belirlemek veya mevcut şifreyi değiştirmek için
  /// diyalog açar. Kaydedilen şifreyi (iptal edildiyse `null`) döndürür.
  static Future<String?> setupPin(
    BuildContext context, {
    bool isChange = false,
  }) async {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ChildLockPinSetupDialog(isChange: isChange),
    );
  }

  @override
  State<ParentGateDialog> createState() => _ParentGateDialogState();
}

class _ParentGateDialogState extends State<ParentGateDialog> {
  final TextEditingController _inputController = TextEditingController();
  late final int _a;
  late final int _b;
  late bool _mathRecoveryMode;
  bool _obscurePin = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _a = 6 + rng.nextInt(7); // 6..12
    _b = 4 + rng.nextInt(6); // 4..9
    _mathRecoveryMode =
        widget.expectedPin == null || widget.expectedPin!.isEmpty;
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _inputController.text.trim();
    if (_mathRecoveryMode) {
      final parsed = int.tryParse(value);
      if (parsed == _a * _b) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => _error = 'parent_gate.wrong_answer'.tr());
      }
      return;
    }

    if (value == widget.expectedPin) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = 'parent_gate.wrong_pin'.tr());
    }
  }

  void _toggleRecoveryMode() {
    setState(() {
      _mathRecoveryMode = !_mathRecoveryMode;
      _error = null;
      _inputController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          Icon(
            _mathRecoveryMode ? Icons.shield_rounded : Icons.lock_rounded,
            color: AppColors.primary,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _mathRecoveryMode ? 'parent_gate.title'.tr() : 'device.child_lock'.tr(),
              style: const TextStyle(fontSize: 17),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _mathRecoveryMode
                ? 'parent_gate.math_recovery_desc'.tr()
                : (widget.subtitle ?? 'parent_gate.enter_pin_desc'.tr()),
            style: const TextStyle(fontSize: 13),
          ),
          if (_mathRecoveryMode) ...[
            const SizedBox(height: 12),
            Center(
              child: Text(
                '$_a × $_b = ?',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(_mathRecoveryMode ? 4 : 8),
            ],
            obscureText: !_mathRecoveryMode && _obscurePin,
            autofocus: true,
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: _mathRecoveryMode
                  ? 'parent_gate.result_hint'.tr()
                  : 'parent_gate.pin_hint'.tr(),
              errorText: _error,
              prefixIcon: Icon(
                _mathRecoveryMode
                    ? Icons.calculate_outlined
                    : Icons.lock_outline_rounded,
                size: 20,
              ),
              suffixIcon: _mathRecoveryMode
                  ? null
                  : IconButton(
                      icon: Icon(
                        _obscurePin
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePin = !_obscurePin),
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (widget.expectedPin != null && widget.expectedPin!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _toggleRecoveryMode,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  _mathRecoveryMode
                      ? 'parent_gate.login_with_pin'.tr()
                      : 'parent_gate.forgot_pin'.tr(),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('common.cancel'.tr()),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text('parent_gate.verify'.tr()),
        ),
      ],
    );
  }
}

class _ChildLockPinSetupDialog extends StatefulWidget {
  final bool isChange;

  const _ChildLockPinSetupDialog({required this.isChange});

  @override
  State<_ChildLockPinSetupDialog> createState() =>
      _ChildLockPinSetupDialogState();
}

class _ChildLockPinSetupDialogState extends State<_ChildLockPinSetupDialog> {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  bool _obscurePin = true;
  bool _obscureConfirm = true;
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _save() {
    final pin = _pinController.text.trim();
    final confirm = _confirmController.text.trim();

    if (pin.length < 4) {
      setState(() => _error = 'parent_gate.pin_min_length'.tr());
      return;
    }
    if (pin != confirm) {
      setState(() => _error = 'parent_gate.pin_mismatch'.tr());
      return;
    }
    Navigator.of(context).pop(pin);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          const Icon(Icons.lock_rounded, color: AppColors.primary, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.isChange
                  ? 'parent_gate.change_pin_title'.tr()
                  : 'parent_gate.set_pin_title'.tr(),
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'parent_gate.setup_pin_desc'.tr(),
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pinController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(8),
            ],
            obscureText: _obscurePin,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'parent_gate.new_pin_label'.tr(),
              hintText: 'parent_gate.new_pin_hint'.tr(),
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePin
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
                onPressed: () => setState(() => _obscurePin = !_obscurePin),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _confirmController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(8),
            ],
            obscureText: _obscureConfirm,
            decoration: InputDecoration(
              labelText: 'parent_gate.confirm_pin_label'.tr(),
              errorText: _error,
              prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text('common.cancel'.tr()),
        ),
        ElevatedButton(
          onPressed: _save,
          child: Text('common.save'.tr()),
        ),
      ],
    );
  }
}
