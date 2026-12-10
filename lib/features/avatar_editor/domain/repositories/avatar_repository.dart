import 'dart:io';
import '../entities/avatar_category.dart';
import '../entities/avatar_config.dart';
import '../entities/avatar_layer_item.dart';

abstract class AvatarRepository {
  List<AvatarLayerItem> getItemsByCategory(AvatarCategory category);
  Future<AvatarConfig?> loadSavedConfig({String? brushId});
  Future<void> saveConfigLocally(AvatarConfig config, {String? brushId});
  Future<void> saveConfigRemotely({
    required AvatarConfig config,
    required String toothbrushId,
    required String fircaId,
  });
  Future<String?> uploadAndAssignAvatar({
    required File pngFile,
    required String toothbrushId,
    required String fircaId,
  });
}
