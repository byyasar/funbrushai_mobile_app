import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/models/toothbrush.dart';
import '../../../../data/services/supabase_service.dart';
import '../../data/repositories/avatar_repository_impl.dart';
import '../../domain/entities/avatar_category.dart';
import '../state/avatar_editor_notifier.dart';
import '../widgets/asset_grid_panel.dart';
import '../widgets/avatar_preview_canvas.dart';
import '../widgets/category_tab_bar.dart';
import '../widgets/color_palette_bar.dart';
import '../widgets/editor_top_bar.dart';
import '../widgets/jersey_color_bar.dart';

class AvatarEditorScreen extends StatefulWidget {
  final Toothbrush? targetBrush;

  const AvatarEditorScreen({super.key, this.targetBrush});

  @override
  State<AvatarEditorScreen> createState() => _AvatarEditorScreenState();
}

class _AvatarEditorScreenState extends State<AvatarEditorScreen> {
  final GlobalKey _previewKey = GlobalKey();
  late final AvatarEditorNotifier _notifier;

  List<Toothbrush> _availableBrushes = [];
  Toothbrush? _selectedBrush;
  bool _loadingBrushes = false;
  String? _lastSavedUrl;

  @override
  void initState() {
    super.initState();
    _notifier = AvatarEditorNotifier(repository: AvatarRepositoryImpl());
    _selectedBrush = widget.targetBrush;

    if (_selectedBrush != null) {
      _notifier.loadInitial(brushId: _selectedBrush!.fircaId);
    } else {
      _loadAvailableBrushes();
    }
  }

