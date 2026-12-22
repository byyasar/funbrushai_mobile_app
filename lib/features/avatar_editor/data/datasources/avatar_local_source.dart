import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/avatar_category.dart';
import '../../domain/entities/avatar_layer_item.dart';
import '../models/avatar_config_model.dart';

/// Yerel avatar varlık kataloğu ve `SharedPreferences` tabanlı taslak deposu.
class AvatarLocalSource {
  static const String _prefsPrefix = 'funbrush_custom_avatar_config_v1';

  String _keyFor(String? brushId) {
    if (brushId == null || brushId.trim().isEmpty) return _prefsPrefix;
    return '${_prefsPrefix}_${brushId.trim()}';
  }

  Future<AvatarConfigModel?> loadConfig({String? brushId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyFor(brushId));
      if (raw == null || raw.isEmpty) return null;
      return AvatarConfigModel.fromJsonString(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveConfig(AvatarConfigModel model, {String? brushId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFor(brushId), model.toJsonString());
  }

  List<AvatarLayerItem> getCatalogByCategory(AvatarCategory category) {
    switch (category) {
      case AvatarCategory.face:
        return [
          AvatarLayerItem(
            id: 'face_oval',
            label: 'avatar.parts.face_oval'.tr(),
            category: AvatarCategory.face,
            assetPath: 'vector://face/oval',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_round',
            label: 'avatar.parts.face_round'.tr(),
            category: AvatarCategory.face,
            assetPath: 'vector://face/round',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_square',
            label: 'avatar.parts.face_square'.tr(),
            category: AvatarCategory.face,
            assetPath: 'vector://face/square',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_child',
            label: 'avatar.parts.face_child'.tr(),
            category: AvatarCategory.face,
            assetPath: 'vector://face/child',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_chubby',
            label: 'avatar.parts.face_chubby'.tr(),
            category: AvatarCategory.face,
            assetPath: 'vector://face/chubby',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_heart',
            label: 'avatar.parts.face_heart'.tr(),
            category: AvatarCategory.face,
            assetPath: 'vector://face/heart',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_long',
            label: 'avatar.parts.face_long'.tr(),
            category: AvatarCategory.face,
            assetPath: 'vector://face/long',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_freckles',
            label: 'avatar.parts.face_freckles'.tr(),
            category: AvatarCategory.face,
            assetPath: 'vector://face/freckles',
            zIndex: 20,
          ),
        ];

      case AvatarCategory.hair:
        return [
          AvatarLayerItem(
            id: 'hair_short',
            label: 'avatar.parts.hair_short'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/short',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_wavy',
            label: 'avatar.parts.hair_wavy'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/wavy',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_bun',
            label: 'avatar.parts.hair_bun'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/bun',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_pigtails',
            label: 'avatar.parts.hair_pigtails'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/pigtails',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_curly',
            label: 'avatar.parts.hair_curly'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/curly',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_bob',
            label: 'avatar.parts.hair_bob'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/bob',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_spiky',
            label: 'avatar.parts.hair_spiky'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/spiky',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_ponytail',
            label: 'avatar.parts.hair_ponytail'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/ponytail',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_braids',
            label: 'avatar.parts.hair_braids'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/braids',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_double_bun',
            label: 'avatar.parts.hair_double_bun'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/double_bun',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_bangs',
            label: 'avatar.parts.hair_bangs'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/bangs',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_afro',
            label: 'avatar.parts.hair_afro'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/afro',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_side_part',
            label: 'avatar.parts.hair_side_part'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/side_part',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_mohawk',
            label: 'avatar.parts.hair_mohawk'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/mohawk',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_buzz',
            label: 'avatar.parts.hair_buzz'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/buzz',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_pompadour',
            label: 'avatar.parts.hair_pompadour'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/pompadour',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_hijab',
            label: 'avatar.parts.hair_hijab'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/hijab',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_receding',
            label: 'avatar.parts.hair_receding'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/receding',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_elder_bun',
            label: 'avatar.parts.hair_elder_bun'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/elder_bun',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_elder_wave',
            label: 'avatar.parts.hair_elder_wave'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/elder_wave',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_elder_combed',
            label: 'avatar.parts.hair_elder_combed'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/elder_combed',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_elder_fluffy',
            label: 'avatar.parts.hair_elder_fluffy'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/elder_fluffy',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_long_straight',
            label: 'avatar.parts.hair_long_straight'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/long_straight',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_shoulder_wave',
            label: 'avatar.parts.hair_shoulder_wave'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/shoulder_wave',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_side_bun',
            label: 'avatar.parts.hair_side_bun'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/side_bun',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_low_ponytail',
            label: 'avatar.parts.hair_low_ponytail'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/low_ponytail',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_short_curly',
            label: 'avatar.parts.hair_short_curly'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/short_curly',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_curtain',
            label: 'avatar.parts.hair_curtain'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/curtain',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_quiff',
            label: 'avatar.parts.hair_quiff'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/quiff',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_neat_side',
            label: 'avatar.parts.hair_neat_side'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/neat_side',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_m_line',
            label: 'avatar.parts.hair_m_line'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/m_line',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_island_tuft',
            label: 'avatar.parts.hair_island_tuft'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/island_tuft',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_swept_spiky',
            label: 'avatar.parts.hair_swept_spiky'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/swept_spiky',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_side_fringe',
            label: 'avatar.parts.hair_side_fringe'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/side_fringe',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_faux_hawk',
            label: 'avatar.parts.hair_faux_hawk'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/faux_hawk',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_caesar',
            label: 'avatar.parts.hair_caesar'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/caesar',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_slick_back',
            label: 'avatar.parts.hair_slick_back'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/slick_back',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_wavy_crop',
            label: 'avatar.parts.hair_wavy_crop'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/wavy_crop',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_spiky_fringe',
            label: 'avatar.parts.hair_spiky_fringe'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/spiky_fringe',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_shaggy',
            label: 'avatar.parts.hair_shaggy'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/shaggy',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_messy_fringe',
            label: 'avatar.parts.hair_messy_fringe'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/messy_fringe',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_pixie',
            label: 'avatar.parts.hair_pixie'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/pixie',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_asym_bob',
            label: 'avatar.parts.hair_asym_bob'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/asym_bob',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_wavy_bob',
            label: 'avatar.parts.hair_wavy_bob'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/wavy_bob',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_wispy_bob',
            label: 'avatar.parts.hair_wispy_bob'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/wispy_bob',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_long_side_wave',
            label: 'avatar.parts.hair_long_side_wave'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/long_side_wave',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_layered_medium',
            label: 'avatar.parts.hair_layered_medium'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/layered_medium',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_sleek_long',
            label: 'avatar.parts.hair_sleek_long'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/sleek_long',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_side_swept_wave',
            label: 'avatar.parts.hair_side_swept_wave'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/side_swept_wave',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_long_curls',
            label: 'avatar.parts.hair_long_curls'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/long_curls',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_pulled_back_long',
            label: 'avatar.parts.hair_pulled_back_long'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/pulled_back_long',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_long_straight_bangs',
            label: 'avatar.parts.hair_long_straight_bangs'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/long_straight_bangs',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_none',
            label: 'avatar.parts.hair_none'.tr(),
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/none',
            zIndex: 40,
          ),
        ];

      case AvatarCategory.eyes:
        return [
          AvatarLayerItem(
            id: 'eyes_normal',
            label: 'avatar.parts.eyes_normal'.tr(),
            category: AvatarCategory.eyes,
            assetPath: 'vector://eyes/normal',
            zIndex: 30,
          ),
          AvatarLayerItem(
            id: 'eyes_happy',
            label: 'avatar.parts.eyes_happy'.tr(),
            category: AvatarCategory.eyes,
            assetPath: 'vector://eyes/happy',
            zIndex: 30,
          ),
          AvatarLayerItem(
            id: 'eyes_wink',
            label: 'avatar.parts.eyes_wink'.tr(),
            category: AvatarCategory.eyes,
            assetPath: 'vector://eyes/wink',
            zIndex: 30,
          ),
          AvatarLayerItem(
            id: 'eyes_lashes',
            label: 'avatar.parts.eyes_lashes'.tr(),
            category: AvatarCategory.eyes,
            assetPath: 'vector://eyes/lashes',
            zIndex: 30,
          ),
          AvatarLayerItem(
            id: 'eyes_star',
            label: 'avatar.parts.eyes_star'.tr(),
            category: AvatarCategory.eyes,
            assetPath: 'vector://eyes/star',
            zIndex: 30,
          ),
        ];

      case AvatarCategory.mouth:
        return [
          AvatarLayerItem(
            id: 'mouth_smile',
            label: 'avatar.parts.mouth_smile'.tr(),
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/smile',
            zIndex: 32,
          ),
          AvatarLayerItem(
            id: 'mouth_soft',
            label: 'avatar.parts.mouth_soft'.tr(),
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/soft',
            zIndex: 32,
          ),
          AvatarLayerItem(
            id: 'mouth_open',
            label: 'avatar.parts.mouth_open'.tr(),
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/open',
            zIndex: 32,
          ),
          AvatarLayerItem(
            id: 'mouth_beard',
            label: 'avatar.parts.mouth_beard'.tr(),
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/beard',
            zIndex: 32,
          ),
          AvatarLayerItem(
            id: 'mouth_mustache',
            label: 'avatar.parts.mouth_mustache'.tr(),
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/mustache',
            zIndex: 32,
          ),
          AvatarLayerItem(
            id: 'mouth_goatee',
            label: 'avatar.parts.mouth_goatee'.tr(),
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/goatee',
            zIndex: 32,
          ),
          AvatarLayerItem(
            id: 'mouth_surprised',
            label: 'avatar.parts.mouth_surprised'.tr(),
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/surprised',
            zIndex: 32,
          ),
        ];

      case AvatarCategory.clothing:
        return [
          AvatarLayerItem(
            id: 'cloth_tshirt',
            label: 'avatar.parts.cloth_tshirt'.tr(),
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/tshirt',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_collar',
            label: 'avatar.parts.cloth_collar'.tr(),
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/collar',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_hoodie',
            label: 'avatar.parts.cloth_hoodie'.tr(),
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/hoodie',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_striped',
            label: 'avatar.parts.cloth_striped'.tr(),
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/striped',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_suit',
            label: 'avatar.parts.cloth_suit'.tr(),
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/suit',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_overalls',
            label: 'avatar.parts.cloth_overalls'.tr(),
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/overalls',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_vneck',
            label: 'avatar.parts.cloth_vneck'.tr(),
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/vneck',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_scarf',
            label: 'avatar.parts.cloth_scarf'.tr(),
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/scarf',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_coat',
            label: 'avatar.parts.cloth_coat'.tr(),
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/coat',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_turtleneck',
            label: 'avatar.parts.cloth_turtleneck'.tr(),
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/turtleneck',
            zIndex: 15,
          ),
        ];

      case AvatarCategory.jersey:
        return [
          AvatarLayerItem(
            id: 'jersey_none',
            label: 'avatar.parts.jersey_none'.tr(),
            category: AvatarCategory.jersey,
            assetPath: 'vector://jersey/none',
            zIndex: 16,
          ),
          AvatarLayerItem(
            id: 'jersey_stripes_classic',
            label: 'avatar.parts.jersey_stripes_classic'.tr(),
            category: AvatarCategory.jersey,
            assetPath: 'vector://jersey/stripes_classic',
            zIndex: 16,
          ),
          AvatarLayerItem(
            id: 'jersey_stripes_thin',
            label: 'avatar.parts.jersey_stripes_thin'.tr(),
            category: AvatarCategory.jersey,
            assetPath: 'vector://jersey/stripes_thin',
            zIndex: 16,
          ),
          AvatarLayerItem(
            id: 'jersey_halves',
            label: 'avatar.parts.jersey_halves'.tr(),
            category: AvatarCategory.jersey,
            assetPath: 'vector://jersey/halves',
            zIndex: 16,
          ),
          AvatarLayerItem(
            id: 'jersey_center_band',
            label: 'avatar.parts.jersey_center_band'.tr(),
            category: AvatarCategory.jersey,
            assetPath: 'vector://jersey/center_band',
            zIndex: 16,
          ),
          AvatarLayerItem(
            id: 'jersey_double_stripe',
            label: 'avatar.parts.jersey_double_stripe'.tr(),
            category: AvatarCategory.jersey,
            assetPath: 'vector://jersey/double_stripe',
            zIndex: 16,
          ),
        ];

      case AvatarCategory.accessory:
        return [
          AvatarLayerItem(
            id: 'acc_none',
            label: 'avatar.parts.acc_none'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/none',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_glasses',
            label: 'avatar.parts.acc_glasses'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/glasses',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_sunglasses',
            label: 'avatar.parts.acc_sunglasses'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/sunglasses',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_cap',
            label: 'avatar.parts.acc_cap'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/cap',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_crown',
            label: 'avatar.parts.acc_crown'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/crown',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_earrings',
            label: 'avatar.parts.acc_earrings'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/earrings',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_bow',
            label: 'avatar.parts.acc_bow'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/bow',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_round_glasses',
            label: 'avatar.parts.acc_round_glasses'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/round_glasses',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_star_glasses',
            label: 'avatar.parts.acc_star_glasses'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/star_glasses',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_beanie',
            label: 'avatar.parts.acc_beanie'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/beanie',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_headphones',
            label: 'avatar.parts.acc_headphones'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/headphones',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_headband',
            label: 'avatar.parts.acc_headband'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/headband',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_cat_ears',
            label: 'avatar.parts.acc_cat_ears'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/cat_ears',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_tiara',
            label: 'avatar.parts.acc_tiara'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/tiara',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_bowtie',
            label: 'avatar.parts.acc_bowtie'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/bowtie',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_bandana',
            label: 'avatar.parts.acc_bandana'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/bandana',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_party_hat',
            label: 'avatar.parts.acc_party_hat'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/party_hat',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_stethoscope',
            label: 'avatar.parts.acc_stethoscope'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/stethoscope',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_grad_cap',
            label: 'avatar.parts.acc_grad_cap'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/grad_cap',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_chef_hat',
            label: 'avatar.parts.acc_chef_hat'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/chef_hat',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_fedora',
            label: 'avatar.parts.acc_fedora'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/fedora',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_officer_cap',
            label: 'avatar.parts.acc_officer_cap'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/officer_cap',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_turban',
            label: 'avatar.parts.acc_turban'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/turban',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_rect_glasses',
            label: 'avatar.parts.acc_rect_glasses'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/rect_glasses',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_cat_glasses',
            label: 'avatar.parts.acc_cat_glasses'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/cat_glasses',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_front_cap',
            label: 'avatar.parts.acc_front_cap'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/front_cap',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_necklace',
            label: 'avatar.parts.acc_necklace'.tr(),
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/necklace',
            zIndex: 50,
          ),
        ];

      case AvatarCategory.background:
        return [
          AvatarLayerItem(
            id: 'bg_solid',
            label: 'avatar.parts.bg_solid'.tr(),
            category: AvatarCategory.background,
            assetPath: 'vector://bg/solid',
            zIndex: 0,
          ),
          AvatarLayerItem(
            id: 'bg_radial',
            label: 'avatar.parts.bg_radial'.tr(),
            category: AvatarCategory.background,
            assetPath: 'vector://bg/radial',
            zIndex: 0,
          ),
          AvatarLayerItem(
            id: 'bg_dots',
            label: 'avatar.parts.bg_dots'.tr(),
            category: AvatarCategory.background,
            assetPath: 'vector://bg/dots',
            zIndex: 0,
          ),
          AvatarLayerItem(
            id: 'bg_stars',
            label: 'avatar.parts.bg_stars'.tr(),
            category: AvatarCategory.background,
            assetPath: 'vector://bg/stars',
            zIndex: 0,
          ),
        ];
    }
  }
}
