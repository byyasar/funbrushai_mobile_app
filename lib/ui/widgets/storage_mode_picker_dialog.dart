import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/device_config_service.dart';

/// Uygulama ilk kez açıldığında kullanıcının Çevrimdışı (Yerel) veya
/// Supabase (Bulut) çalışma modunu seçmesini sağlayan karşılama penceresi.
class StorageModePickerDialog extends StatelessWidget {
  const StorageModePickerDialog({super.key});

  static Future<StorageMode?> show(BuildContext context) {
    return showDialog<StorageMode>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const StorageModePickerDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return PopScope(
      canPop: false,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 6),
        contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        title: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.storage_rounded,
                color: AppColors.primary,
                size: 30,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Nasıl Kullanmak İstersiniz?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Seçiminiz hatırlanır; dilediğiniz zaman Cihaz Ayarları üzerinden diğer moda geçebilir veya verilerinizi aktarabilirsiniz.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: mutedColor, height: 1.4),
              ),
              const SizedBox(height: 16),
              _ModeChoiceCard(
                icon: Icons.phone_android_rounded,
                accentColor: AppColors.greenSuccess,
                title: 'Çevrimdışı (Bu Cihazda)',
                badge: 'İnternetsiz',
                description:
                    'Tüm profiller, fırçalama kayıtları, avatarlar ve randevular yalnızca bu telefonda saklanır. İnternet ve hesap gerektirmez.',
                isDark: isDark,
                onTap: () => Navigator.of(context).pop(StorageMode.local),
              ),
              const SizedBox(height: 12),
              _ModeChoiceCard(
                icon: Icons.cloud_done_rounded,
                accentColor: AppColors.primary,
                title: 'Supabase (Bulut)',
                badge: 'Çoklu Cihaz',
                description:
                    'Veriler Supabase ile bulutta yedeklenir ve cihazlar arası senkronize edilir. İnternet kesilirse otomatik çevrimdışı devam eder.',
                isDark: isDark,
                onTap: () => Navigator.of(context).pop(StorageMode.supabase),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeChoiceCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String badge;
  final String description;
  final bool isDark;
  final VoidCallback onTap;

  const _ModeChoiceCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.badge,
    required this.description,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return Material(
      color: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.45),
              width: 1.3,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: mutedColor,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
