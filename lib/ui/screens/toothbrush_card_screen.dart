import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_locales.dart';
import '../../core/theme/app_button_styles.dart';
import '../../core/services/device_config_service.dart';
import '../../core/services/tts_save_service.dart';
import '../../data/models/toothbrush.dart';
import '../../data/services/supabase_service.dart';

import '../widgets/app_banner.dart';
import '../widgets/app_state_view.dart';
import '../widgets/user_role_badge.dart';

class ToothbrushCardScreen extends StatefulWidget {
  const ToothbrushCardScreen({super.key});

  @override
  State<ToothbrushCardScreen> createState() => _ToothbrushCardScreenState();
}

class _ToothbrushCardScreenState extends State<ToothbrushCardScreen> {
  bool _isLoading = true;
  bool _isUpdatingCount = false;
  String? _errorMessage;
  List<Toothbrush> _toothbrushes = [];
  List<Toothbrush> _allToothbrushes = [];
  int _brushCount = DeviceConfigService.defaultBrushCount;
  final FlutterTts _flutterTts = FlutterTts();
  String? _speakingBrushId;

  @override
  void initState() {
    super.initState();
    _initTts();
    _loadData();
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage(AppLocales.activeTtsCode);
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    _flutterTts.setCompletionHandler(() {
      if (mounted) setState(() => _speakingBrushId = null);
    });

    _flutterTts.setCancelHandler(() {
      if (mounted) setState(() => _speakingBrushId = null);
    });

    _flutterTts.setErrorHandler((msg) {
      if (mounted) setState(() => _speakingBrushId = null);
    });
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final deviceId = await DeviceConfigService.getDeviceId();
      final toothbrushes = await SupabaseService().getAllToothbrushes();
      final savedCount = await DeviceConfigService.getBrushCount(deviceId);
      final activeToothbrushes = toothbrushes.where((b) => b.isActive).toList();
      if (mounted) {
        setState(() {
          _allToothbrushes = toothbrushes;
          _toothbrushes = activeToothbrushes;
          _brushCount = toothbrushes.isNotEmpty
              ? toothbrushes.length.clamp(
                  DeviceConfigService.minBrushCount,
                  DeviceConfigService.maxBrushCount,
                )
              : savedCount;
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'toothbrush.load_error'.tr();
        });
      }
    }
  }

  Future<void> _handleBrushCountChange(int targetCount) async {
    if (_isUpdatingCount) return;
    final clamped = targetCount.clamp(
      DeviceConfigService.minBrushCount,
      DeviceConfigService.maxBrushCount,
    );
    if (clamped == _brushCount) return;

    if (clamped < _brushCount) {
      final toDelete = _allToothbrushes.where((b) {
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
              Expanded(child: Text('toothbrush.decrease_count_title'.tr())),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'toothbrush.decrease_count_message'.tr(args: ['$_brushCount', '$clamped']),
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
                  'toothbrush.irreversible_warning'.tr(),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('toothbrush.give_up'.tr()),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: AppButtonStyles.destructive(ctx),
              child: Text('toothbrush.delete_permanently'.tr()),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _isUpdatingCount = true);
    try {
      final deviceId = await DeviceConfigService.getDeviceId();
      await SupabaseService().updateDeviceBrushCount(
        deviceId: deviceId,
        newCount: clamped,
      );
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('toothbrush.count_updated'.tr(args: ['$clamped'])),
            backgroundColor: AppColors.greenSuccess,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'toothbrush.count_update_error'.tr(args: [e.toString().replaceFirst('Exception: ', '')]),
            ),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdatingCount = false);
      }
    }
  }

  Widget _buildBrushCountBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'device.brush_count'.tr(),
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                ),
                Text(
                  'toothbrush.count_range_hint'.tr(),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.secondaryTextDark
                        : AppColors.secondaryTextLight,
                  ),
                ),
              ],
            ),
          ),
          if (_isUpdatingCount)
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: _brushCount > DeviceConfigService.minBrushCount
                      ? () => _handleBrushCountChange(_brushCount - 1)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                  color: AppColors.redMissed,
                  tooltip: 'toothbrush.decrease_tooltip'.tr(),
                  constraints:
                      const BoxConstraints(minWidth: 34, minHeight: 34),
                  padding: EdgeInsets.zero,
                ),
                Container(
                  constraints: const BoxConstraints(minWidth: 34),
                  alignment: Alignment.center,
                  child: Text(
                    '$_brushCount',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _brushCount < DeviceConfigService.maxBrushCount
                      ? () => _handleBrushCountChange(_brushCount + 1)
                      : null,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  color: AppColors.primary,
                  tooltip: 'toothbrush.increase_tooltip'.tr(),
                  constraints:
                      const BoxConstraints(minWidth: 34, minHeight: 34),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            AppBanner(title: 'toothbrush.title'.tr(), showBackButton: true),
            if (!_isLoading) _buildBrushCountBar(context),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null && _toothbrushes.isEmpty
                      ? AppStateView.error(
                          message: _errorMessage,
                          onRetry: _loadData,
                        )
                      : _toothbrushes.isEmpty
                          ? AppStateView.empty(
                              icon: Icons.cleaning_services_outlined,
                              title: 'toothbrush.empty_title'.tr(),
                              message: 'toothbrush.empty_message'.tr(),
                              actionLabel: 'home.refresh'.tr(),
                              onAction: _loadData,
                            )
                          : RefreshIndicator(
                              onRefresh: _loadData,
                              child: ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(16.0),
                                itemCount: _toothbrushes.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: 16),
                                itemBuilder: (context, index) {
                                  return _buildToothbrushCard(
                                    _toothbrushes[index],
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToothbrushCard(Toothbrush toothbrush) {
    final now = DateTime.now();
    // Use renewalDate as the effective start date if available, otherwise startDate
    final effectiveStartDate = toothbrush.renewalDate ?? toothbrush.startDate;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mutedTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    final usageDays = now.difference(effectiveStartDate).inDays;
    // Total days is the renewal period
    final totalDays = toothbrush.renewalPeriodDays;
    final progress = (totalDays > 0)
        ? (usageDays / totalDays).clamp(0.0, 1.0)
        : 0.0;
    final isSpeakingThis = _speakingBrushId == toothbrush.id;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${toothbrush.fircaId} - ${toothbrush.userName}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (UserRoles.normalize(toothbrush.role) != null) ...[
                      const SizedBox(height: 6),
                      UserRoleBadge(role: toothbrush.role),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      'toothbrush.start_date_label'.tr(args: [DateFormat('dd.MM.yyyy').format(effectiveStartDate)]),
                      style: TextStyle(
                        fontSize: 14,
                        color: mutedTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _showEditNameDialog(toothbrush),
                      style: AppButtonStyles.outlined(
                        context,
                        size: AppButtonSize.compact,
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 17),
                      label: Text('common.edit'.tr()),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                          locale: context.locale,
                          builder: (context, child) {
                            final isDark =
                                Theme.of(context).brightness == Brightness.dark;
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: isDark
                                    ? const ColorScheme.dark(
                                        primary: AppColors.primary,
                                        onPrimary: Colors.white,
                                        surface: AppColors.cardDark,
                                        onSurface: Colors.white,
                                      )
                                    : const ColorScheme.light(
                                        primary: AppColors.primary,
                                        onPrimary: Colors.white,
                                        surface: Colors.white,
                                        onSurface: Colors.black,
                                      ),
                                dialogBackgroundColor: isDark
                                    ? AppColors.backgroundDark
                                    : Colors.white,
                              ),
                              child: child!,
                            );
                          },
                        );

                        if (picked != null) {
                          try {
                            await SupabaseService().updateToothbrushRenewalDate(
                              toothbrush.id,
                              picked,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('toothbrush.renewal_updated'.tr()),
                                ),
                              );
                              _loadData(); // Refresh list
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('toothbrush.error_with_detail'.tr(args: ['$e']))),
                              );
                            }
                          }
                        }
                      },
                      style: AppButtonStyles.primary(
                        context,
                        size: AppButtonSize.compact,
                      ),
                      icon: const Icon(Icons.restart_alt_rounded, size: 17),
                      label: Text('brushing.reset'.tr()),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Theme.of(context).dividerColor,
              valueColor: AlwaysStoppedAnimation<Color>(
                progress > 0.9 ? AppColors.redMissed : AppColors.primary,
              ),
              minHeight: 10,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'toothbrush.percent_used'.tr(args: ['${(progress * 100).toInt()}']),
                style: TextStyle(
                  fontSize: 12,
                  color: mutedTextColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'toothbrush.remaining_days'.tr(args: ['${totalDays - usageDays}']),
                style: TextStyle(
                  fontSize: 12,
                  color: mutedTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // TTS, Save MP3 and Share Buttons
          Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isSpeakingThis
                      ? null
                      : () => _speakWelcome(toothbrush),
                  style: AppButtonStyles.primary(context, fullWidth: true),
                  icon: isSpeakingThis
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Icon(Icons.volume_up, size: 18),
                  label: Text(
                    isSpeakingThis
                        ? 'toothbrush.speaking'.tr()
                        : 'toothbrush.speak_welcome'.tr(),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _saveWelcomeAsMp3(toothbrush),
                        style: AppButtonStyles.filled(
                          context,
                          color: AppColors.tealAccent,
                        ),
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: Text(
                          'toothbrush.save_mp3'.tr(),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _shareWelcomeText(toothbrush.userName),
                        style: AppButtonStyles.outlined(context),
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: Text(
                          'common.share'.tr(),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _speakWelcome(Toothbrush toothbrush) async {
    await _flutterTts.stop();
    if (mounted) {
      setState(() => _speakingBrushId = toothbrush.id);
    }
    final text = 'toothbrush.welcome_phrase'.tr(args: [toothbrush.userName]);
    await _flutterTts.speak(text);
  }

  Future<void> _saveWelcomeAsMp3(Toothbrush toothbrush) async {
    final text = 'toothbrush.welcome_phrase'.tr(args: [toothbrush.userName]);
    final rawBrushName = toothbrush.fircaId.trim().isNotEmpty
        ? toothbrush.fircaId.trim()
        : toothbrush.userName.trim();
    final safeBrushName = rawBrushName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    try {
      final filePath = await TtsSaveService.saveTtsToMp3(
        text: text,
        fileName: '$safeBrushName.mp3',
        language: AppLocales.activeTtsCode,
        pitch: 1.0,
        speechRate: 0.5,
      );

      if (context.mounted) {
        if (filePath != null) {
          final fileName = filePath.split('/').last;
          showDialog(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.greenSuccess),
                  const SizedBox(width: 8),
                  Expanded(child: Text('toothbrush.mp3_saved_title'.tr())),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'toothbrush.file_name_label'.tr(args: [fileName]),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'toothbrush.file_path_label'.tr(args: [filePath]),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        style: AppButtonStyles.outlined(dialogContext),
                        icon: const Icon(Icons.close_rounded, size: 18),
                        label: Text('common.close'.tr()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          _shareMp3File(filePath);
                        },
                        style: AppButtonStyles.primary(dialogContext),
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: Text('common.share'.tr()),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('toothbrush.mp3_save_error'.tr()),
              backgroundColor: AppColors.redMissed,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('toothbrush.error_with_detail'.tr(args: ['$e'])),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    }
  }

  Future<void> _shareMp3File(String filePath) async {
    await Share.shareXFiles([
      XFile(filePath),
    ], subject: 'toothbrush.welcome_audio_subject'.tr());
  }

  Future<void> _shareWelcomeText(String userName) async {
    final text = 'toothbrush.welcome_share_text'.tr(args: [userName]);
    await Share.share(text, subject: 'toothbrush.welcome_share_subject'.tr());
  }

  Future<void> _showEditNameDialog(Toothbrush toothbrush) async {
    final TextEditingController controller = TextEditingController(
      text: toothbrush.userName,
    );
    String? selectedRole = UserRoles.normalize(toothbrush.role);

    return showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('toothbrush.edit_user_title'.tr()),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      labelText: 'toothbrush.username_label'.tr(),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'toothbrush.profile_role_label'.tr(),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  UserRoleSelector(
                    selectedRole: selectedRole,
                    onChanged: (val) {
                      setDialogState(() {
                        selectedRole = val;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('common.cancel'.tr()),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final newName = controller.text.trim();
                    if (newName.isNotEmpty) {
                      try {
                        await SupabaseService().updateToothbrushUserProfile(
                          id: toothbrush.id,
                          fircaId: toothbrush.fircaId,
                          newName: newName,
                          role: selectedRole,
                        );
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('toothbrush.user_updated'.tr()),
                            ),
                          );
                          _loadData();
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text('toothbrush.error_with_detail'.tr(args: ['$e']))));
                        }
                      }
                    }
                  },
                  child: Text('common.save'.tr()),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
