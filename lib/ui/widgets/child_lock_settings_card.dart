import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/device_config_service.dart';
import '../../core/theme/app_button_styles.dart';
import 'parent_gate_dialog.dart';

/// Ayarlar ekranlarında çocuk kilidini açıp kapatma ve şifresini yönetme kartı.
class ChildLockSettingsCard extends StatefulWidget {
  const ChildLockSettingsCard({super.key});

  @override
  State<ChildLockSettingsCard> createState() => _ChildLockSettingsCardState();
}

class _ChildLockSettingsCardState extends State<ChildLockSettingsCard> {
  bool _enabled = false;
  bool _hasPin = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final enabled = await DeviceConfigService.isChildLockEnabled();
    final pin = await DeviceConfigService.getChildLockPin();
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _hasPin = pin != null && pin.isNotEmpty;
      _loading = false;
    });
  }

  Future<void> _onToggle(bool value) async {
    if (value) {
      if (!_hasPin) {
        final newPin = await ParentGateDialog.setupPin(context);
        if (newPin == null || !mounted) return;
        await DeviceConfigService.setChildLockPin(newPin);
        await DeviceConfigService.setChildLockEnabled(true);
        if (!mounted) return;
        setState(() {
          _hasPin = true;
          _enabled = true;
        });
        _showSnack('device.child_lock_enabled_msg'.tr());
        return;
      }

      await DeviceConfigService.setChildLockEnabled(true);
      if (!mounted) return;
      setState(() => _enabled = true);
      _showSnack('device.child_lock_enabled_msg'.tr());
    } else {
      await DeviceConfigService.setChildLockEnabled(false);
      if (!mounted) return;
      setState(() => _enabled = false);
      _showSnack('device.child_lock_disabled_msg'.tr());
    }
  }

  Future<void> _changePin() async {
    final newPin = await ParentGateDialog.setupPin(
      context,
      isChange: _hasPin,
    );
    if (newPin == null || !mounted) return;
    await DeviceConfigService.setChildLockPin(newPin);
    if (!mounted) return;
    setState(() => _hasPin = true);
    _showSnack('device.child_lock_pin_updated'.tr());
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = _enabled ? AppColors.primary : Colors.grey;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _enabled
              ? AppColors.primary.withValues(alpha: isDark ? 0.45 : 0.35)
              : (isDark
                  ? AppColors.borderDark.withValues(alpha: 0.5)
                  : AppColors.borderLight),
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
                  color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _enabled ? Icons.lock_rounded : Icons.lock_open_rounded,
                  color: accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'device.child_lock'.tr(),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _enabled
                          ? 'device.child_lock_on_desc'.tr()
                          : 'device.child_lock_off_desc'.tr(),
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
              Switch.adaptive(
                value: _enabled,
                activeTrackColor: AppColors.primary,
                onChanged: _loading ? null : _onToggle,
              ),
            ],
          ),
          if (_enabled || _hasPin) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _loading ? null : _changePin,
                icon: const Icon(Icons.password_rounded, size: 17),
                label: Text(
                  _hasPin
                      ? 'device.child_lock_change_pin'.tr()
                      : 'device.child_lock_set_pin'.tr(),
                ),
                style: AppButtonStyles.outlined(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
