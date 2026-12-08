import 'dart:io';
import '../../../../data/services/supabase_service.dart';

/// Oluşturulan avatar PNG'sini Supabase Storage'a yükler ve profille ilişkilendirir.
class AvatarRemoteSource {
  final SupabaseService _supabaseService;

  AvatarRemoteSource({SupabaseService? supabaseService})
      : _supabaseService = supabaseService ?? SupabaseService();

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
