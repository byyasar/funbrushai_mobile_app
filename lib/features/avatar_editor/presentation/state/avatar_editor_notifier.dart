import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/avatar_palettes.dart';
import '../../domain/entities/avatar_category.dart';
import '../../domain/entities/avatar_config.dart';
import '../../domain/entities/avatar_layer_item.dart';
import '../../domain/repositories/avatar_repository.dart';
import '../../domain/usecases/export_avatar_image_usecase.dart';
import '../../domain/usecases/randomize_avatar_usecase.dart';
import 'avatar_editor_state.dart';

class AvatarEditorNotifier extends ChangeNotifier {
  final AvatarRepository _repository;
  final RandomizeAvatarUseCase _randomizeUseCase;
  final ExportAvatarImageUseCase _exportUseCase;

  AvatarEditorState _state = const AvatarEditorState();
  AvatarEditorState get state => _state;

  AvatarEditorNotifier({
    required AvatarRepository repository,
    RandomizeAvatarUseCase? randomizeUseCase,
    ExportAvatarImageUseCase? exportUseCase,
  })  : _repository = repository,
        _randomizeUseCase = randomizeUseCase ?? RandomizeAvatarUseCase(repository),
        _exportUseCase = exportUseCase ?? ExportAvatarImageUseCase();

  Future<void> loadInitial({String? brushId}) async {
    final saved = await _repository.loadSavedConfig(brushId: brushId);
    _state = _state.copyWith(
      config: saved ?? const AvatarConfig(),
      undoStack: const [],
      redoStack: const [],
      clearError: true,
    );
    notifyListeners();
  }

  List<AvatarLayerItem> get activeItems =>
      _repository.getItemsByCategory(_state.activeCategory);

  List<Color> get activeColorPalette {
    switch (_state.activeCategory) {
      case AvatarCategory.face:
        return AvatarPalettes.skinTones;
      case AvatarCategory.hair:
        return AvatarPalettes.hairColors;
      case AvatarCategory.eyes:
        return AvatarPalettes.eyeColors;
      case AvatarCategory.clothing:
        return AvatarPalettes.clothingColors;
      case AvatarCategory.jersey:
        return const [];
      case AvatarCategory.accessory:
        return AvatarPalettes.accessoryColors;
      case AvatarCategory.background:
        return AvatarPalettes.backgroundColors;
      case AvatarCategory.mouth:
        return const [];
    }
  }

  Color? get activeSelectedColor {
    switch (_state.activeCategory) {
      case AvatarCategory.face:
        return _state.config.skinColor;
      case AvatarCategory.hair:
        return _state.config.hairColor;
      case AvatarCategory.eyes:
        return _state.config.eyeColor;
      case AvatarCategory.clothing:
        return _state.config.clothingColor;
      case AvatarCategory.jersey:
        return _state.config.jerseyPrimaryColor;
      case AvatarCategory.accessory:
        return _state.config.accessoryColor;
      case AvatarCategory.background:
        return _state.config.backgroundColor;
      case AvatarCategory.mouth:
        return null;
    }
  }

  String selectedItemIdFor(AvatarCategory category) {
    final c = _state.config;
    switch (category) {
      case AvatarCategory.face:
        return c.faceId;
      case AvatarCategory.hair:
        return c.hairId;
      case AvatarCategory.eyes:
        return c.eyesId;
      case AvatarCategory.mouth:
        return c.mouthId;
      case AvatarCategory.clothing:
        return c.clothingId;
      case AvatarCategory.jersey:
        return c.jerseyId;
      case AvatarCategory.accessory:
        return c.accessoryId;
      case AvatarCategory.background:
        return c.backgroundId;
    }
  }

  void selectCategory(AvatarCategory category) {
    if (_state.activeCategory == category) return;
    _state = _state.copyWith(activeCategory: category);
    notifyListeners();
  }

  void _pushConfig(AvatarConfig next) {
    if (next == _state.config) return;
    final nextUndo = [..._state.undoStack, _state.config];
    if (nextUndo.length > 30) {
      nextUndo.removeAt(0);
    }
    _state = _state.copyWith(
      config: next,
      undoStack: nextUndo,
      redoStack: const [],
      clearError: true,
    );
    notifyListeners();
  }

  void selectItem(AvatarLayerItem item) {
    final c = _state.config;
    switch (item.category) {
      case AvatarCategory.face:
        _pushConfig(c.copyWith(faceId: item.id));
        break;
      case AvatarCategory.hair:
        _pushConfig(c.copyWith(hairId: item.id));
        break;
      case AvatarCategory.eyes:
        _pushConfig(c.copyWith(eyesId: item.id));
        break;
      case AvatarCategory.mouth:
        _pushConfig(c.copyWith(mouthId: item.id));
        break;
      case AvatarCategory.clothing:
        // Kıyafet seçildiğinde forma otomatik kapanır ki seçilen kıyafet görünsün
        _pushConfig(c.copyWith(clothingId: item.id, jerseyId: 'jersey_none'));
        break;
      case AvatarCategory.jersey:
        _pushConfig(c.copyWith(jerseyId: item.id));
        break;
      case AvatarCategory.accessory:
        _pushConfig(c.copyWith(accessoryId: item.id));
        break;
      case AvatarCategory.background:
        _pushConfig(c.copyWith(backgroundId: item.id));
        break;
    }
  }

