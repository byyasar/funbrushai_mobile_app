import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_button_styles.dart';
import '../../core/constants/kvkk_constants.dart';
import '../../core/services/device_config_service.dart';
import '../../core/services/dental_appointment_service.dart';
import '../../core/services/sync_service.dart';
import '../../data/models/dental_appointment.dart';
import '../../data/models/toothbrush.dart';
import '../../data/services/supabase_service.dart';
import '../widgets/app_banner.dart';
import '../widgets/app_state_view.dart';
import '../widgets/cloud_auth_dialog.dart';
import '../widgets/storage_mode_picker_dialog.dart';
import '../widgets/toothbrush_lifespan_card.dart';
import 'dental_appointments_screen.dart';
import 'device_settings_screen.dart';
import 'social_accountability_screen.dart';
import 'family_leaderboard_screen.dart';
import '../widgets/app_drawer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  List<Toothbrush> _toothbrushes = [];
  DentalAppointment? _nextAppointment;
  bool _isLoading = true;
  String? _loadError;
  bool _kvkkDialogShown = false;

  @override
  void initState() {
    super.initState();
    _initializeHomeFlow();
  }

  Future<void> _initializeHomeFlow() async {
    final hasSelectedMode = await DeviceConfigService.hasSelectedStorageMode();
    if (!hasSelectedMode && mounted) {
      // İlk açılışta kullanıcıya Çevrimdışı / Supabase modunu sor
      await Future<void>.delayed(Duration.zero);
      if (!mounted) return;
      final selected = await StorageModePickerDialog.show(context);
      final chosenMode = selected ?? StorageMode.local;

      if (chosenMode == StorageMode.supabase) {
        // Bulut seçildiyse önce KVKK onayı, sonra Cihaz ID & Parola giriş/kayıt zorunlu
        await _checkAndShowKvkkConsent();
        final hasConsent = await DeviceConfigService.hasKvkkConsent();
        if (!hasConsent || !mounted) {
          await SyncService().setStorageMode(StorageMode.local);
        } else {
          final authResult = await CloudAuthDialog.show(context);
          if (authResult == null) {
            // Kayıt/giriş yapılmazsa Local modda devam et
            await SyncService().setStorageMode(StorageMode.local);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Bulut girişi/kaydı yapılmadığı için Çevrimdışı (Yerel) modda başlatıldı.',
                  ),
                ),
              );
            }
          } else {
            await DeviceConfigService.saveDeviceId(authResult.deviceId);
            SupabaseService().setDeviceId(authResult.deviceId);
            await SyncService().setStorageMode(StorageMode.supabase);
          }
        }
      } else {
        await SyncService().setStorageMode(StorageMode.local);
      }
    } else {
      // Mevcut kurulum: KVKK bulut onayı yalnızca Supabase modunda sorulur
      final isLocal = await DeviceConfigService.isLocalMode();
      if (!isLocal) {
        await _checkAndShowKvkkConsent();
      }
    }

    await _loadToothbrushes();
  }

  Future<void> _checkAndShowKvkkConsent() async {
    final hasConsent = await DeviceConfigService.hasKvkkConsent();
    if (!hasConsent && mounted && !_kvkkDialogShown) {
      _kvkkDialogShown = true;
      _showKvkkConsentDialog();
    }
  }

  Future<void> _showKvkkConsentDialog() async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(
            KvkkConstants.title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  KvkkConstants.shortDescription,
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: SingleChildScrollView(
                    child: Text(
                      KvkkConstants.fullText,
                      style: const TextStyle(fontSize: 12, height: 1.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                // Reddedilse bile uygulama kapanmaz, sadece yazma engellenir
              },
              style: AppButtonStyles.text(dialogContext, destructive: true),
              child: Text(KvkkConstants.declineButtonText),
            ),
            ElevatedButton(
              onPressed: () async {
                await DeviceConfigService.setKvkkConsent(true);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(KvkkConstants.consentGivenMessage),
                      backgroundColor: AppColors.greenSuccess,
                    ),
                  );
                }
              },
              style: AppButtonStyles.primary(dialogContext),
              child: Text(KvkkConstants.acceptButtonText),
            ),
          ],
        );
      },
    );
  }

  Future<void> _loadNextAppointment() async {
    final next = await DentalAppointmentService().getNextUpcomingAppointment();
    if (mounted) {
      setState(() => _nextAppointment = next);
    }
  }

  Future<void> _loadToothbrushes() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }
    try {
      final brushes = await SupabaseService().getAllToothbrushes();
      final nextApt =
          await DentalAppointmentService().getNextUpcomingAppointment();
      if (mounted) {
        setState(() {
          _toothbrushes = brushes;
          _nextAppointment = nextApt;
          _isLoading = false;
          _loadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        final isLocal = await DeviceConfigService.isLocalMode();
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _loadError = 'Kullanıcı ve fırça bilgileri yüklenemedi.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isLocal
                  ? 'Yerel veriler yüklenirken bir sorun oluştu.'
                  : 'Supabase bağlantısı kurulamadı. Çevrimdışı moda geçebilirsiniz.',
            ),
            backgroundColor: AppColors.redMissed,
            action: isLocal
                ? null
                : SnackBarAction(
                    label: 'Çevrimdışı Geç',
                    textColor: Colors.white,
                    onPressed: () async {
                      await SyncService().setStorageMode(StorageMode.local);
                      if (mounted) {
                        _loadToothbrushes();
                      }
                    },
                  ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      extendBody: true,
      resizeToAvoidBottomInset: false,
      drawer: AppDrawer(
        onRefreshNeeded: _loadToothbrushes,
      ),
      body: Column(
        children: [
          AppBanner(
            onMenuPressed: () {
              _scaffoldKey.currentState?.openDrawer();
            },
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              removeBottom: true,
              child: RefreshIndicator(
                onRefresh: _loadToothbrushes,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 18.0),
                  children: [
                      // Üst Bölüm: Kullanıcılar ve Diş Fırçaları Durumları
                      if (_isLoading)
                        const SizedBox(
                          height: 120,
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_loadError != null && _toothbrushes.isEmpty)
                        AppStateView.error(
                          title: 'Bağlantı Kurulamadı',
                          message: _loadError,
                          onRetry: _loadToothbrushes,
                          compact: true,
                        )
                      else ...[
                        Builder(
                          builder: (context) {
                            final activeBrushes = _toothbrushes.where((b) => b.isActive).toList();
                            if (activeBrushes.isEmpty) {
                              return AppStateView.empty(
                                icon: Icons.people_outline_rounded,
                                title: 'Aktif kullanıcı bulunamadı',
                                message: 'Cihaz ayarlarından kullanıcı ekleyebilir veya mevcut kullanıcıları aktif edebilirsiniz.',
                                actionLabel: 'Cihaz Ayarları',
                                actionIcon: Icons.settings_input_composite_rounded,
                                compact: true,
                                onAction: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const DeviceSettingsScreen(),
                                    ),
                                  );
                                  _loadToothbrushes();
                                },
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildSectionHeaderCard(
                                  context,
                                  title: 'Kullanıcılar',
                                  subtitle: 'Fırça durumları ve kullanım süreleri',
                                  icon: Icons.people_alt_rounded,
                                  color: const Color(0xFF2563EB),
                                  count: activeBrushes.length,
                                ),
                                const SizedBox(height: 10),
                                _buildToothbrushGrid(activeBrushes),
                              ],
                            );
                          },
                        ),
                      ],
                      const SizedBox(height: 14),

                      // Alt Bölüm: Navigasyon Kartları
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 74),
                        child: _buildNavigationCard(
                          context,
                          title: 'Diş Randevularım',
                          subtitle: _nextAppointment != null
                              ? '${_nextAppointment!.memberName} • ${DateFormat('d MMM', 'tr').format(_nextAppointment!.dateTime)} (${_nextAppointment!.countdownLabel})'
                              : 'Randevu, hatırlatıcı ve kontrol takibi',
                          icon: Icons.event_note_rounded,
                          color: const Color(0xFF0D9488),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => DentalAppointmentsScreen(
                                  initialBrushes: _toothbrushes,
                                ),
                              ),
                            ).then((_) => _loadNextAppointment());
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 74),
                        child: _buildNavigationCard(
                          context,
                          title: 'Sorumluluk Duvarı',
                          subtitle: 'Son 7 günlük fırçalama takibi',
                          icon: Icons.fact_check_rounded,
                          color: const Color(0xFF7C3AED),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const SocialAccountabilityScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 74),
                        child: _buildNavigationCard(
                          context,
                          title: 'Aile Skor Tablosu',
                          subtitle: 'Haftanın Hijyen Lideri 👑',
                          icon: Icons.emoji_events_rounded,
                          color: const Color(0xFFD97706),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const FamilyLeaderboardScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationCard(
    BuildContext context, {
    required String title,
    String? subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = Theme.of(context).cardTheme.color ??
        (isDark ? AppColors.cardDark : Colors.white);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? AppColors.borderDark.withValues(alpha: 0.45)
              : AppColors.borderLight.withValues(alpha: 0.9),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.28)
                : const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: color.withValues(alpha: 0.1),
          highlightColor: color.withValues(alpha: 0.05),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              children: [
                // İkon Kutusu
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: color.withValues(alpha: 0.25),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 24,
                    color: color,
                  ),
                ),
                const SizedBox(width: 14),
                // Metin Alanı
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? AppColors.secondaryTextDark
                                : AppColors.secondaryTextLight,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Sağ Ok Rozeti
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : color.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: isDark ? Colors.white70 : color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeaderCard(
    BuildContext context, {
    required String title,
    String? subtitle,
    required IconData icon,
    required Color color,
    int? count,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = Theme.of(context).cardTheme.color ??
        (isDark ? AppColors.cardDark : Colors.white);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? AppColors.borderDark.withValues(alpha: 0.45)
              : AppColors.borderLight.withValues(alpha: 0.9),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.26)
                : const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
      child: Row(
        children: [
          // Sol İkon Kutusu
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: color.withValues(alpha: 0.22),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              size: 22,
              color: color,
            ),
          ),
          const SizedBox(width: 12),
          // Başlık ve Alt Başlık
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isDark
                          ? AppColors.secondaryTextDark
                          : AppColors.secondaryTextLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Sağ Rozet (Varsa)
          if (count != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: color.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              child: Text(
                '$count Kullanıcı',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildToothbrushGrid(List<Toothbrush> brushes) {
    if (brushes.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        const double spacing = 10;
        final int columns;
        if (brushes.length == 1) {
          columns = 1;
        } else if (brushes.length == 2 || brushes.length == 4) {
          columns = 2;
        } else {
          columns = maxWidth < 330 ? 2 : 3;
        }

        final double rawItemWidth =
            (maxWidth - spacing * (columns - 1)) / columns;
        final double itemWidth = brushes.length == 1
            ? rawItemWidth.clamp(140.0, 210.0)
            : rawItemWidth;

        return Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: spacing,
            runSpacing: spacing,
            children: brushes.map((brush) {
              return ToothbrushLifespanCard(
                toothbrush: brush,
                width: itemWidth,
              );
            }).toList(),
          ),
        );
      },
    );
  }
}
