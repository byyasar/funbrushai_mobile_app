import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/models/toothbrush.dart';
import '../../../../data/services/supabase_service.dart';
import '../../data/repositories/avatar_repository_impl.dart';
import '../state/avatar_editor_notifier.dart';
import '../widgets/asset_grid_panel.dart';
import '../widgets/avatar_preview_canvas.dart';
import '../widgets/category_tab_bar.dart';
import '../widgets/color_palette_bar.dart';
import '../widgets/editor_top_bar.dart';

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
        const SnackBar(
          content: Text('Kaydetmek için önce bir kullanıcı seçin.'),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${brush.userName} için avatar kaydedildi!'),
              ),
            ],
          ),
          backgroundColor: AppColors.greenSuccess,
        ),
      );
      Navigator.of(context).pop(savedUrl);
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

          return Scaffold(
            body: SafeArea(
              top: false,
              child: Column(
                children: [
                  EditorTopBar(
                    title: 'Avatar Oluştur',
                    subtitle: _selectedBrush != null
                        ? '${_selectedBrush!.userName} (${_selectedBrush!.fircaId})'
                        : null,
                    canUndo: state.canUndo,
                    canRedo: state.canRedo,
                    isSaving: state.isSaving,
                    onClose: () => Navigator.of(context).pop(),
                    onUndo: notifier.undo,
                    onRedo: notifier.redo,
                    onRandomize: notifier.randomize,
                    onReset: notifier.reset,
                    onSave: _handleSave,
                  ),
                  // Yan menüden açıldıysa kullanıcı seçici şerit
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
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                            )
                          : SizedBox(
                              height: 38,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _availableBrushes.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final b = _availableBrushes[index];
                                  final selected = _selectedBrush?.id == b.id;
                                  return ChoiceChip(
                                    label: Text(b.userName),
                                    selected: selected,
                                    selectedColor: AppColors.primary,
                                    labelStyle: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? Colors.white
                                          : Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.color,
                                    ),
                                    onSelected: (_) async {
                                      setState(() => _selectedBrush = b);
                                      await notifier.loadInitial(
                                        brushId: b.fircaId,
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                    ),

                  // Canlı Avatar Önizleme Alanı
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: AvatarPreviewCanvas(
                      config: state.config,
                      repaintBoundaryKey: _previewKey,
                      size: 190,
                    ),
                  ),

                  // Alt Düzenleyici Paneli
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                        border: Border(
                          top: BorderSide(
                            color: isDark
                                ? AppColors.borderDark.withValues(alpha: 0.45)
                                : AppColors.borderLight,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          CategoryTabBar(
                            activeCategory: state.activeCategory,
                            onCategorySelected: notifier.selectCategory,
                          ),
                          if (notifier.activeColorPalette.isNotEmpty) ...[
                            const SizedBox(height: 10),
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
          );
        },
      ),
    );
  }
}