  void selectColor(Color color) {
    final c = _state.config;
    switch (_state.activeCategory) {
      case AvatarCategory.face:
        _pushConfig(c.copyWith(skinColor: color));
        break;
      case AvatarCategory.hair:
        _pushConfig(c.copyWith(hairColor: color));
        break;
      case AvatarCategory.eyes:
        _pushConfig(c.copyWith(eyeColor: color));
        break;
      case AvatarCategory.clothing:
        _pushConfig(c.copyWith(clothingColor: color, jerseyId: 'jersey_none'));
        break;
      case AvatarCategory.jersey:
        selectJerseyPrimaryColor(color);
        break;
      case AvatarCategory.accessory:
        _pushConfig(c.copyWith(accessoryColor: color));
        break;
      case AvatarCategory.background:
        _pushConfig(c.copyWith(backgroundColor: color));
        break;
      case AvatarCategory.mouth:
        break;
    }
  }

  void selectJerseyPrimaryColor(Color color) {
    final c = _state.config;
    _pushConfig(
      c.copyWith(
        jerseyId: c.hasJersey ? c.jerseyId : 'jersey_stripes_classic',
        jerseyPrimaryColor: color,
      ),
    );
  }

  void selectJerseySecondaryColor(Color color) {
    final c = _state.config;
    _pushConfig(
      c.copyWith(
        jerseyId: c.hasJersey ? c.jerseyId : 'jersey_stripes_classic',
        jerseySecondaryColor: color,
      ),
    );
  }

  void selectJerseyPreset(Color primary, Color secondary) {
    final c = _state.config;
    _pushConfig(
      c.copyWith(
        jerseyId: c.hasJersey ? c.jerseyId : 'jersey_stripes_classic',
        jerseyPrimaryColor: primary,
        jerseySecondaryColor: secondary,
      ),
    );
  }

  void swapJerseyColors() {
    final c = _state.config;
    _pushConfig(
      c.copyWith(
        jerseyId: c.hasJersey ? c.jerseyId : 'jersey_stripes_classic',
        jerseyPrimaryColor: c.jerseySecondaryColor,
        jerseySecondaryColor: c.jerseyPrimaryColor,
      ),
    );
  }

  void undo() {
    if (!_state.canUndo) return;
    final nextUndo = List<AvatarConfig>.from(_state.undoStack);
    final previous = nextUndo.removeLast();
    final nextRedo = [..._state.redoStack, _state.config];
    _state = _state.copyWith(
      config: previous,
      undoStack: nextUndo,
      redoStack: nextRedo,
    );
    notifyListeners();
  }

  void redo() {
    if (!_state.canRedo) return;
    final nextRedo = List<AvatarConfig>.from(_state.redoStack);
    final next = nextRedo.removeLast();
    final nextUndo = [..._state.undoStack, _state.config];
    _state = _state.copyWith(
      config: next,
      undoStack: nextUndo,
      redoStack: nextRedo,
    );
    notifyListeners();
  }

  void reset() {
    _pushConfig(const AvatarConfig());
  }

  void randomize() {
    _pushConfig(_randomizeUseCase());
  }

  /// Avatarı PNG olarak dışa aktarır, yerel taslağı kaydeder ve belirtilen
  /// kullanıcı profiline (Supabase Storage + DB) yükler.
  Future<String?> saveAvatar({
    required GlobalKey repaintBoundaryKey,
    required String toothbrushId,
    required String fircaId,
  }) async {
    _state = _state.copyWith(isSaving: true, clearError: true);
    notifyListeners();

    try {
      await _repository.saveConfigLocally(_state.config, brushId: fircaId);
      final file = await _exportUseCase(
        repaintBoundaryKey,
        filePrefix: 'avatar_$fircaId',
      );
      final url = await _repository.uploadAndAssignAvatar(
        pngFile: file,
        toothbrushId: toothbrushId,
        fircaId: fircaId,
      );
      await _repository.saveConfigRemotely(
        config: _state.config,
        toothbrushId: toothbrushId,
        fircaId: fircaId,
      );
      _state = _state.copyWith(isSaving: false);
      notifyListeners();
      return url;
    } catch (e) {
      _state = _state.copyWith(
        isSaving: false,
        errorMessage: 'avatar.save_error'.tr(args: [e.toString()]),
      );
      notifyListeners();
      return null;
    }
  }
}
