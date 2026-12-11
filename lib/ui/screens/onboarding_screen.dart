import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/app_permission_service.dart';
import '../../core/services/device_config_service.dart';

/// İlk açılışta gösterilen 3 adımlı karşılama ekranı.
/// Tamamlandığında seçilen [StorageMode] değerini `Navigator.pop(mode)` ile döndürür.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with WidgetsBindingObserver {
  final PageController _pageController = PageController();

  int _currentPage = 0;
  StorageMode _selectedMode = StorageMode.local;

  AppPermissionsSnapshot _permissions = const AppPermissionsSnapshot();
  bool _isCheckingPermissions = true;
  bool _isRequestingAll = false;
  AppPermissionKind? _requestingKind;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissions();
    }
  }

  Future<void> _refreshPermissions() async {
    final snapshot = await AppPermissionService.checkAll();
    if (!mounted) return;
    setState(() {
      _permissions = snapshot;
      _isCheckingPermissions = false;
    });
  }

  Future<void> _requestSinglePermission(AppPermissionKind kind) async {
    if (_requestingKind != null || _isRequestingAll) return;
    HapticFeedback.selectionClick();

    if (_permissions.isPermanentlyDenied(kind)) {
      await AppPermissionService.openSystemSettings();
      return;
    }

    setState(() => _requestingKind = kind);
    try {
      await AppPermissionService.request(kind);
      final updated = await AppPermissionService.checkAll();
      if (!mounted) return;
      setState(() => _permissions = updated);
    } finally {
      if (mounted) {
        setState(() => _requestingKind = null);
      }
    }
  }

  Future<void> _requestAllAndContinue() async {
    if (_isRequestingAll) return;
    HapticFeedback.mediumImpact();

    if (_permissions.allRuntimeGranted) {
      _goToPage(2);
      return;
    }

    setState(() => _isRequestingAll = true);
    try {
      final updated = await AppPermissionService.requestAllRuntimePermissions();
      if (!mounted) return;
      setState(() => _permissions = updated);
    } finally {
      if (mounted) {
        setState(() => _isRequestingAll = false);
        _goToPage(2);
      }
    }
  }

  void _goToPage(int index) {
    if (index < 0 || index > 2) return;
    HapticFeedback.selectionClick();
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  void _completeOnboarding() {
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(_selectedMode);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopHeader(isDark),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const BouncingScrollPhysics(),
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                    if (index == 1) {
                      _refreshPermissions();
                    }
                  },
                  children: [
                    _buildWelcomePage(isDark),
                    _buildPermissionsPage(isDark),
                    _buildStorageModePage(isDark),
                  ],
                ),
              ),
              _buildBottomActionBar(isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader(bool isDark) {
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
          SizedBox(
            width: 78,
            child: _currentPage > 0
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () => _goToPage(_currentPage - 1),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 14,
                              color: mutedColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Geri',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: mutedColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : const SizedBox(height: 32),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (index) {
                final isActive = index == _currentPage;
                final isPassed = index < _currentPage;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 7,
                  width: isActive ? 26 : 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: isActive
                        ? AppColors.primary
                        : (isPassed
                            ? AppColors.primary.withValues(alpha: 0.45)
                            : (isDark
                                ? Colors.white.withValues(alpha: 0.16)
                                : const Color(0xFFCBD5E1))),
                  ),
                );
              }),
            ),
          ),
          SizedBox(
            width: 78,
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : AppColors.inputFillLight,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${_currentPage + 1} / 3',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: mutedColor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SAYFA 1: FunBrush AI'ye Hoş Geldiniz
  // ---------------------------------------------------------------------------
  Widget _buildWelcomePage(bool isDark) {
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Canlı mavi–turkuaz gradyanlı Hero Kartı
          Container(
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [
                        Color(0xFF0D47A1),
                        Color(0xFF1565C0),
                        Color(0xFF0D9488),
                      ]
                    : const [
                        AppColors.primary,
                        Color(0xFF26A6F8),
                        AppColors.tealLight,
                      ],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: isDark ? 0.30 : 0.28),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: -18,
                  right: -10,
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -24,
                  left: -14,
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        color: Colors.white.withValues(alpha: 0.22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.28),
                            blurRadius: 24,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.asset(
                          'assets/icon/app_icon.jpg',
                          width: 84,
                          height: 84,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.32),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Aile Boyu Akıllı Diş Fırçalama',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            "FunBrush AI'ye Hoş Geldiniz",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: textColor,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Çocuklar için eğlenceli, ebeveynler için zahmetsiz takip sunan sağlıklı diş fırçalama alışkanlığı.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: mutedColor,
            ),
          ),
          const SizedBox(height: 20),
          _buildFeatureCard(
            isDark: isDark,
            icon: Icons.timer_rounded,
            accentColor: AppColors.primary,
            title: '2 dk Akıllı Sayaç & Diş Haritası',
            description:
                '4 bölgeli anatomik diş haritası, sesli rehber, müzik ve 2 LED kum saati.',
          ),
          const SizedBox(height: 10),
          _buildFeatureCard(
            isDark: isDark,
            icon: Icons.emoji_events_rounded,
            accentColor: AppColors.purpleAccent,
            title: 'Aile Skor Tablosu & Maskot',
            description:
                'Çocuklar için seviyeli diş maskotu, aksesuarlar ve haftalık hijyen lideri.',
          ),
          const SizedBox(height: 10),
          _buildFeatureCard(
            isDark: isDark,
            icon: Icons.cloud_sync_rounded,
            accentColor: AppColors.tealAccent,
            title: 'Çevrimdışı veya Bulut',
            description:
                'İnternetsiz tamamen cihaz içi veya Supabase ile çoklu cihaz senkronizasyonu.',
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard({
    required bool isDark,
    required IconData icon,
    required Color accentColor,
    required String title,
    required String description,
  }) {
    final cardColor = isDark ? AppColors.cardDark : AppColors.cardLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor.withValues(alpha: isDark ? 0.55 : 0.85),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accentColor, size: 22),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: mutedColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SAYFA 2: Uygulama İzinleri & Kullanım Amaçları
  // ---------------------------------------------------------------------------
  Widget _buildPermissionsPage(bool isDark) {
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.verified_user_rounded,
                color: AppColors.primary,
                size: 30,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Uygulama İzinleri',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: textColor,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Verileriniz yalnızca aşağıdaki özellikler için kullanılır; dilediğiniz zaman cihaz ayarlarından değiştirebilirsiniz.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: mutedColor,
            ),
          ),
          const SizedBox(height: 18),
          _buildInternetPermissionCard(isDark),
          const SizedBox(height: 10),
          _buildRuntimePermissionCard(
            isDark: isDark,
            kind: AppPermissionKind.camera,
            icon: Icons.camera_alt_rounded,
            accentColor: AppColors.purpleAccent,
            title: 'Kamera',
            purpose:
                'Aile üyeleri için doğrudan fotoğraf çekip profil resmi veya özel avatar oluşturmak amacıyla kullanılır.',
          ),
          const SizedBox(height: 10),
          _buildRuntimePermissionCard(
            isDark: isDark,
            kind: AppPermissionKind.photos,
            icon: Icons.photo_library_rounded,
            accentColor: AppColors.amberAccent,
            title: 'Fotoğraflar / Galeri',
            purpose:
                'Cihaz galerinizden profil fotoğrafı seçmek ve oluşturduğunuz avatarları kaydetmek için kullanılır.',
          ),
          const SizedBox(height: 10),
          _buildRuntimePermissionCard(
            isDark: isDark,
            kind: AppPermissionKind.calendar,
            icon: Icons.calendar_month_rounded,
            accentColor: AppColors.tealAccent,
            title: 'Takvim',
            purpose:
                'Diş hekimi randevularınızı cihaz takviminize eklemek, güncellemek ve hatırlatıcı oluşturmak için kullanılır.',
          ),
        ],
      ),
    );
  }

  Widget _buildInternetPermissionCard(bool isDark) {
    final cardColor = isDark ? AppColors.cardDark : AppColors.cardLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    final isConnected = _permissions.hasInternet;
    final statusColor = isConnected
        ? AppColors.greenSuccess
        : (isDark ? AppColors.secondaryTextDark : const Color(0xFF64748B));
    final statusLabel = _isCheckingPermissions
        ? 'Kontrol...'
        : (isConnected ? 'Bağlı' : 'Çevrimdışı');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor.withValues(alpha: isDark ? 0.55 : 0.85),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.wifi_rounded,
              color: AppColors.primary,
              size: 21,
            ),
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
                        'İnternet Erişimi',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: isDark ? 0.22 : 0.12),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: statusColor,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'Çoklu cihaz Supabase bulut senkronizasyonu, avatar yedekleme ve şifre kurtarma e-postaları için kullanılır. Çevrimdışı modda zorunlu değildir.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: mutedColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRuntimePermissionCard({
    required bool isDark,
    required AppPermissionKind kind,
    required IconData icon,
    required Color accentColor,
    required String title,
    required String purpose,
  }) {
    final cardColor = isDark ? AppColors.cardDark : AppColors.cardLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    final isGranted = _permissions.isGranted(kind);
    final isPermanent = _permissions.isPermanentlyDenied(kind);
    final isBusy = _requestingKind == kind;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isGranted
              ? AppColors.greenSuccess.withValues(alpha: isDark ? 0.55 : 0.45)
              : borderColor.withValues(alpha: isDark ? 0.55 : 0.85),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: accentColor, size: 21),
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
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isGranted)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.greenSuccess
                              .withValues(alpha: isDark ? 0.22 : 0.12),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'İzin Verildi',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.greenSuccess,
                              ),
                            ),
                            SizedBox(width: 3),
                            Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: AppColors.greenSuccess,
                            ),
                          ],
                        ),
                      )
                    else
                      Material(
                        color: (isPermanent ? AppColors.amberAccent : accentColor)
                            .withValues(alpha: isDark ? 0.24 : 0.13),
                        borderRadius: BorderRadius.circular(99),
                        child: InkWell(
                          onTap: isBusy
                              ? null
                              : () => _requestSinglePermission(kind),
                          borderRadius: BorderRadius.circular(99),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            child: isBusy
                                ? SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.8,
                                      color: accentColor,
                                    ),
                                  )
                                : Text(
                                    isPermanent ? 'Ayarlar' : 'İzin Ver',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: isPermanent
                                          ? AppColors.amberAccent
                                          : accentColor,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  purpose,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: mutedColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SAYFA 3: Nasıl Kullanmak İstersiniz? (Çalışma Modu Seçimi)
  // ---------------------------------------------------------------------------
  Widget _buildStorageModePage(bool isDark) {
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.tealAccent
                    .withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.tune_rounded,
                color: AppColors.tealAccent,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Nasıl Kullanmak İstersiniz?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: textColor,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Verilerinizin nasıl saklanacağını seçin. Bu tercihi daha sonra Ayarlar ekranından dilediğiniz zaman değiştirebilirsiniz.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: mutedColor,
            ),
          ),
          const SizedBox(height: 20),
          _buildStorageOptionCard(
            isDark: isDark,
            mode: StorageMode.local,
            icon: Icons.smartphone_rounded,
            accentColor: AppColors.greenSuccess,
            badgeText: 'İnternetsiz',
            title: 'Çevrimdışı (Bu Cihazda)',
            description:
                'Tüm profiller, fırçalama kayıtları, avatarlar ve randevular yalnızca bu telefonda saklanır. İnternet ve hesap gerektirmez.',
            highlights: const [
              'Hesap veya giriş gerekmeden anında başlayın',
              'Veriler %100 bu cihazda gizli tutulur',
              'İnternet bağlantısı olmadan eksiksiz çalışır',
            ],
          ),
          const SizedBox(height: 14),
          _buildStorageOptionCard(
            isDark: isDark,
            mode: StorageMode.supabase,
            icon: Icons.cloud_done_rounded,
            accentColor: AppColors.primary,
            badgeText: 'Çoklu Cihaz',
            title: 'Supabase (Bulut)',
            description:
                'Veriler bulutta yedeklenir ve birden fazla cihazda paylaşılır. İnternet kesilince çevrimdışı devam eder.',
            highlights: const [
              'Anne, baba ve tabletlerde ortak aile takibi',
              'Otomatik bulut yedekleme ve kurtarma desteği',
              'Bağlantı kesilse bile çevrimdışı kesintisiz kayıt',
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStorageOptionCard({
    required bool isDark,
    required StorageMode mode,
    required IconData icon,
    required Color accentColor,
    required String badgeText,
    required String title,
    required String description,
    required List<String> highlights,
  }) {
    final isSelected = _selectedMode == mode;
    final cardColor = isDark ? AppColors.cardDark : AppColors.cardLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedMode = mode);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? Color.alphaBlend(
                  accentColor.withValues(alpha: isDark ? 0.14 : 0.06),
                  cardColor,
                )
              : cardColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected
                ? accentColor
                : borderColor.withValues(alpha: isDark ? 0.55 : 0.85),
            width: isSelected ? 2.0 : 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? accentColor.withValues(alpha: isDark ? 0.24 : 0.16)
                  : Colors.black.withValues(alpha: isDark ? 0.16 : 0.04),
              blurRadius: isSelected ? 16 : 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: isDark ? 0.24 : 0.13),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: accentColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor
                              .withValues(alpha: isDark ? 0.22 : 0.12),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: accentColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: textColor,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? accentColor : Colors.transparent,
                    border: Border.all(
                      color: isSelected
                          ? accentColor
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.28)
                              : const Color(0xFFCBD5E1)),
                      width: 1.8,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: Colors.white,
                        )
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 11),
            Text(
              description,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: mutedColor,
              ),
            ),
            const SizedBox(height: 10),
            ...highlights.map(
              (item) => Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 14,
                      color: accentColor,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: textColor.withValues(alpha: 0.88),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ALT AKSİYON BARI
  // ---------------------------------------------------------------------------
  Widget _buildBottomActionBar(bool isDark) {
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
        border: Border(
          top: BorderSide(
            color: borderColor.withValues(alpha: isDark ? 0.35 : 0.7),
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_currentPage == 0)
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () => _goToPage(1),
                icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                iconAlignment: IconAlignment.end,
                label: const Text(
                  'Başlayalım',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            )
          else if (_currentPage == 1) ...[
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isRequestingAll ? null : _requestAllAndContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isRequestingAll
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.3,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _permissions.allRuntimeGranted
                            ? 'Devam Et'
                            : 'İzinleri Onayla ve Devam Et',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: _isRequestingAll ? null : () => _goToPage(2),
              style: TextButton.styleFrom(
                foregroundColor: mutedColor,
                padding: const EdgeInsets.symmetric(vertical: 8),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Şimdi Geç',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ),
          ] else
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _completeOnboarding,
                icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
                label: const Text(
                  'Kurulumu Tamamla',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _selectedMode == StorageMode.local
                      ? AppColors.greenSuccess
                      : AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
