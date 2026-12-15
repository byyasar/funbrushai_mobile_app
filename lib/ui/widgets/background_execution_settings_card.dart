import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/device_config_service.dart';

/// Ayarlar ekranlarında uygulamanın arka planda çalışmaya devam etmesini
/// açıp kapatma kartı.
class BackgroundExecutionSettingsCard extends StatefulWidget {
  const BackgroundExecutionSettingsCard({super.key});

  @override
  State<BackgroundExecutionSettingsCard> createState() =>
      _BackgroundExecutionSettingsCardState();
}

class _BackgroundExecutionSettingsCardState
    extends State<BackgroundExecutionSettingsCard> {
  bool _enabled = DeviceConfigService.backgroundRunEnabledNotifier.value;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    DeviceConfigService.backgroundRunEnabledNotifier.addListener(_onNotifier);
    _loadState();
  }

  @override
  void dispose() {
    DeviceConfigService.backgroundRunEnabledNotifier.removeListener(_onNotifier);
    super.dispose();
  }

  void _onNotifier() {
    final next = DeviceConfigService.backgroundRunEnabledNotifier.value;
    if (mounted && _enabled != next) {
      setState(() => _enabled = next);
    }
  }

  Future<void> _loadState() async {
    final enabled = await DeviceConfigService.isBackgroundRunEnabled();
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _loading = false;
    });
  }

  Future<void> _onToggle(bool value) async {
    await DeviceConfigService.setBackgroundRunEnabled(value);
    if (!mounted) return;
    setState(() => _enabled = value);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value
              ? 'Arka planda çalışma açıldı. Seans ve müzik arka planda devam edecek.'
              : 'Arka planda çalışma kapatıldı. Uygulama arka plana alındığında seans ve müzik duraklatılacak.',
        ),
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
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _enabled
                  ? Icons.play_circle_outline_rounded
                  : Icons.pause_circle_outline_rounded,
              color: accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Arka Planda Çalışma',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _enabled
                      ? 'Açık — ekran kapandığında veya başka uygulamaya geçildiğinde seans ve müzik devam eder'
                      : 'Kapalı — uygulama arka plana alındığında seans ve müzik duraklatılır',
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
    );
  }
}
