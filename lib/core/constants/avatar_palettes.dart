import 'package:flutter/material.dart';

/// Ten, saç, göz, kıyafet ve arka plan için seçilebilir renk paletleri.
class AvatarPalettes {
  static const List<Color> skinTones = [
    Color(0xFFFFE5D4),
    Color(0xFFFBD5B8),
    Color(0xFFF5C6A5),
    Color(0xFFE8B088),
    Color(0xFFD2956C),
    Color(0xFFB5764E),
    Color(0xFF8D5524),
    Color(0xFF613919),
  ];

  static const List<Color> hairColors = [
    Color(0xFF1F2937), // Siyah
    Color(0xFF3F2A1D), // Koyu Kahve
    Color(0xFF6B4226), // Kestane
    Color(0xFFB47B38), // Kumral / Sarı
    Color(0xFFE0A94B), // Açık Sarı
    Color(0xFFF3E2B3), // Platin Sarı
    Color(0xFFB94A2C), // Kızıl
    Color(0xFF94A3B8), // Gri / Gümüş
    Color(0xFFCBD5E1), // Kır / Açık Gri
    Color(0xFFF1F5F9), // Beyaz
    Color(0xFF64748B), // Koyu Kır
    Color(0xFF7C3AED), // Mor (Eğlenceli)
    Color(0xFF0EA5E9), // Mavi (Eğlenceli)
    Color(0xFFEC4899), // Pembe (Eğlenceli)
  ];

  static const List<Color> eyeColors = [
    Color(0xFF1E293B), // Koyu
    Color(0xFF5C3A21), // Kahverengi
    Color(0xFF1D4ED8), // Mavi
    Color(0xFF0D9488), // Ela / Turkuaz
    Color(0xFF15803D), // Yeşil
    Color(0xFF7C3AED), // Mor
  ];

  static const List<Color> clothingColors = [
    Color(0xFF2563EB),
    Color(0xFF0D9488),
    Color(0xFF9333EA),
    Color(0xFFEC4899),
    Color(0xFFF97316),
    Color(0xFF16A34A),
    Color(0xFFEF4444),
    Color(0xFF334155),
  ];

  static const List<Color> backgroundColors = [
    Color(0xFFDBEAFE), // Açık Mavi
    Color(0xFFFCE7F3), // Pastel Pembe
    Color(0xFFEDE9FE), // Lavanta
    Color(0xFFD1FAE5), // Nane Yeşili
    Color(0xFFFFEDD5), // Şeftali
    Color(0xFFFEF3C7), // Açık Sarı
    Color(0xFFE0F2FE), // Gökyüzü
    Color(0xFFF1F5F9), // Yumuşak Gri
  ];

  static const List<Color> accessoryColors = [
    Color(0xFF334155),
    Color(0xFF2563EB),
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF10B981),
    Color(0xFF8B5CF6),
    Color(0xFF06B6D4),
    Color(0xFFF97316),
    Color(0xFFE2E8F0),
  ];

  /// Futbol forması için 12 canlı takım rengi.
  static const List<Color> jerseyColors = [
    Color(0xFFFACC15), // Sarı
    Color(0xFF1E3A8A), // Lacivert
    Color(0xFFDC2626), // Kırmızı
    Color(0xFF111827), // Siyah
    Color(0xFFF8FAFC), // Beyaz
    Color(0xFF881337), // Bordo
    Color(0xFF0EA5E9), // Açık Mavi
    Color(0xFF2563EB), // Kraliyet Mavisi
    Color(0xFF16A34A), // Yeşil
    Color(0xFFF97316), // Turuncu
    Color(0xFF7C3AED), // Mor
    Color(0xFF0D9488), // Turkuaz
  ];

  /// Tek dokunuşla seçilebilen 2 renkli futbol takımı kombinasyonları.
  static const List<({String name, Color primary, Color secondary})>
      jerseyPresets = [
    (
      name: 'avatar.jersey_presets.yellow_navy',
      primary: Color(0xFFFACC15),
      secondary: Color(0xFF1E3A8A),
    ),
    (
      name: 'avatar.jersey_presets.yellow_red',
      primary: Color(0xFFFACC15),
      secondary: Color(0xFFDC2626),
    ),
    (
      name: 'avatar.jersey_presets.black_white',
      primary: Color(0xFF111827),
      secondary: Color(0xFFF8FAFC),
    ),
    (
      name: 'avatar.jersey_presets.claret_blue',
      primary: Color(0xFF881337),
      secondary: Color(0xFF0EA5E9),
    ),
    (
      name: 'avatar.jersey_presets.red_white',
      primary: Color(0xFFDC2626),
      secondary: Color(0xFFF8FAFC),
    ),
    (
      name: 'avatar.jersey_presets.green_white',
      primary: Color(0xFF16A34A),
      secondary: Color(0xFFF8FAFC),
    ),
    (
      name: 'avatar.jersey_presets.blue_white',
      primary: Color(0xFF2563EB),
      secondary: Color(0xFFF8FAFC),
    ),
    (
      name: 'avatar.jersey_presets.orange_black',
      primary: Color(0xFFF97316),
      secondary: Color(0xFF111827),
    ),
    (
      name: 'avatar.jersey_presets.purple_white',
      primary: Color(0xFF7C3AED),
      secondary: Color(0xFFF8FAFC),
    ),
  ];

  static String colorToHex(Color color) {
    final argb = color.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  static Color hexToColor(String hex, {Color fallback = const Color(0xFF2563EB)}) {
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final parsed = int.tryParse('FF$clean', radix: 16);
      if (parsed != null) return Color(parsed);
    } else if (clean.length == 8) {
      final parsed = int.tryParse(clean, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return fallback;
  }
}
