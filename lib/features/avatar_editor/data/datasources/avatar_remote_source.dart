import 'dart:io';
import '../../../../data/services/supabase_service.dart';
import '../models/avatar_config_model.dart';

/// Oluşturulan avatar PNG'sini ve düzenleyici konfigürasyonunu Supabase'e
/// yükler/çeker ve profille ilişkilendirir.
class AvatarRemoteSource {
  final SupabaseService _supabaseService;

  AvatarRemoteSource({SupabaseService? supabaseService})
      : _supabaseService = supabaseService ?? SupabaseService();

  Future<AvatarConfigModel?> loadConfig({required String brushId}) async {
    final json = await _supabaseService.getToothbrushAvatarConfig(brushId);
    if (json == null || json.isEmpty) return null;
    try {
      return AvatarConfigModel.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveConfig({
    required AvatarConfigModel model,
    required String toothbrushId,
    required String fircaId,
  }) async {
    await _supabaseService.saveToothbrushAvatarConfig(
      brushId: fircaId,
      avatarConfig: model.toJson(),
      id: toothbrushId,
    );
  }

  Future<String?> uploadAndAssignAvatar({
    required File pngFile,
    required String toothbrushId,
    required String fircaId,
  }) async {
    final imageUrl = await _supabaseService.uploadBrushAvatar(
      pngFile,
      fircaId,
    );
    if (imageUrl != null) {
      await _supabaseService.updateToothbrushAvatar(toothbrushId, imageUrl);
    }
    return imageUrl;
  }
}
