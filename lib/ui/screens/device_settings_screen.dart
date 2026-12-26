import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/kvkk_constants.dart';
import '../../core/constants/supabase_constants.dart';
import '../../core/theme/app_button_styles.dart';
import '../../core/services/device_config_service.dart';
import '../../core/services/local_database_service.dart';
import '../../core/services/sync_service.dart';
import '../../core/utils/cloud_connection_error_helper.dart';
import '../../data/models/toothbrush.dart';
import '../../data/services/supabase_service.dart';
import '../widgets/account_deletion_settings_card.dart';
import '../widgets/app_banner.dart';
import '../widgets/background_execution_settings_card.dart';
import '../widgets/child_lock_settings_card.dart';
import '../widgets/cloud_auth_dialog.dart';
import '../widgets/cloud_connection_error_dialog.dart';
import '../widgets/device_qr_import_preview_sheet.dart';
import '../widgets/device_qr_share_sheet.dart';
import 'device_qr_scanner_screen.dart';

class DeviceSettingsScreen extends StatefulWidget {
  const DeviceSettingsScreen({super.key});

  @override
  State<DeviceSettingsScreen> createState() => _DeviceSettingsScreenState();
}

class _DeviceSettingsScreenState extends State<DeviceSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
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
  bool _isImportingQr = false;
  bool _obscureApiKey = true;
  String _savedDeviceId = '';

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
        title: Text('device.kvkk_title'.tr()),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'device.kvkk_cloud_notice'.tr(),
                style: const TextStyle(fontSize: 13, height: 1.4),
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
            child: Text('common.cancel'.tr()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: AppButtonStyles.primary(ctx),
            child: Text('device.accept_continue'.tr()),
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
            title: Row(
              children: [
                const Icon(Icons.dns_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'device.save_conn_first_title'.tr(),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: Text(
              hasUnsavedConnChanges
                  ? 'device.save_conn_unsaved_desc'.tr()
                  : 'device.save_conn_required_desc'.tr(),
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop('cancel'),
                child: Text('cloud.stay_local'.tr()),
              ),
              if (currentUrl.isNotEmpty && currentKey.isNotEmpty)
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(ctx).pop('save_now'),
                  icon: const Icon(Icons.cloud_done_rounded, size: 17),
                  label: Text('device.save_connect_now'.tr()),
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
            SnackBar(
              content: Text('device.save_conn_snackbar'.tr()),
              duration: const Duration(seconds: 4),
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
            SnackBar(
              content: Text('device.staying_local_no_auth'.tr()),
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
    await _loadToothbrushesForDevice(_savedDeviceId);
    if (!mounted) return;

    if (mode == StorageMode.supabase) {
      await _promptPostCloudSwitchSync();
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('device.local_mode_enabled_msg'.tr()),
        backgroundColor: AppColors.greenSuccess,
      ),
    );
  }

  Future<void> _promptPostCloudSwitchSync({
    bool showLaterSnackBar = true,
  }) async {
    if (!mounted) return;
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('device.cloud_active_title'.tr()),
        content: Text('device.cloud_active_sync_prompt'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('later'),
            child: Text('device.not_now'.tr()),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop('pull'),
            child: Text('device.pull_from_cloud'.tr()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop('push'),
            style: AppButtonStyles.primary(ctx),
            child: Text('device.push_local'.tr()),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'push') {
      await _pushLocalToSupabase();
    } else if (action == 'pull') {
      await _pullSupabaseToLocal();
    } else if (showLaterSnackBar) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('device.cloud_mode_enabled_msg'.tr()),
          backgroundColor: AppColors.greenSuccess,
        ),
      );
    }
  }

  Future<void> _handleShareQr() async {
    final syncService = context.read<SyncService>();
    final deviceId = _savedDeviceId.trim().isEmpty
        ? DeviceConfigService.defaultDeviceId
        : _savedDeviceId.trim();
    final savedEmail = await DeviceConfigService.getDeviceEmail(deviceId) ??
        _supabaseService.currentUserEmail;
    if (!mounted) return;
    await DeviceQrShareSheet.show(
      context,
      deviceId: deviceId,
      storageMode: syncService.storageMode,
      dbUrl: _dbUrlController.text.trim(),
      apiKey: _apiKeyController.text.trim(),
      accountEmail: savedEmail,
    );
  }

  Future<void> _handleScanAndImportQr() async {
    final imported = await DeviceQrScannerScreen.open(context);
    if (imported == null || !mounted) return;

    final syncService = context.read<SyncService>();
    final confirmed = await DeviceQrImportPreviewSheet.show(
      context,
      importedConfig: imported,
      currentDeviceId: _savedDeviceId.trim().isEmpty
          ? DeviceConfigService.defaultDeviceId
          : _savedDeviceId.trim(),
      currentStorageMode: syncService.storageMode,
      pendingSyncCount: syncService.pendingCount,
    );
    if (!confirmed || !mounted) return;

    final prevDeviceId = _savedDeviceId;
    final prevUrl = _dbUrlController.text.trim().isNotEmpty
        ? _dbUrlController.text.trim()
        : SupabaseConstants.url;
    final prevKey = _apiKeyController.text.trim().isNotEmpty
        ? _apiKeyController.text.trim()
        : SupabaseConstants.anonKey;
    final targetUrl =
        imported.customServer ? imported.dbUrl! : SupabaseConstants.url;
    final targetKey =
        imported.customServer ? imported.apiKey! : SupabaseConstants.anonKey;
    final serverChanged = targetUrl != prevUrl || targetKey != prevKey;

    if (imported.customServer) {
      if (mounted) {
        setState(() => _isImportingQr = true);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('device.qr_import_verifying'.tr()),
                  ),
                ],
              ),
              duration: const Duration(seconds: 15),
            ),
          );
      }

      try {
        await _supabaseService.testConnection(
          url: targetUrl,
          anonKey: targetKey,
          deviceId: imported.deviceId,
        );
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('device.qr_import_connection_failed'.tr()),
                backgroundColor: AppColors.redMissed,
              ),
            );
        }
        return;
      } finally {
        if (mounted) {
          setState(() => _isImportingQr = false);
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
    }

    if (imported.storageMode == StorageMode.supabase) {
      if (!await DeviceConfigService.hasKvkkConsent()) {
        final hasConsent = await _requestKvkkConsentForCloud();
        if (!hasConsent || !mounted) return;
      }

      if (!await syncService.hasInternetConnection()) {
        if (mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('device.qr_import_connection_failed'.tr()),
                backgroundColor: AppColors.redMissed,
              ),
            );
        }
        return;
      }

      if (serverChanged) {
        try {
          await _supabaseService.signOut();
        } catch (_) {}
        _supabaseService.updateClient(
          targetUrl,
          targetKey,
          deviceId: imported.deviceId,
        );
      }

      String? resolvedDeviceId;

      if (imported.hasCredentials) {
        try {
          resolvedDeviceId = await _supabaseService.signInWithEmail(
            email: imported.accountEmail!,
            password: imported.accountPassword!,
            deviceId: imported.deviceId,
          );
          await DeviceConfigService.saveRegisteredDevice(
            resolvedDeviceId,
            imported.accountPassword!,
            email: imported.accountEmail!,
          );
        } catch (_) {
          resolvedDeviceId = null;
          if (mounted) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text('device.qr_auto_login_failed'.tr()),
                  backgroundColor: AppColors.amberAccent,
                ),
              );
          }
        }
      }

      if (resolvedDeviceId == null) {
        if (!mounted) return;
        final authResult = await CloudAuthDialog.show(
          context,
          initialDeviceId: imported.deviceId,
        );

        if (authResult == null) {
          if (serverChanged) {
            _supabaseService.updateClient(
              prevUrl,
              prevKey,
              deviceId: prevDeviceId,
            );
          }
          if (mounted) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text('device.qr_import_auth_cancelled'.tr()),
                ),
              );
          }
          return;
        }
        resolvedDeviceId = authResult.deviceId;
      }

      await DeviceConfigService.saveConfig(
        deviceId: resolvedDeviceId,
        dbUrl: targetUrl,
        apiKey: targetKey,
      );
      _supabaseService.setDeviceId(resolvedDeviceId);
      await syncService.setStorageMode(StorageMode.supabase);
      await syncService.refreshStatus();
      if (mounted) {
        setState(() {
          _savedDeviceId = resolvedDeviceId!;
          _dbUrlController.text = targetUrl;
          _apiKeyController.text = targetKey;
        });
      }
      await _loadToothbrushesForDevice(resolvedDeviceId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('device.qr_import_success'.tr()),
            backgroundColor: AppColors.greenSuccess,
          ),
        );
      await _promptPostCloudSwitchSync(showLaterSnackBar: false);
      return;
    }

    if (imported.customServer) {
      await DeviceConfigService.saveConfig(
        deviceId: imported.deviceId,
        dbUrl: targetUrl,
        apiKey: targetKey,
      );
      _supabaseService.updateClient(
        targetUrl,
        targetKey,
        deviceId: imported.deviceId,
      );
    } else {
      await DeviceConfigService.saveDeviceId(imported.deviceId);
      _supabaseService.setDeviceId(imported.deviceId);
    }
    if (syncService.storageMode != StorageMode.local) {
      await syncService.setStorageMode(StorageMode.local);
    }
    await syncService.refreshStatus();
    await _loadInitialSettings();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('device.qr_import_success'.tr()),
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
      await _loadToothbrushesForDevice(_savedDeviceId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('device.sync_completed'.tr(args: [report.toSummaryText()])),
            backgroundColor: AppColors.greenSuccess,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('device.sync_error'.tr(args: [e.toString()])),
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
      await _loadToothbrushesForDevice(_savedDeviceId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'device.local_backup_updated'.tr(
                args: [
                  '${report.brushesSynced}',
                  '${report.recordsSynced}',
                  '${report.appointmentsSynced}',
                ],
              ),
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
            content: Text('device.pull_error'.tr(args: [e.toString()])),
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
        : 'device.never_synced'.tr();

    return _buildExpansionCard(
      context: context,
      cardColor: cardColor,
      leading: Icon(
        isLocal ? Icons.phone_android_rounded : Icons.cloud_done_rounded,
        color: AppColors.primary,
        size: 20,
      ),
      title: Text(
        'device.storage_and_sync_title'.tr(),
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
      ),
      subtitle: Row(
        children: [
          Flexible(
            child: Text(
              isLocal ? 'device.mode_local'.tr() : 'device.mode_supabase'.tr(),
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
                'device.pending_count'.tr(args: ['${syncService.pendingCount}']),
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
                subtitle: 'device.supabase_option_sub'.tr(),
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
                title: 'device.mode_local'.tr(),
                subtitle: 'device.local_option_sub'.tr(),
                icon: Icons.save_alt_rounded,
                isSelected: isLocal,
                onTap: () => _changeStorageMode(StorageMode.local),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          isLocal ? 'device.local_mode_desc'.tr() : 'device.cloud_mode_desc'.tr(),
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
                'device.last_sync_label'.tr(args: [lastSyncText]),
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
                label: Text('device.push_to_supabase'.tr()),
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
                label: Text('device.pull_to_local'.tr()),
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

    final activeId = _savedDeviceId.trim();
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
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.redMissed),
              const SizedBox(width: 8),
              Expanded(child: Text('device.reduce_brush_count_title'.tr())),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'device.reduce_brush_count_desc'.tr(
                    args: ['$_brushCount', '$clamped'],
                  ),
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
                Text(
                  'device.irreversible_confirm'.tr(),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('common.cancel'.tr()),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: AppButtonStyles.destructive(ctx),
              child: Text('device.delete_permanently'.tr()),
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
          content: Text('device.brush_count_updated'.tr(args: ['$clamped'])),
          backgroundColor: AppColors.greenSuccess,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'device.brush_count_update_error'.tr(
                args: [e.toString().replaceFirst('Exception: ', '')],
              ),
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

  void _showKvkkConsentDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(KvkkConstants.title),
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
            child: Text('common.close'.tr()),
          ),
          if (!_kvkkConsentGiven)
            ElevatedButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await _grantKvkkConsent();
              },
              style: AppButtonStyles.primary(ctx),
              child: Text('device.give_consent'.tr()),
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
          SnackBar(
            content: Text('device.kvkk_granted_msg'.tr()),
            backgroundColor: AppColors.greenSuccess,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('device.kvkk_save_error'.tr(args: [e.toString()])),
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
        title: Text('device.kvkk_revoke_title'.tr()),
        content: Text('device.kvkk_revoke_desc'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('common.cancel'.tr()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: AppButtonStyles.destructive(ctx),
            child: Text('device.kvkk_revoke_btn'.tr()),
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
            SnackBar(
              content: Text('device.kvkk_revoked_msg'.tr()),
              backgroundColor: AppColors.redMissed,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('device.kvkk_revoke_error'.tr(args: [e.toString()])),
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
        _statusMessage = 'device.conn_fields_required'.tr();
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
          _statusMessage = 'device.conn_success'.tr();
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
          _statusMessage = 'device.conn_failed'.tr(args: [e.toString()]);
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
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('device.config_saved'.tr()),
                ),
              ],
            ),
            backgroundColor: AppColors.greenSuccess,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('device.config_save_error'.tr(args: [e.toString()])),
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

  Widget _buildDeviceInfoCard(BuildContext context, bool isDark) {
    final syncService = context.watch<SyncService>();
    final isLocal = syncService.storageMode == StorageMode.local;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final modeColor = isLocal ? AppColors.greenSuccess : AppColors.primary;
    final activeUserCount =
        _toothbrushes.where((b) => _activeStatusMap[b.fircaId] ?? true).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [AppColors.primaryDark, AppColors.primaryLightDark]
              : [
                  AppColors.primary.withValues(alpha: 0.12),
                  AppColors.primaryLight.withValues(alpha: 0.08),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.memory_rounded,
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'device.device_info_title'.tr(),
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: modeColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            isLocal
                                ? 'device.mode_local_short'.tr()
                                : 'Supabase',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: modeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _savedDeviceId.isNotEmpty
                          ? 'device.active_device'.tr(args: [_savedDeviceId])
                          : 'device.no_device_id'.tr(),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isLoadingBrushes
                          ? 'device.loading_users'.tr()
                          : 'device.active_users_ratio'.tr(
                              args: [
                                '$activeUserCount',
                                '${_toothbrushes.length}',
                              ],
                            ),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: mutedColor,
                          ),
                    ),
                  ],
                ),
              ),
              if (_isLoadingBrushes)
                const Padding(
                  padding: EdgeInsets.all(10),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else if (_savedDeviceId.isNotEmpty)
                IconButton(
                  icon:
                      const Icon(Icons.sync_rounded, color: AppColors.primary),
                  tooltip: 'device.refresh_users'.tr(),
                  onPressed: () => _loadToothbrushesForDevice(_savedDeviceId),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: AppColors.primary.withValues(alpha: isDark ? 0.28 : 0.18),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: (_isSaving ||
                          _isTesting ||
                          _isLoading ||
                          _isImportingQr)
                      ? null
                      : _handleShareQr,
                  icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                  label: Text(
                    'device.qr_share_btn'.tr(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: AppButtonStyles.outlined(
                    context,
                    size: AppButtonSize.compact,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: (_isSaving ||
                          _isTesting ||
                          _isLoading ||
                          _isImportingQr)
                      ? null
                      : _handleScanAndImportQr,
                  icon: _isImportingQr
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.qr_code_scanner_rounded, size: 18),
                  label: Text(
                    'device.qr_scan_btn'.tr(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: AppButtonStyles.primary(
                    context,
                    size: AppButtonSize.compact,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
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
            AppBanner(
              title: 'device.title'.tr(),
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
                            // En üstte Cihaz Bilgisi Kartı
                            _buildDeviceInfoCard(context, isDark),
                            const SizedBox(height: 16),
                            _buildStorageModeAndSyncCard(context, isDark, cardColor),
                            const SizedBox(height: 18),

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
                                    'device.user_management_title'.tr(
                                      args: [
                                        _savedDeviceId.isNotEmpty
                                            ? _savedDeviceId
                                            : 'device.default_device_label'.tr(),
                                      ],
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    _isLoadingBrushes
                                        ? 'device.loading_users'.tr()
                                        : 'device.active_users_ratio'.tr(
                                            args: [
                                              '${_toothbrushes.where((b) => _activeStatusMap[b.fircaId] ?? true).length}',
                                              '${_toothbrushes.length}',
                                            ],
                                          ),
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
                                                Text(
                                                  'device.brush_count'.tr(),
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                Text(
                                                  'device.brush_count_range'.tr(),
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
                                                  tooltip: 'device.decrease_brush'.tr(),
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
                                                  tooltip: 'device.increase_brush'.tr(),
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
                                      'device.user_management_desc'.tr(),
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
                                          'device.no_brushes_loaded'.tr(),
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
                                                    '${brush.fircaId} • ${isBrushActive ? "toothbrush.active".tr() : "toothbrush.inactive".tr()}',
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
                                              activeThumbColor: Colors.white,
                                              activeTrackColor: AppColors.primary,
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
                                    'device.connection_settings'.tr(),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    context.watch<SyncService>().isLocalMode
                                        ? 'device.conn_settings_sub_offline'.tr()
                                        : 'device.conn_settings_sub_online'.tr(),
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
                                        labelText: 'device.db_url_label'.tr(),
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
                                          return 'device.db_url_required'.tr();
                                        }
                                        if (!val
                                                .trim()
                                                .startsWith('http://') &&
                                            !val
                                                .trim()
                                                .startsWith('https://')) {
                                          return 'device.db_url_invalid'.tr();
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
                                          return 'device.api_key_required'.tr();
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
                                                : FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        const Icon(
                                                          Icons.network_check,
                                                          size: 18,
                                                        ),
                                                        const SizedBox(width: 6),
                                                        Text('device.test_btn'.tr()),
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
                                                : FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        const Icon(
                                                          Icons.save_outlined,
                                                          size: 19,
                                                        ),
                                                        const SizedBox(width: 6),
                                                        Text(
                                                          'device.save_connect'.tr(),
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
                                    'device.kvkk_card_title'.tr(),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    _isLoadingKvkk
                                        ? 'device.kvkk_checking'.tr()
                                        : (_kvkkConsentGiven
                                            ? 'device.kvkk_status_given'.tr()
                                            : 'device.kvkk_status_not_given'.tr()),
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
                                      'device.kvkk_card_desc'.tr(),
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
                                                      ? 'device.kvkk_status_given'.tr()
                                                      : 'device.kvkk_status_not_given'.tr(),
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
                                                    'device.kvkk_date_label'.tr(
                                                      args: [_formatKvkkDate(_kvkkConsentDate!)],
                                                    ),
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
                                          label: Text(
                                            'device.kvkk_view_and_accept'.tr(),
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
                                              label: Text('device.kvkk_view_text'.tr()),
                                              style: AppButtonStyles.outlined(context),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: ElevatedButton.icon(
                                              onPressed: _revokeKvkkConsent,
                                              icon: const Icon(Icons.block_outlined, size: 18),
                                              label: Text('device.kvkk_revoke_title'.tr()),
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
                            const BackgroundExecutionSettingsCard(),
                            const SizedBox(height: 16),
                            const ChildLockSettingsCard(),
                            const SizedBox(height: 16),
                            AccountDeletionSettingsCard(
                              onAccountDeleted: () {
                                if (mounted) {
                                  setState(() {});
                                }
                              },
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
