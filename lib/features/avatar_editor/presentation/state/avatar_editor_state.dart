import '../../domain/entities/avatar_category.dart';
import '../../domain/entities/avatar_config.dart';

class AvatarEditorState {
  final AvatarConfig config;
  final AvatarCategory activeCategory;
  final List<AvatarConfig> undoStack;
  final List<AvatarConfig> redoStack;
  final bool isSaving;
  final String? errorMessage;

  const AvatarEditorState({
    this.config = const AvatarConfig(),
    this.activeCategory = AvatarCategory.face,
    this.undoStack = const [],
    this.redoStack = const [],
    this.isSaving = false,
    this.errorMessage,
  });

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  AvatarEditorState copyWith({
    AvatarConfig? config,
    AvatarCategory? activeCategory,
    List<AvatarConfig>? undoStack,
    List<AvatarConfig>? redoStack,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AvatarEditorState(
      config: config ?? this.config,
      activeCategory: activeCategory ?? this.activeCategory,
      undoStack: undoStack ?? this.undoStack,
      redoStack: redoStack ?? this.redoStack,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