  Future<void> _loadAvailableBrushes() async {
    setState(() => _loadingBrushes = true);
    try {
      final brushes = await SupabaseService().getAllToothbrushes();
      final active = brushes.where((b) => b.isActive).toList();
      if (mounted) {
        setState(() {
          _availableBrushes = active;
          if (active.isNotEmpty) {
            _selectedBrush = active.first;
          }
          _loadingBrushes = false;
        });
        if (_selectedBrush != null) {
          await _notifier.loadInitial(brushId: _selectedBrush!.fircaId);
        }
      }
    } catch (_) {
      if (mounted) setState(() => _loadingBrushes = false);
    }
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final brush = _selectedBrush;
    if (brush == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('avatar.select_user_first'.tr()),
          backgroundColor: AppColors.redMissed,
        ),
      );
      return;
    }

    final savedUrl = await _notifier.saveAvatar(
      repaintBoundaryKey: _previewKey,
      toothbrushId: brush.id,
      fircaId: brush.fircaId,
    );

    if (!mounted) return;

    if (savedUrl != null) {
      _lastSavedUrl = savedUrl;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text('avatar.saved_for_user'.tr(args: [brush.userName])),
              ),
            ],
          ),
          backgroundColor: AppColors.greenSuccess,
        ),
      );
    } else if (_notifier.state.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_notifier.state.errorMessage!),
          backgroundColor: AppColors.redMissed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AvatarEditorNotifier>.value(
      value: _notifier,
      child: Consumer<AvatarEditorNotifier>(
        builder: (context, notifier, _) {
          final state = notifier.state;
          final isDark = Theme.of(context).brightness == Brightness.dark;

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) {
                Navigator.of(context).pop(_lastSavedUrl);
              }
            },
            child: Scaffold(
              body: SafeArea(
                top: false,
                child: Column(
                  children: [
                    EditorTopBar(
                      title: 'avatar.create_title'.tr(),
                      subtitle: _selectedBrush != null
                          ? '${_selectedBrush!.userName} (${_selectedBrush!.fircaId})'
                          : null,
                      canUndo: state.canUndo,
                      canRedo: state.canRedo,
                      isSaving: state.isSaving,
                      onClose: () => Navigator.of(context).pop(_lastSavedUrl),
                      onUndo: notifier.undo,
                      onRedo: notifier.redo,
                      onRandomize: notifier.randomize,
                      onReset: notifier.reset,
                      onSave: _handleSave,
                    ),

                    // Stüdyo Önizleme Sahnesi (+ Yan menüden açıldıysa kullanıcı seçici)
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, -0.1),
                          radius: 0.95,
                          colors: isDark
                              ? [
                                  AppColors.primary.withValues(alpha: 0.16),
                                  AppColors.backgroundDark,
                                ]
                              : [
                                  AppColors.primaryLight.withValues(alpha: 0.14),
                                  AppColors.backgroundLight,
                                ],
                        ),
                      ),
                      child: Column(
                        children: [
                          if (widget.targetBrush == null &&
                              (_loadingBrushes || _availableBrushes.isNotEmpty))
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                              child: _loadingBrushes
                                  ? const SizedBox(
                                      height: 36,
                                      child: Center(
                                        child: SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      ),
                                    )
                                  : SizedBox(
                                      height: 36,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: _availableBrushes.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(width: 8),
                                        itemBuilder: (context, index) {
                                          final b = _availableBrushes[index];
                                          final selected =
                                              _selectedBrush?.id == b.id;
                                          return _buildUserChip(
                                            label: b.userName,
                                            selected: selected,
                                            isDark: isDark,
                                            onTap: () async {
                                              HapticFeedback.selectionClick();
                                              setState(
                                                  () => _selectedBrush = b);
                                              await notifier.loadInitial(
                                                brushId: b.fircaId,
                                              );
                                            },
                                          );
                                        },
                                      ),
                                    ),
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: AvatarPreviewCanvas(
                              config: state.config,
                              repaintBoundaryKey: _previewKey,
                              size: 186,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Alt Düzenleyici Paneli
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(28),
                          ),
                          border: Border(
                            top: BorderSide(
                              color: isDark
                                  ? AppColors.borderDark.withValues(alpha: 0.5)
                                  : AppColors.borderLight,
                            ),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(alpha: isDark ? 0.25 : 0.06),
                              blurRadius: 16,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const SizedBox(height: 8),
                            Container(
                              width: 38,
                              height: 4,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.16)
                                    : Colors.black.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(height: 10),
                            CategoryTabBar(
                              activeCategory: state.activeCategory,
                              onCategorySelected: notifier.selectCategory,
                            ),
                            if (state.activeCategory == AvatarCategory.jersey) ...[
                              const SizedBox(height: 8),
                              JerseyColorBar(
                                primaryColor: state.config.jerseyPrimaryColor,
                                secondaryColor:
                                    state.config.jerseySecondaryColor,
                                onPrimaryChanged:
                                    notifier.selectJerseyPrimaryColor,
                                onSecondaryChanged:
                                    notifier.selectJerseySecondaryColor,
                                onPresetSelected: notifier.selectJerseyPreset,
                                onSwapColors: notifier.swapJerseyColors,
                              ),
                            ] else if (notifier.activeColorPalette.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              ColorPaletteBar(
                                colors: notifier.activeColorPalette,
                                selectedColor: notifier.activeSelectedColor,
                                onColorSelected: notifier.selectColor,
                              ),
                            ],
                            const SizedBox(height: 4),
                            Expanded(
                              child: AssetGridPanel(
                                items: notifier.activeItems,
                                selectedItemId: notifier
                                    .selectedItemIdFor(state.activeCategory),
                                currentConfig: state.config,
                                onItemSelected: notifier.selectItem,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildUserChip({
    required String label,
    required bool selected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 170),
      decoration: BoxDecoration(
        gradient: selected
            ? const LinearGradient(
                colors: [AppColors.primary, Color(0xFF1AA3FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: selected
            ? null
            : (isDark ? AppColors.cardDark : Colors.white),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected
              ? Colors.white.withValues(alpha: 0.25)
              : (isDark
                  ? AppColors.borderDark.withValues(alpha: 0.5)
                  : AppColors.borderLight),
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.28),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? Icons.check_circle_rounded : Icons.person_outline_rounded,
                  size: 15,
                  color: selected
                      ? Colors.white
                      : (isDark
                          ? AppColors.secondaryTextDark
                          : AppColors.secondaryTextLight),
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected
                        ? Colors.white
                        : (isDark ? AppColors.textDark : AppColors.textLight),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
