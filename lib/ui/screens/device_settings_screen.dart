import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_button_styles.dart';
import '../../core/constants/kvkk_constants.dart';
import '../../core/services/device_config_service.dart';
import '../../core/services/local_database_service.dart';
import '../../core/services/sync_service.dart';
import '../../core/utils/cloud_connection_error_helper.dart';
import '../../data/models/toothbrush.dart';
import '../../data/services/supabase_service.dart';
import '../widgets/app_banner.dart';
import '../widgets/cloud_auth_dialog.dart';
import '../widgets/cloud_connection_error_dialog.dart';

class DeviceSettingsScreen extends StatefulWidget {
  const DeviceSettingsScreen({super.key});

  @override
  State<DeviceSettingsScreen> createState() => _DeviceSettingsScreenState();
}

class _DeviceSettingsScreenState extends State<DeviceSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _deviceIdController = TextEditingController();
  final _devicePasswordController = TextEditingController();
  final _newDeviceIdController = TextEditingController();
  final _newDeviceEmailController = TextEditingController();
  final _newDevicePasswordController = TextEditingController();
  final _dbUrlController = TextEditingController();
  final _apiKeyController = TextEditingController();

  final SupabaseService _supabaseService = SupabaseService();

  List<Toothbrush> _toothbrushes = [];
  Map<String, bool> _activeStatusMap = {};

  bool _isLoading = true;
  bool _isLoadingBrushes = false;
  int _brushCount = DeviceConfigService.defaultBrushCount;
  bool _isUpdatingBrushCount = false;
  bool _isTesting = false;
  bool _isSaving = false;
  bool _isSavingDeviceId = false;
  bool _isCreatingDevice = false;
  bool _obscureApiKey = true;
  bool _obscureDevicePassword = true;
  bool _obscureNewDevicePassword = true;
  String _savedDeviceId = '';

  String? _deviceAuthError;
  String? _newDeviceStatusMessage;
  bool? _isNewDeviceStatusSuccess;

  bool get _hasDeviceIdChanged {
    final current = _deviceIdController.text.trim();
    return current.isNotEmpty && current != _savedDeviceId;
  }

  bool get _canSaveSelectedDevice {
    final currentId = _deviceIdController.text.trim();
    final pass = _devicePasswordController.text.trim();
    return currentId.isNotEmpty &&
        pass.length == 8 &&
        !_isSavingDeviceId &&
        !_isSaving;
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());
  }

  bool get _canCreateNewDevice {
    final newId = _newDeviceIdController.text.trim();
    final newEmail = _newDeviceEmailController.text.trim();
    final newPass = _newDevicePasswordController.text.trim();
    return newId.isNotEmpty &&
        _isValidEmail(newEmail) &&
        newPass.length == 8 &&
        !_isCreatingDevice;
  }

  // KVKK Consent state
  bool _kvkkConsentGiven = false;
  String? _kvkkConsentDate;
  bool _isLoadingKvkk = true;

  String? _statusMessage;
  bool? _isStatusSuccess;

  @override
  void initState() {
    super.initState();
    _loadInitialSettings();
    _loadKvkkConsent();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SyncService>().refreshStatus();
      }
    });
  }

  Future<bool> _requestKvkkConsentForCloud() async {
    if (await DeviceConfigService.hasKvkkConsent()) {
      return true;
    }
    if (!mounted) return false;
    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Supabase İçin KVKK Onayı'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Verilerinizi Supabase bulut sunucusuna göndermek için KVKK ve çocuk verisi gizliliği onayı gereklidir. Çevrimdışı (Yerel) modda bu onaya gerek yoktur.',
                style: TextStyle(fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 12),
              Text(
                KvkkConstants.fullText,
                style: const TextStyle(fontSize: 12, height: 1.45),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: AppButtonStyles.primary(ctx),
            child: const Text('Onayla ve Devam Et'),
          ),
        ],
      ),
    );
    if (accepted == true) {
      await _grantKvkkConsent();
      return true;
    }
    return false;
  }

  Future<void> _changeStorageMode(StorageMode mode) async {
    final syncService = context.read<SyncService>();
    if (syncService.storageMode == mode) return;

    // Yerel -> Supabase geçişinde önce KVKK onayı, Gelişmiş Bağlantı Ayarları (Kaydet ve Bağlan),
    // internet ve Cihaz ID + Parola doğrulaması/kaydı zorunlu
    if (mode == StorageMode.supabase) {
      final hasConsent = await _requestKvkkConsentForCloud();
      if (!hasConsent) return;

      // 1. Önce Gelişmiş Bağlantı Ayarları'nın doğrulanıp kaydedildiğini kontrol et
      final savedUrl = await DeviceConfigService.getDbUrl();
      final savedKey = await DeviceConfigService.getApiKey();
      final currentUrl = _dbUrlController.text.trim();
      final currentKey = _apiKeyController.text.trim();
      final hasUnsavedConnChanges =
          currentUrl != savedUrl || currentKey != savedKey;
      final isVerified = await DeviceConfigService.hasVerifiedCloudConnection();

      if (currentUrl.isEmpty ||
          currentKey.isEmpty ||
          hasUnsavedConnChanges ||
          !isVerified) {
        if (!mounted) return;
        final choice = await showDialog<String>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(Icons.dns_rounded, color: AppColors.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Önce Bağlantı Ayarlarını Kaydedin',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: Text(
              hasUnsavedConnChanges
                  ? 'Gelişmiş Bağlantı Ayarları\'ndaki Supabase URL veya API anahtarı değiştirilmiş ancak henüz "Kaydet ve Bağlan" ile kaydedilmemiş.\n\nDoğru sunucuya bağlanmak için önce bağlantıyı kaydedin.'
                  : 'Supabase bulut moduna geçmeden önce Gelişmiş Bağlantı Ayarları bölümündeki Supabase URL ve API anahtarının "Kaydet ve Bağlan" ile doğrulanıp kaydedilmesi gerekir.',
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop('cancel'),
                child: const Text('Yerel Modda Kal'),
              ),
              if (currentUrl.isNotEmpty && currentKey.isNotEmpty)
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(ctx).pop('save_now'),
                  icon: const Icon(Icons.cloud_done_rounded, size: 17),
                  label: const Text('Şimdi Kaydet ve Bağlan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
            ],
          ),
        );

        if (!mounted) return;
        if (choice != 'save_now') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Aşağıdaki "Gelişmiş Bağlantı Ayarları" bölümünden Supabase URL ve API anahtarını girip "Kaydet ve Bağlan" butonuna basın.',
              ),
              duration: Duration(seconds: 4),
            ),
          );
          return;
        }

        // Kullanıcının girdiği URL ve API anahtarını şimdi test edip kaydet
        if (!await syncService.hasInternetConnection()) {
          if (!mounted) return;
          await CloudConnectionErrorDialog.show(
            context,
            issue: CloudConnectionErrorHelper.noInternet(),
          );
          return;
        }

        final connected = await _testConnectionInternal();
        if (!connected || !mounted) {
          return;
        }
        final activeIdForSave = _savedDeviceId.isNotEmpty
            ? _savedDeviceId
            : await DeviceConfigService.getDeviceId();
        await DeviceConfigService.saveConfig(
          deviceId: activeIdForSave,
          dbUrl: currentUrl,
          apiKey: currentKey,
        );
        _supabaseService.updateClient(
          currentUrl,
          currentKey,
          deviceId: activeIdForSave,
        );
      }

      // 2. İnternet kontrolü
      if (!await syncService.hasInternetConnection()) {
        if (!mounted) return;
        await CloudConnectionErrorDialog.show(
          context,
          issue: CloudConnectionErrorHelper.noInternet(),
        );
        return;
      }

      if (!mounted) return;
      final oldDeviceId = _savedDeviceId.isNotEmpty
          ? _savedDeviceId
          : await DeviceConfigService.getDeviceId();
      if (!mounted) return;

      final authResult = await CloudAuthDialog.show(
        context,
        initialDeviceId: oldDeviceId,
      );

      // Kullanıcı giriş/kayıt yapmadan vazgeçtiyse Local modda kal
      if (authResult == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Bulut girişi/kaydı yapılmadığı için Çevrimdışı (Yerel) modda devam ediliyor.',
              ),
            ),
          );
        }
        return;
      }

      // Yeni kayıt ile farklı bir Cihaz ID seçildiyse eski yerel verileri taşı
      if (authResult.isNewRegistration && oldDeviceId != authResult.deviceId) {
        await LocalDatabaseService().copyDeviceDataIfTargetEmpty(
          oldDeviceId,
          authResult.deviceId,
        );
      }

      await DeviceConfigService.saveDeviceId(authResult.deviceId);
      _supabaseService.setDeviceId(authResult.deviceId);
      if (mounted) {
        setState(() {
          _savedDeviceId = authResult.deviceId;
          _deviceIdController.text = authResult.deviceId;
          _devicePasswordController.clear();
          _deviceAuthError = null;
        });
      }
    }

    // Yerel moda geçerken internet varsa mevcut Supabase verilerini ve avatarlarını otomatik yerele al
    if (mode == StorageMode.local) {
      try {
        if (await syncService.hasInternetConnection()) {
          await syncService.pullFromSupabaseToLocal();
        }
      } catch (e) {
        debugPrint('Auto pull before switching to local skipped: $e');
      }
    }

    await syncService.setStorageMode(mode);
    await _loadToothbrushesForDevice(_deviceIdController.text);
    if (!mounted) return;

    if (mode == StorageMode.supabase) {
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Supabase Bulut Modu Aktif'),
          content: const Text(
            'Mevcut verilerinizi şimdi senkronize etmek ister misiniz?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('later'),
              child: const Text('Şimdi Değil'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop('pull'),
              child: const Text('Buluttan İndir'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop('push'),
              style: AppButtonStyles.primary(ctx),
              child: const Text('Yereli Gönder'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (action == 'push') {
        await _pushLocalToSupabase();
      } else if (action == 'pull') {
        await _pullSupabaseToLocal();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Supabase Bulut modu etkinleştirildi. Çevrimdışı kayıtlar internet gelince otomatik gönderilir.',
            ),
            backgroundColor: AppColors.greenSuccess,
          ),
        );
      }
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Çevrimdışı (Yerel) mod etkinleştirildi. Tüm veriler yalnızca bu cihazda saklanır.',
        ),
        backgroundColor: AppColors.greenSuccess,
      ),
    );
  }

  Future<void> _pushLocalToSupabase() async {
    final syncService = context.read<SyncService>();
    if (syncService.isSyncing) return;
    final hasConsent = await _requestKvkkConsentForCloud();
    if (!hasConsent) return;
    try {
      final report = await syncService.pushAllLocalDataToSupabase();
      await _loadToothbrushesForDevice(_deviceIdController.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Supabase senkronizasyonu tamamlandı: ${report.toSummaryText()}'),
            backgroundColor: AppColors.greenSuccess,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Senkronizasyon hatası: $e'),
            backgroundColor: AppColors.redMissed,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _pullSupabaseToLocal() async {
    final syncService = context.read<SyncService>();
    if (syncService.isSyncing) return;
    try {
      final report = await syncService.pullFromSupabaseToLocal();
      await _loadToothbrushesForDevice(_deviceIdController.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Yerel yedek güncellendi (${report.brushesSynced} profil, ${report.recordsSynced} fırçalama, ${report.appointmentsSynced} randevu).',
            ),
            backgroundColor: AppColors.greenSuccess,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('İndirme hatası: $e'),
            backgroundColor: AppColors.redMissed,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Widget _buildExpansionCard({
    required BuildContext context,
    required Color cardColor,
    required Widget leading,
    required Widget title,
    Widget? subtitle,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          maintainState: true,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 4,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            18,
            0,
            18,
            18,
          ),
          leading: leading,
          title: title,
          subtitle: subtitle,
          children: children,
        ),
      ),
    );
  }

  Widget _buildStorageModeAndSyncCard(
    BuildContext context,
    bool isDark,
    Color cardColor,
  ) {
    final syncService = context.watch<SyncService>();
    final isLocal = syncService.storageMode == StorageMode.local;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final lastSyncText = syncService.lastSyncTime != null
        ? DateFormat('dd.MM.yyyy HH:mm').format(syncService.lastSyncTime!.toLocal())
        : 'Henüz senkronize edilmedi';

    return _buildExpansionCard(
      context: context,
      cardColor: cardColor,
      leading: Icon(
        isLocal ? Icons.phone_android_rounded : Icons.cloud_done_rounded,
        color: AppColors.primary,
        size: 20,
      ),
      title: Text(
        'Veri Depolama Modu & Senkronizasyon',
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
      ),
      subtitle: Row(
        children: [
          Flexible(
            child: Text(
              isLocal ? 'Yerel (Local)' : 'Supabase (Bulut)',
              style: TextStyle(fontSize: 12, color: mutedColor),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (!isLocal && syncService.pendingCount > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.amberAccent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${syncService.pendingCount} Bekliyor',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.amberAccent,
                ),
              ),
            ),
          ],
        ],
      ),
      children: [
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _buildModeOption(
                context: context,
                isDark: isDark,
                title: 'Supabase',
                subtitle: 'Bulut + Oto Çevrimdışı',
                icon: Icons.cloud_outlined,
                isSelected: !isLocal,
                onTap: () => _changeStorageMode(StorageMode.supabase),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildModeOption(
                context: context,
                isDark: isDark,
                title: 'Yerel (Local)',
                subtitle: 'Sadece Cihaz İçi',
                icon: Icons.save_alt_rounded,
                isSelected: isLocal,
                onTap: () => _changeStorageMode(StorageMode.local),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          isLocal
              ? 'Tüm profiller, fırçalama kayıtları, avatarlar ve randevular yalnızca bu cihazda saklanır. İnternet olmadan tam çalışır; istediğiniz zaman Supabase\'e gönderebilirsiniz.'
              : 'Veriler Supabase ile çalışır. İnternet kesildiğinde kayıtlar cihazda tutulur ve bağlantı sağlandığında otomatik olarak Supabase\'e gönderilir.',
          style: TextStyle(fontSize: 11.5, color: mutedColor, height: 1.35),
        ),
        const SizedBox(height: 12),
        Divider(
          height: 1,
          color: isDark
              ? AppColors.borderDark.withValues(alpha: 0.45)
              : AppColors.borderLight,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(Icons.history_rounded, size: 15, color: mutedColor),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Son senkronizasyon: $lastSyncText',
                style: TextStyle(fontSize: 11.5, color: mutedColor),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: syncService.isSyncing ? null : _pushLocalToSupabase,
                icon: syncService.isSyncing
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.cloud_upload_rounded, size: 17),
                label: const Text('Supabase\'e Gönder'),
                style: AppButtonStyles.primary(
                  context,
                  size: AppButtonSize.compact,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: syncService.isSyncing ? null : _pullSupabaseToLocal,
                icon: const Icon(Icons.cloud_download_rounded, size: 17),
                label: const Text('Yerele İndir'),
                style: AppButtonStyles.outlined(
                  context,
                  size: AppButtonSize.compact,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildModeOption({
    required BuildContext context,
    required bool isDark,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected
          ? AppColors.primary.withValues(alpha: isDark ? 0.24 : 0.1)
          : (isDark ? AppColors.inputFillDark : AppColors.inputFillLight),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : (isDark
                      ? AppColors.borderDark.withValues(alpha: 0.45)
                      : AppColors.borderLight),
              width: isSelected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 18,
                color: isSelected ? AppColors.primary : Colors.grey,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? AppColors.primary : null,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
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
        ),
      ),
    );
  }

  Future<void> _loadKvkkConsent() async {
    final consent = await DeviceConfigService.getKvkkConsent();
    final date = await DeviceConfigService.getKvkkConsentDate();
    if (mounted) {
      setState(() {
        _kvkkConsentGiven = consent;
        _kvkkConsentDate = date?.toIso8601String();
        _isLoadingKvkk = false;
      });
    }
  }

  @override
  void dispose() {
    _deviceIdController.dispose();
    _devicePasswordController.dispose();
    _newDeviceIdController.dispose();
    _newDeviceEmailController.dispose();
    _newDevicePasswordController.dispose();
    _dbUrlController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _loadToothbrushesForDevice(String deviceId) async {
    final cleanId = deviceId.trim();
    if (cleanId.isEmpty) {
      if (mounted) {
        setState(() {
          _toothbrushes = [];
          _activeStatusMap = {};
        });
      }
      return;
    }

    if (mounted) {
      setState(() => _isLoadingBrushes = true);
    }

    try {
      final brushes = await _supabaseService.getAllToothbrushes(targetDeviceId: cleanId);
      final inactiveSet = await DeviceConfigService.getInactiveBrushIds(cleanId);
      final savedCount = await DeviceConfigService.getBrushCount(cleanId);
      final resolvedCount = brushes.isNotEmpty
          ? brushes.length.clamp(
              DeviceConfigService.minBrushCount,
              DeviceConfigService.maxBrushCount,
            )
          : savedCount;
      final statusMap = <String, bool>{};
      for (final b in brushes) {
        statusMap[b.fircaId] = !inactiveSet.contains(b.fircaId);
      }
      if (mounted) {
        setState(() {
          _toothbrushes = brushes;
          _activeStatusMap = statusMap;
          _brushCount = resolvedCount;
        });
      }
    } catch (e) {
      debugPrint('Error loading brushes for device $cleanId: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingBrushes = false);
      }
    }
  }

  Future<void> _handleBrushCountChange(int targetCount) async {
    if (_isUpdatingBrushCount) return;
    final clamped = targetCount.clamp(
      DeviceConfigService.minBrushCount,
      DeviceConfigService.maxBrushCount,
    );
    if (clamped == _brushCount) return;

    final activeId = _savedDeviceId.isNotEmpty
        ? _savedDeviceId
        : _deviceIdController.text.trim();
    if (activeId.isEmpty) return;

    // Sayı azaltılıyorsa silinecek fırçaları listele ve kullanıcıdan kalıcı silme onayı al
    if (clamped < _brushCount) {
      final toDelete = _toothbrushes.where((b) {
        final num = int.tryParse(b.fircaId.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        return num > clamped;
      }).toList();

      final namesText = toDelete.isNotEmpty
          ? toDelete
              .map((b) =>
                  '• ${b.fircaId}${b.userName.isNotEmpty ? ' (${b.userName})' : ''}')
              .join('\n')
          : '• Firca${clamped + 1}${_brushCount > clamped + 1 ? ' – Firca$_brushCount' : ''}';

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.redMissed),
              SizedBox(width: 8),
              Expanded(child: Text('Fırça Sayısını Azalt')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fırça sayısını $_brushCount → $clamped olarak azaltmak üzeresiniz. Aşağıdaki fırçalar, profilleri, avatarları ve tüm fırçalama geçmişleri kalıcı olarak silinecektir:',
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.redMissed.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.redMissed.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    namesText,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.redMissed,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Bu işlem geri alınamaz. Devam etmek istiyor musunuz?',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Vazgeç'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: AppButtonStyles.destructive(ctx),
              child: const Text('Kalıcı Olarak Sil'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _isUpdatingBrushCount = true);
    try {
      final updated = await _supabaseService.updateDeviceBrushCount(
        deviceId: activeId,
        newCount: clamped,
      );
      final inactiveSet = await DeviceConfigService.getInactiveBrushIds(activeId);
      final statusMap = <String, bool>{};
      for (final b in updated) {
        statusMap[b.fircaId] = !inactiveSet.contains(b.fircaId);
      }
      if (!mounted) return;
      setState(() {
        _toothbrushes = updated;
        _activeStatusMap = statusMap;
        _brushCount = clamped;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Fırça sayısı $clamped olarak güncellendi.'),
          backgroundColor: AppColors.greenSuccess,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Fırça sayısı güncellenemedi: ${e.toString().replaceFirst('Exception: ', '')}',
            ),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdatingBrushCount = false);
      }
    }
  }

  void _onDeviceIdChanged(String val) {
    setState(() {
      _deviceAuthError = null;
    });
  }

  void _generateRandomPassword() {
    final rnd = Random.secure();
    final code = List.generate(8, (_) => rnd.nextInt(10)).join();
    setState(() {
      _newDevicePasswordController.text = code;
      _obscureNewDevicePassword = false;
      _newDeviceStatusMessage = null;
    });
  }

  Future<void> _showForgotPasswordDialog() async {
    final successMessage = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ForgotPasswordDialog(
        initialDeviceId: _deviceIdController.text.trim(),
        supabaseService: _supabaseService,
      ),
    );

    if (successMessage != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.mark_email_read, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(successMessage)),
            ],
          ),
          backgroundColor: AppColors.greenSuccess,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _handleSaveDeviceId() async {
    final deviceId = _deviceIdController.text.trim();
    final password = _devicePasswordController.text.trim();
    if (deviceId.isEmpty || password.length != 8) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSavingDeviceId = true;
      _deviceAuthError = null;
    });

    try {
      // 1. Önce Cihaz ID ve 8 haneli parolayı doğrula
      await _supabaseService.verifyDeviceCredentials(
        deviceId: deviceId,
        password: password,
      );

      // 2. Doğrulama başarılıysa cihazı aktif yap ve bilgilerini getir
      await DeviceConfigService.saveDeviceId(deviceId);
      _supabaseService.setDeviceId(deviceId);
      await _supabaseService.ensureDeviceToothbrushesExist(deviceId);
      await _loadToothbrushesForDevice(deviceId);

      if (mounted) {
        setState(() {
          _savedDeviceId = deviceId;
          _devicePasswordController.clear();
          _deviceAuthError = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Parola doğrulandı! "$deviceId" cihaz bilgileri yüklendi.',
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.greenSuccess,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (mounted) {
        setState(() {
          _deviceAuthError = msg;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSavingDeviceId = false);
      }
    }
  }

  Future<void> _handleCreateNewDevice() async {
    final newId = _newDeviceIdController.text.trim();
    final newEmail = _newDeviceEmailController.text.trim();
    final newPass = _newDevicePasswordController.text.trim();
    if (newId.isEmpty || !_isValidEmail(newEmail) || newPass.length != 8) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isCreatingDevice = true;
      _newDeviceStatusMessage = null;
      _isNewDeviceStatusSuccess = null;
    });

    try {
      await _supabaseService.registerDevice(
        deviceId: newId,
        password: newPass,
        email: newEmail,
      );

      if (mounted) {
        setState(() {
          _newDeviceIdController.clear();
          _newDeviceEmailController.clear();
          _newDevicePasswordController.clear();
          _isNewDeviceStatusSuccess = true;
          _newDeviceStatusMessage =
              '"$newId" cihazı e-posta ve 8 haneli parola ile oluşturuldu. Cihaz Bilgisi bölümünden şifre ile giriş yapabilirsiniz.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('"$newId" cihazı başarıyla eklendi!'),
                ),
              ],
            ),
            backgroundColor: AppColors.greenSuccess,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (mounted) {
        setState(() {
          _isNewDeviceStatusSuccess = false;
          _newDeviceStatusMessage = msg;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCreatingDevice = false);
      }
    }
  }

  void _showKvkkConsentDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('KVKK ve Çocuk Verisi Gizliliği Onayı'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                KvkkConstants.title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 12),
              Text(
                KvkkConstants.fullText,
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Kapat'),
          ),
          if (!_kvkkConsentGiven)
            ElevatedButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await _grantKvkkConsent();
              },
              style: AppButtonStyles.primary(ctx),
              child: const Text('Onay Ver'),
            ),
        ],
      ),
    );
  }

  Future<void> _grantKvkkConsent() async {
    try {
      await DeviceConfigService.setKvkkConsent(true);
      await _loadKvkkConsent();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('KVKK onayı verildi. Veri tabanı yazma işlemleri etkinleştirildi.'),
            backgroundColor: AppColors.greenSuccess,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Onay kaydedilemedi: $e'),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    }
  }

  Future<void> _revokeKvkkConsent() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Onayı Geri Çek'),
        content: const Text(
          'KVKK onayını geri çekerseniz veri tabanına yazma işlemleri (kayıt, güncelleme, silme) engellenecektir. Sadece okuma işlemleri çalışacaktır. Devam etmek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: AppButtonStyles.destructive(ctx),
            child: const Text('Geri Çek'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await DeviceConfigService.setKvkkConsent(false);
        await _loadKvkkConsent();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('KVKK onayı geri çekildi. Veri tabanı yazma işlemleri engellendi.'),
              backgroundColor: AppColors.redMissed,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Onay geri çekilemedi: $e'),
              backgroundColor: AppColors.redMissed,
            ),
          );
        }
      }
    }
  }

  String _formatKvkkDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate);
      return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return isoDate;
    }
  }

  Future<void> _loadInitialSettings() async {
    setState(() => _isLoading = true);
    try {
      final deviceId = await DeviceConfigService.getDeviceId();
      final dbUrl = await DeviceConfigService.getDbUrl();
      final apiKey = await DeviceConfigService.getApiKey();

      _deviceIdController.text = deviceId;
      _savedDeviceId = deviceId.trim();
      _dbUrlController.text = dbUrl;
      _apiKeyController.text = apiKey;

      await _loadToothbrushesForDevice(deviceId);
    } catch (e) {
      debugPrint('Error loading device settings: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<bool> _testConnectionInternal() async {
    final deviceId = _savedDeviceId.isNotEmpty
        ? _savedDeviceId
        : await DeviceConfigService.getDeviceId();
    final url = _dbUrlController.text.trim();
    final apiKey = _apiKeyController.text.trim();

    if (url.isEmpty || apiKey.isEmpty) {
      setState(() {
        _isStatusSuccess = false;
        _statusMessage = 'Lütfen veritabanı adresi ve API Key alanlarını doldurun.';
      });
      return false;
    }

    setState(() {
      _isTesting = true;
      _statusMessage = null;
      _isStatusSuccess = null;
    });

    try {
      await _supabaseService.testConnection(
        url: url,
        anonKey: apiKey,
        deviceId: deviceId,
      );
      if (mounted) {
        setState(() {
          _isStatusSuccess = true;
          _statusMessage = 'Bağlantı başarılı! Cihaz ID ve veritabanı doğrulandı.';
        });
      }
      // Bağlantı başarılıysa cihazın fırçalarını da yükle
      if (deviceId.isNotEmpty) {
        _loadToothbrushesForDevice(deviceId);
      }
      return true;
    } catch (e) {
      if (mounted) {
        setState(() {
          _isStatusSuccess = false;
          _statusMessage = 'Bağlantı başarısız: $e';
        });
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _isTesting = false);
      }
    }
  }

  Future<void> _handleSaveAndConnect() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final deviceId = _savedDeviceId.isNotEmpty
        ? _savedDeviceId
        : await DeviceConfigService.getDeviceId();
    final url = _dbUrlController.text.trim();
    final apiKey = _apiKeyController.text.trim();

    setState(() => _isSaving = true);

    try {
      // 1. Önce bağlantıyı test edelim
      final isConnected = await _testConnectionInternal();
      if (!isConnected) {
        setState(() => _isSaving = false);
        return;
      }

      // 2. Başarılı ise SharedPreferences'a kalıcı olarak kaydedelim
      await DeviceConfigService.saveConfig(
        deviceId: deviceId,
        dbUrl: url,
        apiKey: apiKey,
      );

      // 3. Supabase servisini bu yeni adres, anahtar ve cihaz ID ile güncelleyelim
      _supabaseService.updateClient(url, apiKey, deviceId: deviceId);

      // 4. Yeni Cihaz ID için veritabanında 5 adet fırça (Firca1..Firca5) kontrol et ve yoksa ekle
      await _supabaseService.ensureDeviceToothbrushesExist(deviceId);

      // 5. Kullanıcıların aktif/pasif durumlarını kaydet
      for (final entry in _activeStatusMap.entries) {
        await DeviceConfigService.setBrushActiveStatus(deviceId, entry.key, entry.value);
      }

      // 6. Kullanıcı ayarlarını en son durumuyla güncelle
      await _loadToothbrushesForDevice(deviceId);

      if (mounted) {
        setState(() {
          _savedDeviceId = deviceId;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Cihaz ve veritabanı ayarları başarıyla kaydedildi!'),
                ),
              ],
            ),
            backgroundColor: AppColors.greenSuccess,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kayıt sırasında hata oluştu: $e'),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ??
        (isDark ? AppColors.cardDark : AppColors.cardLight);

    return Scaffold(
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SafeArea(
          top: false,
          child: Column(
          children: [
            const AppBanner(
              title: 'Cihaz Ayarları',
              showBackButton: true,
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20.0),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Bilgi ve Başlık Kartı
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isDark
                                      ? [AppColors.primaryDark, AppColors.primaryLightDark]
                                      : [AppColors.primary.withValues(alpha: 0.12), AppColors.primaryLight.withValues(alpha: 0.08)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.primary.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.15),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.settings_input_composite,
                                      color: AppColors.primary,
                                      size: 30,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Cihaz & Veritabanı Entegrasyonu',
                                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Akıllı diş fırçalığınızın ve mobil uygulamanın bağlanacağı ortam parametrelerini buradan yapılandırabilirsiniz.',
                                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
                            ),
                            const SizedBox(height: 16),
                            _buildStorageModeAndSyncCard(context, isDark, cardColor),
                            const SizedBox(height: 18),

                            // Cihaz Bilgisi / Cihaz Seçimi Kartı (Katlanabilir)
                            _buildExpansionCard(
                              context: context,
                              cardColor: cardColor,
                              leading: const Icon(
                                Icons.memory,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              title: Text(
                                'Cihaz Bilgisi',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                _hasDeviceIdChanged
                                    ? 'Aktif: $_savedDeviceId • Doğrulama bekleniyor'
                                    : (_savedDeviceId.isNotEmpty
                                        ? 'Aktif Cihaz: $_savedDeviceId'
                                        : 'Cihaz ID belirlenmedi'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: _hasDeviceIdChanged
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                  color: _hasDeviceIdChanged
                                      ? AppColors.amberAccent
                                      : (isDark
                                          ? AppColors.secondaryTextDark
                                          : AppColors.secondaryTextLight),
                                ),
                              ),
                              children: [
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _deviceIdController,
                                  onChanged: _onDeviceIdChanged,
                                  decoration: InputDecoration(
                                    labelText: 'Cihaz ID (Device ID)',
                                    hintText: 'Örn: Cihaz1',
                                    prefixIcon: const Icon(Icons.tag),
                                    suffixIcon: _isLoadingBrushes
                                        ? const Padding(
                                            padding: EdgeInsets.all(12),
                                            child: SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            ),
                                          )
                                        : (!_hasDeviceIdChanged &&
                                                _savedDeviceId.isNotEmpty
                                            ? IconButton(
                                                icon: const Icon(
                                                  Icons.sync,
                                                  size: 20,
                                                ),
                                                tooltip: 'Kullanıcıları Yenile',
                                                onPressed: () =>
                                                    _loadToothbrushesForDevice(
                                                  _savedDeviceId,
                                                ),
                                              )
                                            : null),
                                    helperText:
                                        'Farklı bir cihaza geçmek için Cihaz ID ve 8 haneli parolasını girin',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'Cihaz ID boş bırakılamaz';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _devicePasswordController,
                                  obscureText: _obscureDevicePassword,
                                  maxLength: 8,
                                  inputFormatters: [
                                    LengthLimitingTextInputFormatter(8),
                                  ],
                                  onChanged: (_) => setState(() {
                                    _deviceAuthError = null;
                                  }),
                                  decoration: InputDecoration(
                                    labelText: 'Cihaz Parolası (8 Hane)',
                                    hintText: '8 haneli parolayı girin',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscureDevicePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _obscureDevicePassword =
                                              !_obscureDevicePassword;
                                        });
                                      },
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: _showForgotPasswordDialog,
                                    icon: const Icon(
                                      Icons.help_outline_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Parolamı Unuttum'),
                                    style: AppButtonStyles.text(
                                      context,
                                      compact: true,
                                    ),
                                  ),
                                ),
                                if (_deviceAuthError != null) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.redMissed
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppColors.redMissed
                                            .withValues(alpha: 0.5),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.error_outline,
                                          color: AppColors.redMissed,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _deviceAuthError!,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.redMissed,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: _canSaveSelectedDevice
                                        ? _handleSaveDeviceId
                                        : null,
                                    icon: _isSavingDeviceId
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.verified_user_outlined,
                                            size: 18,
                                          ),
                                    label: const Text('Doğrula ve Kaydet'),
                                    style: AppButtonStyles.primary(
                                      context,
                                      size: AppButtonSize.large,
                                      fullWidth: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Yeni Cihaz Ekle Kartı (Yalnızca Bulut / Supabase modunda görünür)
                            if (!context.watch<SyncService>().isLocalMode) ...[
                              _buildExpansionCard(
                                context: context,
                                cardColor: cardColor,
                                leading: const Icon(
                                  Icons.add_circle_outline_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                title: Text(
                                  'Yeni Cihaz Ekle',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                'Yeni Cihaz ID, e-posta ve 8 haneli parola oluşturun',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.secondaryTextDark
                                      : AppColors.secondaryTextLight,
                                ),
                              ),
                              children: [
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _newDeviceIdController,
                                  onChanged: (_) => setState(() {
                                    _newDeviceStatusMessage = null;
                                  }),
                                  decoration: InputDecoration(
                                    labelText: 'Yeni Cihaz ID',
                                    hintText: 'Örn: Cihaz2',
                                    prefixIcon: const Icon(Icons.devices_rounded),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _newDeviceEmailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) => setState(() {
                                    _newDeviceStatusMessage = null;
                                  }),
                                  decoration: InputDecoration(
                                    labelText: 'E-posta Adresi',
                                    hintText: 'ornek@mail.com',
                                    prefixIcon: const Icon(Icons.email_outlined),
                                    errorText: _newDeviceEmailController.text.trim().isNotEmpty &&
                                            !_isValidEmail(_newDeviceEmailController.text)
                                        ? 'Geçerli bir e-posta adresi girin'
                                        : null,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _newDevicePasswordController,
                                  obscureText: _obscureNewDevicePassword,
                                  maxLength: 8,
                                  inputFormatters: [
                                    LengthLimitingTextInputFormatter(8),
                                  ],
                                  onChanged: (_) => setState(() {
                                    _newDeviceStatusMessage = null;
                                  }),
                                  decoration: InputDecoration(
                                    labelText: '8 Haneli Parola',
                                    hintText: 'Tam 8 karakter belirleyin',
                                    prefixIcon: const Icon(Icons.password_rounded),
                                    suffixIcon: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.casino_outlined,
                                            size: 20,
                                          ),
                                          tooltip: 'Rastgele 8 Haneli Parola Üret',
                                          onPressed: _generateRandomPassword,
                                        ),
                                        IconButton(
                                          icon: Icon(
                                            _obscureNewDevicePassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _obscureNewDevicePassword =
                                                  !_obscureNewDevicePassword;
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                if (_newDeviceStatusMessage != null) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: (_isNewDeviceStatusSuccess == true
                                              ? AppColors.greenSuccess
                                              : AppColors.redMissed)
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: (_isNewDeviceStatusSuccess == true
                                                ? AppColors.greenSuccess
                                                : AppColors.redMissed)
                                            .withValues(alpha: 0.5),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          _isNewDeviceStatusSuccess == true
                                              ? Icons.check_circle_outline
                                              : Icons.error_outline,
                                          color: _isNewDeviceStatusSuccess == true
                                              ? AppColors.greenSuccess
                                              : AppColors.redMissed,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _newDeviceStatusMessage!,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  _isNewDeviceStatusSuccess == true
                                                      ? AppColors.greenSuccess
                                                      : AppColors.redMissed,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: _canCreateNewDevice
                                        ? _handleCreateNewDevice
                                        : null,
                                    icon: _isCreatingDevice
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.add_rounded,
                                            size: 20,
                                          ),
                                    label: const Text('Cihazı Oluştur'),
                                    style: AppButtonStyles.primary(
                                      context,
                                      size: AppButtonSize.large,
                                      fullWidth: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                              const SizedBox(height: 18),
                            ],

                            // Kullanıcı / Fırça Yönetimi (Aktif / Pasif - Katlanabilir)
                            Container(
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Theme(
                                data: Theme.of(context).copyWith(
                                  dividerColor: Colors.transparent,
                                ),
                                child: ExpansionTile(
                                  maintainState: true,
                                  tilePadding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 4,
                                  ),
                                  childrenPadding: const EdgeInsets.fromLTRB(
                                    18,
                                    0,
                                    18,
                                    18,
                                  ),
                                  leading: const Icon(
                                    Icons.people_alt_outlined,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  title: Text(
                                    'Kullanıcı Yönetimi (${_savedDeviceId.isNotEmpty ? _savedDeviceId : "Cihaz"})',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    _isLoadingBrushes
                                        ? 'Kullanıcılar yükleniyor...'
                                        : '${_toothbrushes.where((b) => _activeStatusMap[b.fircaId] ?? true).length} / ${_toothbrushes.length} aktif kullanıcı',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? AppColors.secondaryTextDark
                                          : AppColors.secondaryTextLight,
                                    ),
                                  ),
                                  children: [
                                    const SizedBox(height: 6),
                                    // Fırça Sayısı Kontrol Çubuğu (1 - 12)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.inputFillDark
                                            : AppColors.inputFillLight,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.25),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.cleaning_services_rounded,
                                            color: AppColors.primary,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  'Fırça Sayısı',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                Text(
                                                  '1 – 12 arası seçilebilir',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: isDark
                                                        ? AppColors
                                                            .secondaryTextDark
                                                        : AppColors
                                                            .secondaryTextLight,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (_isUpdatingBrushCount)
                                            const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          else
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  onPressed: _brushCount >
                                                          DeviceConfigService
                                                              .minBrushCount
                                                      ? () =>
                                                          _handleBrushCountChange(
                                                            _brushCount - 1,
                                                          )
                                                      : null,
                                                  icon: const Icon(
                                                    Icons
                                                        .remove_circle_outline_rounded,
                                                  ),
                                                  color: AppColors.redMissed,
                                                  tooltip: 'Fırça azalt',
                                                  constraints:
                                                      const BoxConstraints(
                                                    minWidth: 34,
                                                    minHeight: 34,
                                                  ),
                                                  padding: EdgeInsets.zero,
                                                ),
                                                Container(
                                                  constraints:
                                                      const BoxConstraints(
                                                    minWidth: 34,
                                                  ),
                                                  alignment: Alignment.center,
                                                  child: Text(
                                                    '$_brushCount',
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: AppColors.primary,
                                                    ),
                                                  ),
                                                ),
                                                IconButton(
                                                  onPressed: _brushCount <
                                                          DeviceConfigService
                                                              .maxBrushCount
                                                      ? () =>
                                                          _handleBrushCountChange(
                                                            _brushCount + 1,
                                                          )
                                                      : null,
                                                  icon: const Icon(
                                                    Icons
                                                        .add_circle_outline_rounded,
                                                  ),
                                                  color: AppColors.primary,
                                                  tooltip: 'Fırça artır',
                                                  constraints:
                                                      const BoxConstraints(
                                                    minWidth: 34,
                                                    minHeight: 34,
                                                  ),
                                                  padding: EdgeInsets.zero,
                                                ),
                                              ],
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Bu cihaza bağlı kullanıcıları aktif/pasif yapın. 4 kullanıcı aktif olduğunda 2x2 düzeninde listelenir.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark
                                            ? AppColors.secondaryTextDark
                                            : AppColors.secondaryTextLight,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                  if (_isLoadingBrushes && _toothbrushes.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 24),
                                      child: Center(child: CircularProgressIndicator()),
                                    )
                                  else if (_toothbrushes.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                      child: Center(
                                        child: Text(
                                          'Bu cihaza ait kullanıcı fırçası henüz yüklenmedi.\n"Kaydet ve Bağlan" ile otomatik oluşturabilirsiniz.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    ..._toothbrushes.map((brush) {
                                      final isBrushActive = _activeStatusMap[brush.fircaId] ?? true;
                                      final numberStr = brush.fircaId.replaceAll(RegExp(r'[^0-9]'), '');
                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 8),
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: isBrushActive
                                              ? AppColors.primary.withValues(alpha: 0.08)
                                              : (isDark ? Colors.grey[850] : Colors.grey[100]),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: isBrushActive
                                                ? AppColors.primary.withValues(alpha: 0.3)
                                                : Colors.grey.withValues(alpha: 0.2),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 14,
                                              backgroundColor: isBrushActive
                                                  ? AppColors.primary
                                                  : Colors.grey[400],
                                              child: Text(
                                                numberStr.isNotEmpty ? numberStr : '#',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    brush.userName.isNotEmpty
                                                        ? brush.userName
                                                        : brush.fircaId,
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 14,
                                                      color: isBrushActive
                                                          ? null
                                                          : Colors.grey[600],
                                                    ),
                                                  ),
                                                  Text(
                                                    '${brush.fircaId} • ${isBrushActive ? "Aktif" : "Pasif"}',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: isBrushActive
                                                          ? AppColors.primary
                                                          : Colors.grey[500],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Switch.adaptive(
                                              value: isBrushActive,
                                              activeThumbColor: AppColors.primary,
                                              onChanged: (val) async {
                                                setState(() {
                                                  _activeStatusMap[brush.fircaId] = val;
                                                });
                                                final currentDeviceId = _savedDeviceId;
                                                if (currentDeviceId.isNotEmpty) {
                                                  await DeviceConfigService.setBrushActiveStatus(
                                                    currentDeviceId,
                                                    brush.fircaId,
                                                    val,
                                                  );
                                                }
                                              },
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Veritabanı ve API Key Kartı (Gelişmiş / Katlanabilir)
                            Container(
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Theme(
                                data: Theme.of(context).copyWith(
                                  dividerColor: Colors.transparent,
                                ),
                                child: ExpansionTile(
                                  maintainState: true,
                                  tilePadding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 4,
                                  ),
                                  childrenPadding: const EdgeInsets.fromLTRB(
                                    18,
                                    0,
                                    18,
                                    18,
                                  ),
                                  leading: const Icon(
                                    Icons.dns_rounded,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  title: Text(
                                    'Gelişmiş Bağlantı Ayarları',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    context.watch<SyncService>().isLocalMode
                                        ? 'Supabase modunda kullanılır • Şu an çevrimdışı'
                                        : 'Supabase URL ve API anahtarı',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? AppColors.secondaryTextDark
                                          : AppColors.secondaryTextLight,
                                    ),
                                  ),
                                  children: [
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _dbUrlController,
                                      keyboardType: TextInputType.url,
                                      textInputAction: TextInputAction.next,
                                      decoration: InputDecoration(
                                        labelText:
                                            'Veritabanı Bağlantı Adresi (URL)',
                                        hintText: 'https://xxxx.supabase.co',
                                        prefixIcon:
                                            const Icon(Icons.cloud_outlined),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      validator: (val) {
                                        if (val == null || val.trim().isEmpty) {
                                          return 'Veritabanı adresi boş bırakılamaz';
                                        }
                                        if (!val
                                                .trim()
                                                .startsWith('http://') &&
                                            !val
                                                .trim()
                                                .startsWith('https://')) {
                                          return 'Geçerli bir URL giriniz (https://...)';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                    TextFormField(
                                      controller: _apiKeyController,
                                      obscureText: _obscureApiKey,
                                      textInputAction: TextInputAction.done,
                                      decoration: InputDecoration(
                                        labelText:
                                            'API Key (Anon / Public Key)',
                                        hintText: 'eyJhbGciOi...',
                                        prefixIcon:
                                            const Icon(Icons.key_outlined),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscureApiKey
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _obscureApiKey = !_obscureApiKey;
                                            });
                                          },
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      validator: (val) {
                                        if (val == null || val.trim().isEmpty) {
                                          return 'API Key boş bırakılamaz';
                                        }
                                        return null;
                                      },
                                    ),
                                    if (_statusMessage != null) ...[
                                      const SizedBox(height: 14),
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: _isStatusSuccess == true
                                              ? AppColors.greenSuccess
                                                  .withValues(alpha: 0.12)
                                              : AppColors.redMissed
                                                  .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: _isStatusSuccess == true
                                                ? AppColors.greenSuccess
                                                : AppColors.redMissed,
                                            width: 1.2,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              _isStatusSuccess == true
                                                  ? Icons.check_circle
                                                  : Icons.error_outline,
                                              color: _isStatusSuccess == true
                                                  ? AppColors.greenSuccess
                                                  : AppColors.redMissed,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                _statusMessage!,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      _isStatusSuccess == true
                                                          ? AppColors
                                                              .greenSuccess
                                                          : AppColors.redMissed,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 16),
                                    Row(
                                      children: [
                                        // Bağlantıyı Test Et Butonu
                                        Expanded(
                                          flex: 2,
                                          child: OutlinedButton(
                                            onPressed: (_isTesting || _isSaving)
                                                ? null
                                                : _testConnectionInternal,
                                            style: AppButtonStyles.outlined(
                                              context,
                                              size: AppButtonSize.large,
                                            ),
                                            child: _isTesting
                                                ? const SizedBox(
                                                    height: 20,
                                                    width: 20,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                                  )
                                                : const FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Icon(
                                                          Icons.network_check,
                                                          size: 18,
                                                        ),
                                                        SizedBox(width: 6),
                                                        Text('Test Et'),
                                                      ],
                                                    ),
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),

                                        // Kaydet ve Bağlan Butonu
                                        Expanded(
                                          flex: 3,
                                          child: ElevatedButton(
                                            onPressed: (_isTesting || _isSaving)
                                                ? null
                                                : _handleSaveAndConnect,
                                            style: AppButtonStyles.primary(
                                              context,
                                              size: AppButtonSize.large,
                                            ),
                                            child: _isSaving
                                                ? const SizedBox(
                                                    height: 20,
                                                    width: 20,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Colors.white,
                                                    ),
                                                  )
                                                : const FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Icon(
                                                          Icons.save_outlined,
                                                          size: 19,
                                                        ),
                                                        SizedBox(width: 6),
                                                        Text(
                                                          'Kaydet ve Bağlan',
                                                        ),
                                                      ],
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
                            const SizedBox(height: 20),

                            // KVKK ve Çocuk Verisi Gizliliği Kartı (Katlanabilir)
                            Container(
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Theme(
                                data: Theme.of(context).copyWith(
                                  dividerColor: Colors.transparent,
                                ),
                                child: ExpansionTile(
                                  maintainState: true,
                                  tilePadding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 4,
                                  ),
                                  childrenPadding: const EdgeInsets.fromLTRB(
                                    18,
                                    0,
                                    18,
                                    18,
                                  ),
                                  leading: const Icon(
                                    Icons.privacy_tip_outlined,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  title: Text(
                                    'KVKK ve Çocuk Verisi Gizliliği',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    _isLoadingKvkk
                                        ? 'Durum kontrol ediliyor...'
                                        : (_kvkkConsentGiven
                                            ? 'Onay Verildi'
                                            : 'Onay Verilmedi'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _isLoadingKvkk
                                          ? (isDark
                                              ? AppColors.secondaryTextDark
                                              : AppColors.secondaryTextLight)
                                          : (_kvkkConsentGiven
                                              ? AppColors.greenSuccess
                                              : AppColors.redMissed),
                                    ),
                                  ),
                                  children: [
                                    const SizedBox(height: 6),
                                    Text(
                                      'Kişisel verilerinizin işlenmesi ve çocuk verisi gizliliği için onayınız gereklidir. Onay verilmezse veri tabanına yazma işlemleri engellenir.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark
                                            ? AppColors.secondaryTextDark
                                            : AppColors.secondaryTextLight,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                  if (_isLoadingKvkk)
                                    const Center(child: CircularProgressIndicator())
                                  else ...[
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: _kvkkConsentGiven
                                            ? AppColors.greenSuccess.withValues(alpha: 0.12)
                                            : AppColors.redMissed.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: _kvkkConsentGiven
                                              ? AppColors.greenSuccess
                                              : AppColors.redMissed,
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            _kvkkConsentGiven
                                                ? Icons.check_circle
                                                : Icons.cancel_outlined,
                                            color: _kvkkConsentGiven
                                                ? AppColors.greenSuccess
                                                : AppColors.redMissed,
                                            size: 24,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  _kvkkConsentGiven
                                                      ? 'Onay Verildi'
                                                      : 'Onay Verilmedi',
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.bold,
                                                    color: _kvkkConsentGiven
                                                        ? AppColors.greenSuccess
                                                        : AppColors.redMissed,
                                                  ),
                                                ),
                                                if (_kvkkConsentGiven && _kvkkConsentDate != null)
                                                  Text(
                                                    'Onay Tarihi: ${_formatKvkkDate(_kvkkConsentDate!)}',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    if (!_kvkkConsentGiven)
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          onPressed: _showKvkkConsentDialog,
                                          icon: const Icon(Icons.privacy_tip_outlined, size: 18),
                                          label: const Text(
                                            'KVKK Metnini Gör ve Onayla',
                                          ),
                                          style: AppButtonStyles.primary(
                                            context,
                                            size: AppButtonSize.large,
                                            fullWidth: true,
                                          ),
                                        ),
                                      )
                                    else
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton.icon(
                                              onPressed: _showKvkkConsentDialog,
                                              icon: const Icon(Icons.description_outlined, size: 18),
                                              label: const Text('Metni Görüntüle'),
                                              style: AppButtonStyles.outlined(context),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: ElevatedButton.icon(
                                              onPressed: _revokeKvkkConsent,
                                              icon: const Icon(Icons.block_outlined, size: 18),
                                              label: const Text('Onayı Geri Çek'),
                                              style: AppButtonStyles.destructive(context),
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ],
                              ),
                            ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        ),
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

class _ForgotPasswordDialog extends StatefulWidget {
  final String initialDeviceId;
  final SupabaseService supabaseService;

  const _ForgotPasswordDialog({
    required this.initialDeviceId,
    required this.supabaseService,
  });

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final TextEditingController _idController;
  final TextEditingController _emailController = TextEditingController();

  bool _isSending = false;
  String? _errorMsg;
  String? _revealedLocalPassword;

  @override
  void initState() {
    super.initState();
    _idController = TextEditingController(text: widget.initialDeviceId);
  }

  @override
  void dispose() {
    _idController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());
  }

  Future<void> _submit() async {
    if (_isSending) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSending = true;
      _errorMsg = null;
      _revealedLocalPassword = null;
    });

    try {
      final result = await widget.supabaseService.sendDevicePasswordToEmail(
        deviceId: _idController.text.trim(),
        email: _emailController.text.trim(),
      );
      if (!mounted) return;
      if (result.sentByEmail) {
        Navigator.of(context).pop(result.message);
        return;
      }
      setState(() {
        _isSending = false;
        _revealedLocalPassword = result.localPassword;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _errorMsg = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _idController.text.trim().isNotEmpty &&
        _isValidEmail(_emailController.text) &&
        !_isSending;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.mark_email_read_outlined, color: AppColors.primary),
          SizedBox(width: 8),
          Expanded(child: Text('Parolamı Unuttum')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Cihaz ID ve kayıtlı e-posta adresinizi girin. Bilgiler eşleşirse 8 haneli parolanız e-posta adresinize gönderilir.',
              style: TextStyle(fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _idController,
              enabled: !_isSending,
              onChanged: (_) => setState(() {
                _errorMsg = null;
                _revealedLocalPassword = null;
              }),
              decoration: InputDecoration(
                labelText: 'Cihaz ID',
                hintText: 'Örn: Cihaz1',
                prefixIcon: const Icon(Icons.tag),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              enabled: !_isSending,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() {
                _errorMsg = null;
                _revealedLocalPassword = null;
              }),
              decoration: InputDecoration(
                labelText: 'Kayıtlı E-posta Adresi',
                hintText: 'ornek@mail.com',
                prefixIcon: const Icon(Icons.email_outlined),
                errorText: _emailController.text.trim().isNotEmpty &&
                        !_isValidEmail(_emailController.text)
                    ? 'Geçerli bir e-posta adresi girin'
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.redMissed.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.redMissed.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.redMissed,
                  ),
                ),
              ),
            ],
            if (_revealedLocalPassword != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.greenSuccess.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.greenSuccess.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Yerel Mod — Doğrulanan Cihaz Parolası',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.greenSuccess,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SelectableText(
                      _revealedLocalPassword!,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSending ? null : () => Navigator.of(context).pop(),
          child: const Text('Kapat'),
        ),
        ElevatedButton.icon(
          onPressed: canSend ? _submit : null,
          icon: _isSending
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.send_rounded, size: 17),
          label: const Text('Parolayı Gönder'),
          style: AppButtonStyles.primary(context),
        ),
      ],
    );
  }
}
