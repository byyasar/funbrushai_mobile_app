import 'dart:io';
import 'dart:ui' as ui;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/device_config_service.dart';
import '../../core/theme/app_button_styles.dart';
import '../../core/providers/mascot_provider.dart';
import '../../core/utils/avatar_image_helper.dart';
import '../../data/models/toothbrush.dart';
import '../../data/services/supabase_service.dart';
import '../../features/avatar_editor/presentation/screens/avatar_editor_screen.dart';
import '../widgets/app_banner.dart';
import '../widgets/preset_avatar_picker.dart';
import '../widgets/user_role_badge.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final ImagePicker _picker = ImagePicker();
  final GlobalKey _cropKey = GlobalKey();
  final TransformationController _transformationController = TransformationController();

  List<Toothbrush> _toothbrushes = [];
  Toothbrush? _selectedBrush;
  BrushingTimerStyle _selectedTimerStyle = BrushingTimerStyle.digital;
  File? _imageFile;
  bool _isLoading = false;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _loadToothbrushes();
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  Future<void> _loadToothbrushes({String? keepBrushId}) async {
    setState(() => _isLoading = true);
    try {
      final currentSelectedId = keepBrushId ?? _selectedBrush?.id;
      final brushes = await _supabaseService.getAllToothbrushes();
      final activeBrushes = brushes.where((b) => b.isActive).toList();

      setState(() {
        _toothbrushes = activeBrushes;
        if (activeBrushes.isNotEmpty) {
          if (currentSelectedId != null) {
            _selectedBrush = activeBrushes.firstWhere(
              (b) => b.id == currentSelectedId,
              orElse: () => activeBrushes.first,
            );
          } else {
            _selectedBrush = activeBrushes.first;
          }
        } else {
          _selectedBrush = null;
        }
      });
      await _loadSelectedTimerStyle();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('settings.load_error'.tr(args: [e.toString()]))),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _updateSelectedUserRole(String? newRole) async {
    final current = _selectedBrush;
    if (current == null) return;

    final updatedBrush = current.copyWith(
      role: newRole,
      clearRole: newRole == null,
    );

    setState(() {
      _selectedBrush = updatedBrush;
      _toothbrushes = _toothbrushes
          .map((b) => b.id == updatedBrush.id ? updatedBrush : b)
          .toList();
    });

    await _supabaseService.updateToothbrushUserRole(
      id: updatedBrush.id,
      fircaId: updatedBrush.fircaId,
      role: newRole,
    );
    await _loadSelectedTimerStyle();

    if (mounted) {
      final roleLabel = UserRoles.labelOf(newRole);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            roleLabel.isNotEmpty
                ? 'settings.role_updated'.tr(args: [roleLabel])
                : 'settings.role_removed'.tr(),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _loadSelectedTimerStyle() async {
    final current = _selectedBrush;
    if (current == null) return;
    final deviceId = await DeviceConfigService.getDeviceId();
    final style = await DeviceConfigService.getBrushTimerStyle(
      deviceId,
      current.fircaId,
      role: current.role,
    );
    if (mounted && _selectedBrush?.id == current.id) {
      setState(() => _selectedTimerStyle = style);
    }
  }

  Future<void> _updateSelectedTimerStyle(BrushingTimerStyle style) async {
    final current = _selectedBrush;
    if (current == null || _selectedTimerStyle == style) return;

    setState(() => _selectedTimerStyle = style);
    final deviceId = await DeviceConfigService.getDeviceId();
    await DeviceConfigService.setBrushTimerStyle(
      deviceId,
      current.fircaId,
      style,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            style == BrushingTimerStyle.hourglass
                ? 'settings.timer_set_hourglass'.tr()
                : 'settings.timer_set_digital'.tr(),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _updateSelectedUserShowMascot(bool showMascot) async {
    final current = _selectedBrush;
    if (current == null) return;

    final updatedBrush = current.copyWith(showMascot: showMascot);

    setState(() {
      _selectedBrush = updatedBrush;
      _toothbrushes = _toothbrushes
          .map((b) => b.id == updatedBrush.id ? updatedBrush : b)
          .toList();
    });

    await _supabaseService.updateToothbrushShowMascot(
      id: updatedBrush.id,
      fircaId: updatedBrush.fircaId,
      showMascot: showMascot,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            showMascot
                ? 'settings.mascot_shown'.tr()
                : 'settings.mascot_hidden'.tr(),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _confirmResetSelectedUserLevel() async {
    final current = _selectedBrush;
    if (current == null) return;

    final displayName =
        current.userName.isNotEmpty ? current.userName : current.fircaId;
    final mascotProvider = context.read<MascotProvider>();
    final mascot = mascotProvider.getMascotForBrush(current.fircaId);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.restart_alt_rounded, color: AppColors.redMissed),
            const SizedBox(width: 8),
            Expanded(child: Text('settings.reset_level_title'.tr())),
          ],
        ),
        content: Text(
          'settings.reset_level_confirm'.tr(
            args: [displayName, '${mascot.level}', '${mascot.xp}'],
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
            child: Text('settings.reset_level_btn'.tr()),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await mascotProvider.resetLevel(brushId: current.fircaId);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('settings.reset_level_done'.tr(args: [displayName])),
          backgroundColor: AppColors.greenSuccess,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 90,
      );

      if (photo != null) {
        setState(() {
          _imageFile = File(photo.path);
          _transformationController.value = Matrix4.identity();
        });
      }
    } on PlatformException catch (e) {
      if (mounted) {
        if (e.code == 'camera_access_denied') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('settings.camera_permission_denied'.tr()),
              action: SnackBarAction(
                label: 'common.settings'.tr(),
                onPressed: () => openAppSettings(),
              ),
            ),
          );
        } else if (e.code == 'photo_access_denied') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('settings.gallery_permission_denied'.tr()),
              action: SnackBarAction(
                label: 'common.settings'.tr(),
                onPressed: () => openAppSettings(),
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'settings.photo_error'.tr(args: [e.message ?? e.code]),
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('settings.photo_pick_error'.tr(args: [e.toString()])),
          ),
        );
      }
    }
  }

  Future<void> _pickPresetAvatar() async {
    if (_selectedBrush == null) return;
    final selected = await showPresetAvatarPickerSheet(context);
    if (selected == null || !mounted) return;

    setState(() => _isUploading = true);
    final targetBrushId = _selectedBrush!.id;
    final fircaId = _selectedBrush!.fircaId;

    try {
      final pngBytes = await PresetAvatar.renderToPngBytes(selected, size: 512);
      final tempDir = await getTemporaryDirectory();
      final tempFile = File(
        '${tempDir.path}/preset_${selected.id}_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await tempFile.writeAsBytes(pngBytes, flush: true);

      final imageUrl = await _supabaseService.uploadBrushAvatar(
        tempFile,
        fircaId,
      );

      if (imageUrl != null) {
        await _supabaseService.updateToothbrushAvatar(
          targetBrushId,
          imageUrl,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'settings.preset_avatar_saved'.tr(args: [selected.label]),
                    ),
                  ),
                ],
              ),
              backgroundColor: AppColors.greenSuccess,
            ),
          );
          await _loadToothbrushes(keepBrushId: targetBrushId);
          setState(() {
            _imageFile = null;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'settings.preset_avatar_error'.tr(args: [e.toString()]),
            ),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  Future<void> _openAvatarEditor() async {
    if (_selectedBrush == null) return;
    final targetId = _selectedBrush!.id;
    final savedUrl = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => AvatarEditorScreen(targetBrush: _selectedBrush),
      ),
    );
    if (savedUrl != null && mounted) {
      await _loadToothbrushes(keepBrushId: targetId);
      setState(() {
        _imageFile = null;
      });
    }
  }

  void _showImageSourceActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 8),
            child: Wrap(
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Theme.of(sheetContext).dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.brush_rounded,
                    color: Color(0xFFEC4899),
                  ),
                  title: Text(
                    'settings.create_own_avatar'.tr(),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'settings.create_own_avatar_desc'.tr(),
                    style: const TextStyle(fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openAvatarEditor();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.face_retouching_natural_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    'settings.pick_preset_avatar'.tr(),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'settings.pick_preset_avatar_desc'.tr(),
                    style: const TextStyle(fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickPresetAvatar();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.photo_library_rounded),
                  title: Text('settings.gallery'.tr()),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickImage(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_camera_rounded),
                  title: Text('settings.camera'.tr()),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickImage(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _uploadAvatar() async {
    debugPrint('Starting avatar upload...');
    if (_selectedBrush == null) {
      debugPrint('Upload failed: No brush selected');
      return;
    }
    if (_imageFile == null) {
      debugPrint('Upload failed: No image file selected');
      return;
    }

    setState(() => _isUploading = true);
    final targetBrushId = _selectedBrush!.id;
    final fircaId = _selectedBrush!.fircaId;

    try {
      File fileToUpload = _imageFile!;

      // 1. Kılavuzdaki parmakla hizalanmış görüntüyü kırparak yakala
      try {
        final boundary = _cropKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
        if (boundary != null) {
          final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
          final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
          if (byteData != null) {
            final tempDir = await getTemporaryDirectory();
            final croppedFile = File('${tempDir.path}/cropped_avatar_${DateTime.now().millisecondsSinceEpoch}.png');
            await croppedFile.writeAsBytes(byteData.buffer.asUint8List());
            fileToUpload = croppedFile;
            debugPrint('Cropped image successfully created: ${croppedFile.path}');
          }
        }
      } catch (cropErr) {
        debugPrint('Could not capture cropped boundary, using original file: $cropErr');
      }

      debugPrint('Uploading file to Supabase Storage...');
      final imageUrl = await _supabaseService.uploadBrushAvatar(
        fileToUpload,
        fircaId,
      );
      debugPrint('Upload result URL: $imageUrl');

      if (imageUrl != null) {
        await _supabaseService.updateToothbrushAvatar(
          targetBrushId,
          imageUrl,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(child: Text('settings.avatar_saved'.tr())),
                ],
              ),
              backgroundColor: AppColors.greenSuccess,
            ),
          );
          // Aynı kullanıcı seçili kalacak şekilde yeniden yükle
          await _loadToothbrushes(keepBrushId: targetBrushId);
          setState(() {
            _imageFile = null;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = 'settings.avatar_upload_error'.tr();
        if (e.toString().contains('StorageApiError')) {
          errorMessage = 'settings.avatar_storage_error'.tr();
        } else {
          errorMessage = 'settings.error_prefix'.tr(args: [e.toString()]);
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(label: 'common.ok'.tr(), onPressed: () {}),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  Widget _buildAvatarCropper(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // Kılavuz Alanı
        Stack(
          alignment: Alignment.center,
          children: [
            // Gölge / Arka plan halkası
            Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),

            // Parmakla sürüklenebilen ve kırpılan alan
            RepaintBoundary(
              key: _cropKey,
              child: ClipOval(
                child: Container(
                  width: 200,
                  height: 200,
                  color: Colors.black,
                  child: InteractiveViewer(
                    transformationController: _transformationController,
                    clipBehavior: Clip.none,
                    boundaryMargin: const EdgeInsets.all(200),
                    minScale: 0.5,
                    maxScale: 4.0,
                    panEnabled: true,
                    scaleEnabled: true,
                    child: Image.file(
                      _imageFile!,
                      fit: BoxFit.cover,
                      width: 200,
                      height: 200,
                    ),
                  ),
                ),
              ),
            ),

            // Kılavuz Çerçevesi (Border & Kılavuz Çizgileri - Dokunmayı engellemez)
            IgnorePointer(
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary,
                    width: 3.5,
                  ),
                ),
                child: Stack(
                  children: [
                    // Hafif artı kılavuzu (merkezleme için)
                    Center(
                      child: Container(
                        width: 16,
                        height: 1.5,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                    Center(
                      child: Container(
                        width: 1.5,
                        height: 16,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Fotoğrafı Değiştirme Butonu (Küçük rozet)
            Positioned(
              bottom: 4,
              right: 4,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _showImageSourceActionSheet(context),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.refresh,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // İpucu Kartı
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[850] : Colors.blue.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.touch_app, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'settings.drag_to_align'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.grey[300] : AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 6),

        // Hizalamayı Sıfırla Butonu
        TextButton.icon(
          onPressed: () {
            _transformationController.value = Matrix4.identity();
          },
          icon: const Icon(Icons.center_focus_strong, size: 16),
          label: Text(
            'settings.reset_alignment'.tr(),
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildUserSelector(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_toothbrushes.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
          ),
        ),
        child: Center(
          child: Text(
            'settings.no_active_brushes'.tr(),
            style: const TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'settings.select_user'.tr(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'home.users_count'.tr(args: ['${_toothbrushes.length}']),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 88,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _toothbrushes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final brush = _toothbrushes[index];
              final isSelected = _selectedBrush?.id == brush.id;
              final displayName = brush.userName.isNotEmpty ? brush.userName : brush.fircaId;

              return InkWell(
                onTap: () {
                  if (_selectedBrush?.id != brush.id) {
                    setState(() {
                      _selectedBrush = brush;
                      _imageFile = null;
                    });
                    _loadSelectedTimerStyle();
                  }
                },
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.08)
                        : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : (isDark ? Colors.grey.shade800 : Colors.grey.shade300),
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.2),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? AppColors.primary : Colors.transparent,
                                width: 2,
                              ),
                              image: resolveAvatarImage(brush.avatar) != null
                                  ? DecorationImage(
                                      image: resolveAvatarImage(brush.avatar)!,
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                              color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                            ),
                            child: resolveAvatarImage(brush.avatar) == null
                                ? const Icon(Icons.person, color: Colors.grey, size: 24)
                                : null,
                          ),
                          if (UserRoles.normalize(brush.role) != null)
                            Positioned(
                              top: -2,
                              right: -2,
                              child: UserRoleBadge(
                                role: brush.role,
                                compact: true,
                                iconOnly: true,
                              ),
                            ),
                          if (isSelected)
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check,
                                  size: 10,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 64,
                        child: Text(
                          displayName,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected
                                ? AppColors.primary
                                : (isDark ? Colors.white : Colors.black87),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            AppBanner(
              title: 'settings.edit_profile_title'.tr(),
              showBackButton: true,
            ),
            Expanded(
              child: _isLoading && _toothbrushes.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildUserSelector(context),
                          const SizedBox(height: 12),
                          if (_selectedBrush != null) ...[
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_imageFile != null) ...[
                                    _buildAvatarCropper(context),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: _isUploading
                                                ? null
                                                : () {
                                                    setState(() {
                                                      _imageFile = null;
                                                    });
                                                  },
                                            style: AppButtonStyles.outlined(context),
                                            child: Text('common.cancel'.tr()),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          flex: 2,
                                          child: ElevatedButton(
                                            onPressed: _isUploading ? null : _uploadAvatar,
                                            style: AppButtonStyles.primary(context),
                                            child: _isUploading
                                                ? const SizedBox(
                                                    height: 20,
                                                    width: 20,
                                                    child: CircularProgressIndicator(
                                                      color: Colors.white,
                                                      strokeWidth: 2,
                                                    ),
                                                  )
                                                : Text('settings.save_avatar'.tr()),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ] else ...[
                                    // Kompakt yatay profil başlığı + avatar
                                    Row(
                                      children: [
                                        GestureDetector(
                                          onTap: () => _showImageSourceActionSheet(context),
                                          child: Stack(
                                            children: [
                                              Container(
                                                width: 82,
                                                height: 82,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                                                  border: Border.all(color: AppColors.primary, width: 2.5),
                                                  image: resolveAvatarImage(_selectedBrush!.avatar) != null
                                                      ? DecorationImage(
                                                          image: resolveAvatarImage(_selectedBrush!.avatar)!,
                                                          fit: BoxFit.cover,
                                                        )
                                                      : null,
                                                ),
                                                child: resolveAvatarImage(_selectedBrush!.avatar) == null
                                                    ? Icon(Icons.person, size: 42, color: Colors.grey.shade400)
                                                    : null,
                                              ),
                                              Positioned(
                                                bottom: 0,
                                                right: 0,
                                                child: Container(
                                                  padding: const EdgeInsets.all(6),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.primary,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(color: Colors.white, width: 2),
                                                  ),
                                                  child: const Icon(
                                                    Icons.camera_alt,
                                                    color: Colors.white,
                                                    size: 14,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      _selectedBrush!.userName.isNotEmpty
                                                          ? _selectedBrush!.userName
                                                          : _selectedBrush!.fircaId,
                                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                            fontWeight: FontWeight.bold,
                                                          ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  if (UserRoles.normalize(_selectedBrush!.role) != null) ...[
                                                    const SizedBox(width: 6),
                                                    UserRoleBadge(
                                                      role: _selectedBrush!.role,
                                                      compact: true,
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'settings.brush_id_label'.tr(
                                                  args: [_selectedBrush!.fircaId],
                                                ),
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              OutlinedButton.icon(
                                                onPressed: () => _showImageSourceActionSheet(context),
                                                icon: const Icon(Icons.photo_camera_rounded, size: 15),
                                                label: Text('settings.change_photo'.tr()),
                                                style: AppButtonStyles.outlined(
                                                  context,
                                                  size: AppButtonSize.compact,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  Divider(
                                    height: 22,
                                    color: isDark
                                        ? AppColors.borderDark.withValues(alpha: 0.45)
                                        : AppColors.borderLight,
                                  ),
                                  Text(
                                    'settings.profile_role'.tr(),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? AppColors.secondaryTextDark
                                          : AppColors.secondaryTextLight,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  UserRoleSelector(
                                    selectedRole: _selectedBrush!.role,
                                    onChanged: _updateSelectedUserRole,
                                  ),
                                  const SizedBox(height: 12),
                                  // Maskot ayarları (tek kompakt kutu)
                                  Builder(
                                    builder: (context) {
                                      final mascot = context
                                          .watch<MascotProvider>()
                                          .getMascotForBrush(
                                              _selectedBrush!.fircaId);
                                      return Material(
                                        color: isDark
                                            ? AppColors.inputFillDark
                                            : AppColors.inputFillLight,
                                        clipBehavior: Clip.antiAlias,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          side: BorderSide(
                                            color: isDark
                                                ? AppColors.borderDark
                                                    .withValues(alpha: 0.5)
                                                : AppColors.borderLight,
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            SwitchListTile(
                                              dense: true,
                                              visualDensity:
                                                  VisualDensity.compact,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 0,
                                              ),
                                              secondary: Icon(
                                                Icons.auto_awesome_rounded,
                                                color:
                                                    _selectedBrush!.showMascot
                                                        ? AppColors.primary
                                                        : (isDark
                                                            ? AppColors
                                                                .secondaryTextDark
                                                            : AppColors
                                                                .secondaryTextLight),
                                                size: 19,
                                              ),
                                              title: Text(
                                                'settings.show_mascot'.tr(),
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              subtitle: Text(
                                                'settings.show_mascot_desc'.tr(),
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: isDark
                                                      ? AppColors
                                                          .secondaryTextDark
                                                      : AppColors
                                                          .secondaryTextLight,
                                                ),
                                              ),
                                              value: _selectedBrush!.showMascot,
                                              onChanged:
                                                  _updateSelectedUserShowMascot,
                                            ),
                                            Divider(
                                              height: 1,
                                              indent: 12,
                                              endIndent: 12,
                                              color: isDark
                                                  ? AppColors.borderDark
                                                      .withValues(alpha: 0.5)
                                                  : AppColors.borderLight,
                                            ),
                                            ListTile(
                                              dense: true,
                                              visualDensity:
                                                  VisualDensity.compact,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 0,
                                              ),
                                              leading: const Icon(
                                                Icons.restart_alt_rounded,
                                                color: AppColors.redMissed,
                                                size: 19,
                                              ),
                                              title: Text(
                                                'settings.reset_level_title'.tr(),
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              subtitle: Text(
                                                'settings.level_xp'.tr(
                                                  args: [
                                                    '${mascot.level}',
                                                    '${mascot.xp}',
                                                  ],
                                                ),
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: isDark
                                                      ? AppColors
                                                          .secondaryTextDark
                                                      : AppColors
                                                          .secondaryTextLight,
                                                ),
                                              ),
                                              trailing: TextButton(
                                                onPressed:
                                                    _confirmResetSelectedUserLevel,
                                                style: AppButtonStyles.text(
                                                  context,
                                                  destructive: true,
                                                  compact: true,
                                                ),
                                                child: Text(
                                                  'settings.reset_level_btn'.tr(),
                                                ),
                                              ),
                                              onTap:
                                                  _confirmResetSelectedUserLevel,
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  // Fırçalama Sayacı Stili (Dijital Saat / 2 LED Kum Saati)
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? AppColors.inputFillDark
                                          : AppColors.inputFillLight,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isDark
                                            ? AppColors.borderDark
                                                .withValues(alpha: 0.5)
                                            : AppColors.borderLight,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              _selectedTimerStyle ==
                                                      BrushingTimerStyle
                                                          .hourglass
                                                  ? Icons
                                                      .hourglass_bottom_rounded
                                                  : Icons.timer_outlined,
                                              color: AppColors.primary,
                                              size: 18,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                'settings.timer_style_title'.tr(),
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'settings.timer_style_desc'.tr(),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: isDark
                                                ? AppColors.secondaryTextDark
                                                : AppColors.secondaryTextLight,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildTimerStyleOption(
                                                context: context,
                                                isDark: isDark,
                                                icon: Icons.timer_outlined,
                                                title: 'settings.timer_digital_title'.tr(),
                                                subtitle: 'settings.timer_digital_desc'.tr(),
                                                isSelected:
                                                    _selectedTimerStyle ==
                                                        BrushingTimerStyle
                                                            .digital,
                                                onTap: () =>
                                                    _updateSelectedTimerStyle(
                                                  BrushingTimerStyle.digital,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: _buildTimerStyleOption(
                                                context: context,
                                                isDark: isDark,
                                                icon: Icons
                                                    .hourglass_bottom_rounded,
                                                title: 'settings.timer_hourglass_title'.tr(),
                                                subtitle: 'settings.timer_hourglass_desc'.tr(),
                                                isSelected:
                                                    _selectedTimerStyle ==
                                                        BrushingTimerStyle
                                                            .hourglass,
                                                onTap: () =>
                                                    _updateSelectedTimerStyle(
                                                  BrushingTimerStyle.hourglass,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimerStyleOption({
    required BuildContext context,
    required bool isDark,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final accent = isSelected ? AppColors.primary : null;
    return Material(
      color: isSelected
          ? AppColors.primary.withValues(alpha: isDark ? 0.24 : 0.11)
          : (isDark ? AppColors.cardDark : Colors.white),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : (isDark
                      ? AppColors.borderDark.withValues(alpha: 0.5)
                      : AppColors.borderLight),
              width: isSelected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: accent ??
                    (isDark
                        ? AppColors.secondaryTextDark
                        : AppColors.secondaryTextLight),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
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
}
