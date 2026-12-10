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
        return const [
          AvatarLayerItem(
            id: 'face_oval',
            label: 'Oval',
            category: AvatarCategory.face,
            assetPath: 'vector://face/oval',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_round',
            label: 'Yuvarlak',
            category: AvatarCategory.face,
            assetPath: 'vector://face/round',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_square',
            label: 'Köşeli',
            category: AvatarCategory.face,
            assetPath: 'vector://face/square',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_child',
            label: 'Çocuk Yüzü',
            category: AvatarCategory.face,
            assetPath: 'vector://face/child',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_chubby',
            label: 'Dolgun',
            category: AvatarCategory.face,
            assetPath: 'vector://face/chubby',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_heart',
            label: 'Kalp Yüz',
            category: AvatarCategory.face,
            assetPath: 'vector://face/heart',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_long',
            label: 'Uzun Yüz',
            category: AvatarCategory.face,
            assetPath: 'vector://face/long',
            zIndex: 20,
          ),
          AvatarLayerItem(
            id: 'face_freckles',
            label: 'Çilli',
            category: AvatarCategory.face,
            assetPath: 'vector://face/freckles',
            zIndex: 20,
          ),
        ];

      case AvatarCategory.hair:
        return const [
          AvatarLayerItem(
            id: 'hair_short',
            label: 'Kısa',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/short',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_wavy',
            label: 'Uzun Dalgalı',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/wavy',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_bun',
            label: 'Topuz',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/bun',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_pigtails',
            label: 'İki At Kuyruğu',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/pigtails',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_curly',
            label: 'Kıvırcık',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/curly',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_bob',
            label: 'Küt Saç',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/bob',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_spiky',
            label: 'Dağınık',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/spiky',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_ponytail',
            label: 'At Kuyruğu',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/ponytail',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_braids',
            label: 'Örgülü',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/braids',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_double_bun',
            label: 'Çift Topuz',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/double_bun',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_bangs',
            label: 'Kahküllü',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/bangs',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_afro',
            label: 'Afro',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/afro',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_side_part',
            label: 'Yan Ayrık',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/side_part',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_mohawk',
            label: 'Mohawk',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/mohawk',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_buzz',
            label: 'Kısa Kesim',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/buzz',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_pompadour',
            label: 'Kabartılı',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/pompadour',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_hijab',
            label: 'Başörtüsü',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/hijab',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_receding',
            label: 'Yan Saçlı',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/receding',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_elder_bun',
            label: 'Nine Topuzu',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/elder_bun',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_elder_wave',
            label: 'Kısa Dalgalı',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/elder_wave',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_elder_combed',
            label: 'Geri Taranmış',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/elder_combed',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_elder_fluffy',
            label: 'Kabarık Dede',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/elder_fluffy',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_long_straight',
            label: 'Uzun Düz',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/long_straight',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_shoulder_wave',
            label: 'Omuz Dalgalı',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/shoulder_wave',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_side_bun',
            label: 'Yan Topuz',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/side_bun',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_low_ponytail',
            label: 'Alçak Kuyruk',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/low_ponytail',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_short_curly',
            label: 'Kısa Kıvırcık',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/short_curly',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_curtain',
            label: 'Ortadan Ayrık',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/curtain',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_quiff',
            label: 'Fırça Kesim',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/quiff',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_neat_side',
            label: 'Modern Yan',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/neat_side',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_m_line',
            label: 'Açık Alın',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/m_line',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_island_tuft',
            label: 'Ön Tutamlı',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/island_tuft',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_swept_spiky',
            label: 'Yana Dikenli',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/swept_spiky',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_side_fringe',
            label: 'Yan Perçem',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/side_fringe',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_faux_hawk',
            label: 'Sivri Tepe',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/faux_hawk',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_caesar',
            label: 'Düz Kısa',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/caesar',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_slick_back',
            label: 'Geriye Dik',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/slick_back',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_wavy_crop',
            label: 'Dalgalı Kısa',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/wavy_crop',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_spiky_fringe',
            label: 'Sivri Kahkül',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/spiky_fringe',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_shaggy',
            label: 'Katlı Orta',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/shaggy',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_messy_fringe',
            label: 'Dağınık Kahkül',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/messy_fringe',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_pixie',
            label: 'Kısa Pixie',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/pixie',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_asym_bob',
            label: 'Katlı Bob',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/asym_bob',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_wavy_bob',
            label: 'Dalgalı Bob',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/wavy_bob',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_wispy_bob',
            label: 'Lüleli Bob',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/wispy_bob',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_long_side_wave',
            label: 'Yan Perçem Uzun',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/long_side_wave',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_layered_medium',
            label: 'Orta Katlı',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/layered_medium',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_sleek_long',
            label: 'Dolgun Uzun',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/sleek_long',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_side_swept_wave',
            label: 'Romantik Dalga',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/side_swept_wave',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_long_curls',
            label: 'Uzun Bukleli',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/long_curls',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_pulled_back_long',
            label: 'Açık Alın Uzun',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/pulled_back_long',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_long_straight_bangs',
            label: 'Düz Kahkül Uzun',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/long_straight_bangs',
            zIndex: 40,
          ),
          AvatarLayerItem(
            id: 'hair_none',
            label: 'Saçsız',
            category: AvatarCategory.hair,
            assetPath: 'vector://hair/none',
            zIndex: 40,
          ),
        ];

      case AvatarCategory.eyes:
        return const [
          AvatarLayerItem(
            id: 'eyes_normal',
            label: 'Klasik',
            category: AvatarCategory.eyes,
            assetPath: 'vector://eyes/normal',
            zIndex: 30,
          ),
          AvatarLayerItem(
            id: 'eyes_happy',
            label: 'Gülen',
            category: AvatarCategory.eyes,
            assetPath: 'vector://eyes/happy',
            zIndex: 30,
          ),
          AvatarLayerItem(
            id: 'eyes_wink',
            label: 'Göz Kırpan',
            category: AvatarCategory.eyes,
            assetPath: 'vector://eyes/wink',
            zIndex: 30,
          ),
          AvatarLayerItem(
            id: 'eyes_lashes',
            label: 'Kirpikli',
            category: AvatarCategory.eyes,
            assetPath: 'vector://eyes/lashes',
            zIndex: 30,
          ),
          AvatarLayerItem(
            id: 'eyes_star',
            label: 'Yıldızlı',
            category: AvatarCategory.eyes,
            assetPath: 'vector://eyes/star',
            zIndex: 30,
          ),
        ];

      case AvatarCategory.mouth:
        return const [
          AvatarLayerItem(
            id: 'mouth_smile',
            label: 'Parlak Gülüş',
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/smile',
            zIndex: 32,
          ),
          AvatarLayerItem(
            id: 'mouth_soft',
            label: 'Tebessüm',
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/soft',
            zIndex: 32,
          ),
          AvatarLayerItem(
            id: 'mouth_open',
            label: 'Neşeli',
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/open',
            zIndex: 32,
          ),
          AvatarLayerItem(
            id: 'mouth_beard',
            label: 'Sakallı Gülüş',
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/beard',
            zIndex: 32,
          ),
          AvatarLayerItem(
            id: 'mouth_mustache',
            label: 'Bıyıklı',
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/mustache',
            zIndex: 32,
          ),
          AvatarLayerItem(
            id: 'mouth_goatee',
            label: 'Keçi Sakal',
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/goatee',
            zIndex: 32,
          ),
          AvatarLayerItem(
            id: 'mouth_surprised',
            label: 'Şaşkın',
            category: AvatarCategory.mouth,
            assetPath: 'vector://mouth/surprised',
            zIndex: 32,
          ),
        ];

      case AvatarCategory.clothing:
        return const [
          AvatarLayerItem(
            id: 'cloth_tshirt',
            label: 'Tişört',
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/tshirt',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_collar',
            label: 'Gömlek',
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/collar',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_hoodie',
            label: 'Kapüşonlu',
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/hoodie',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_striped',
            label: 'Çizgili',
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/striped',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_suit',
            label: 'Takım Elbise',
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/suit',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_overalls',
            label: 'Tulum',
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/overalls',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_vneck',
            label: 'V Yaka',
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/vneck',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_scarf',
            label: 'Fularlı',
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/scarf',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_coat',
            label: 'Önlük',
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/coat',
            zIndex: 15,
          ),
          AvatarLayerItem(
            id: 'cloth_turtleneck',
            label: 'Balıkçı Yaka',
            category: AvatarCategory.clothing,
            assetPath: 'vector://clothing/turtleneck',
            zIndex: 15,
          ),
        ];

      case AvatarCategory.jersey:
        return const [
          AvatarLayerItem(
            id: 'jersey_none',
            label: 'Forma Yok',
            category: AvatarCategory.jersey,
            assetPath: 'vector://jersey/none',
            zIndex: 16,
          ),
          AvatarLayerItem(
            id: 'jersey_stripes_classic',
            label: 'Çubuklu',
            category: AvatarCategory.jersey,
            assetPath: 'vector://jersey/stripes_classic',
            zIndex: 16,
          ),
          AvatarLayerItem(
            id: 'jersey_stripes_thin',
            label: 'İnce Çubuklu',
            category: AvatarCategory.jersey,
            assetPath: 'vector://jersey/stripes_thin',
            zIndex: 16,
          ),
          AvatarLayerItem(
            id: 'jersey_halves',
            label: 'Parçalı',
            category: AvatarCategory.jersey,
            assetPath: 'vector://jersey/halves',
            zIndex: 16,
          ),
          AvatarLayerItem(
            id: 'jersey_center_band',
            label: 'Orta Şeritli',
            category: AvatarCategory.jersey,
            assetPath: 'vector://jersey/center_band',
            zIndex: 16,
          ),
          AvatarLayerItem(
            id: 'jersey_double_stripe',
            label: 'Çift Şeritli',
            category: AvatarCategory.jersey,
            assetPath: 'vector://jersey/double_stripe',
            zIndex: 16,
          ),
        ];

      case AvatarCategory.accessory:
        return const [
          AvatarLayerItem(
            id: 'acc_none',
            label: 'Yok',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/none',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_glasses',
            label: 'Gözlük',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/glasses',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_sunglasses',
            label: 'Güneş Gözlüğü',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/sunglasses',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_cap',
            label: 'Spor Şapka',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/cap',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_crown',
            label: 'Altın Taç',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/crown',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_earrings',
            label: 'Küpe',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/earrings',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_bow',
            label: 'Fiyonk',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/bow',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_round_glasses',
            label: 'Yuvarlak Gözlük',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/round_glasses',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_star_glasses',
            label: 'Yıldız Gözlük',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/star_glasses',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_beanie',
            label: 'Bere',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/beanie',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_headphones',
            label: 'Kulaklık',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/headphones',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_headband',
            label: 'Saç Bandı',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/headband',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_cat_ears',
            label: 'Kedi Kulağı',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/cat_ears',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_tiara',
            label: 'Prenses Tacı',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/tiara',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_bowtie',
            label: 'Papyon',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/bowtie',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_bandana',
            label: 'Bandana',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/bandana',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_party_hat',
            label: 'Parti Şapkası',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/party_hat',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_stethoscope',
            label: 'Stetoskop',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/stethoscope',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_grad_cap',
            label: 'Mezuniyet Kepi',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/grad_cap',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_chef_hat',
            label: 'Aşçı Şapkası',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/chef_hat',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_fedora',
            label: 'Klasik Şapka',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/fedora',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_officer_cap',
            label: 'Kaptan Şapkası',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/officer_cap',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_turban',
            label: 'Sarık / Türban',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/turban',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_rect_glasses',
            label: 'Klasik Gözlük',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/rect_glasses',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_cat_glasses',
            label: 'Kedi Gözlük',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/cat_glasses',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_front_cap',
            label: 'Önden Şapka',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/front_cap',
            zIndex: 50,
          ),
          AvatarLayerItem(
            id: 'acc_necklace',
            label: 'İnci Kolye',
            category: AvatarCategory.accessory,
            assetPath: 'vector://accessory/necklace',
            zIndex: 50,
          ),
        ];

      case AvatarCategory.background:
        return const [
          AvatarLayerItem(
            id: 'bg_solid',
            label: 'Düz Renk',
            category: AvatarCategory.background,
            assetPath: 'vector://bg/solid',
            zIndex: 0,
          ),
          AvatarLayerItem(
            id: 'bg_radial',
            label: 'Parıltılı',
            category: AvatarCategory.background,
            assetPath: 'vector://bg/radial',
            zIndex: 0,
          ),
          AvatarLayerItem(
            id: 'bg_dots',
            label: 'Puantiyeli',
            category: AvatarCategory.background,
            assetPath: 'vector://bg/dots',
            zIndex: 0,
          ),
          AvatarLayerItem(
            id: 'bg_stars',
            label: 'Yıldızlı',
            category: AvatarCategory.background,
            assetPath: 'vector://bg/stars',
            zIndex: 0,
          ),
        ];
    }
  }
}
