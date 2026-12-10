import 'dart:io';
import '../../domain/entities/avatar_category.dart';
import '../../domain/entities/avatar_config.dart';
import '../../domain/entities/avatar_layer_item.dart';
import '../../domain/repositories/avatar_repository.dart';
import '../datasources/avatar_local_source.dart';
import '../datasources/avatar_remote_source.dart';
import '../models/avatar_config_model.dart';

class AvatarRepositoryImpl implements AvatarRepository {
  final AvatarLocalSource _localSource;
  final AvatarRemoteSource _remoteSource;

  AvatarRepositoryImpl({
    AvatarLocalSource? localSource,
    AvatarRemoteSource? remoteSource,
  })  : _localSource = localSource ?? AvatarLocalSource(),
        _remoteSource = remoteSource ?? AvatarRemoteSource();

  @override
  List<AvatarLayerItem> getItemsByCategory(AvatarCategory category) {
    return _localSource.getCatalogByCategory(category);
  }

  @override
  Future<AvatarConfig?> loadSavedConfig({String? brushId}) async {
    if (brushId != null && brushId.trim().isNotEmpty) {
      final remote = await _remoteSource.loadConfig(brushId: brushId);
      if (remote != null) {
        await _localSource.saveConfig(remote, brushId: brushId);
        return remote;
      }
    }
    return _localSource.loadConfig(brushId: brushId);
  }

  @override
  Future<void> saveConfigLocally(AvatarConfig config, {String? brushId}) {
    return _localSource.saveConfig(
      AvatarConfigModel.fromEntity(config),
      brushId: brushId,
    );
  }

  @override
  Future<void> saveConfigRemotely({
    required AvatarConfig config,
    required String toothbrushId,
    required String fircaId,
  }) {
    return _remoteSource.saveConfig(
      model: AvatarConfigModel.fromEntity(config),
      toothbrushId: toothbrushId,
      fircaId: fircaId,
    );
  }

  @override
  Future<String?> uploadAndAssignAvatar({
    required File pngFile,
    required String toothbrushId,
    required String fircaId,
  }) {
    return _remoteSource.uploadAndAssignAvatar(
      pngFile: pngFile,
      toothbrushId: toothbrushId,
      fircaId: fircaId,
    );
  }
}
