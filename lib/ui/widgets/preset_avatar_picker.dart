import 'dart:ui' as ui;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

enum PresetAvatarCategory { mother, father, girl, boy }

enum PresetHairStyle {
  wavyLong,
  bun,
  shortClassic,
  shortSidePart,
  pigtails,
  curlyBand,
  bobStar,
  messyBoy,
  capBoy,
  curlyBoy,
}

class PresetAvatar {
  final String id;
  final String label;
  final PresetAvatarCategory category;
  final Color bgColor;
  final Color skinColor;
  final Color hairColor;
  final Color shirtColor;
  final Color accentColor;
  final PresetHairStyle hairStyle;
  final bool hasGlasses;
  final bool hasBeard;
  final bool hasEarrings;
  final bool isChild;

  const PresetAvatar({
    required this.id,
    required this.label,
    required this.category,
    required this.bgColor,
    required this.skinColor,
    required this.hairColor,
    required this.shirtColor,
    required this.accentColor,
    required this.hairStyle,
    this.hasGlasses = false,
    this.hasBeard = false,
    this.hasEarrings = false,
    this.isChild = false,
  });

  static const List<PresetAvatar> all = [
    // 2 Anne
    PresetAvatar(
      id: 'anne_1',
      label: 'Anne 1',
      category: PresetAvatarCategory.mother,
      bgColor: Color(0xFFFCE7F3),
      skinColor: Color(0xFFFAD2B4),
      hairColor: Color(0xFF4A2C2A),
      shirtColor: Color(0xFF9333EA),
      accentColor: Color(0xFFF472B6),
      hairStyle: PresetHairStyle.wavyLong,
      hasEarrings: true,
    ),
    PresetAvatar(
      id: 'anne_2',
      label: 'Anne 2',
      category: PresetAvatarCategory.mother,
      bgColor: Color(0xFFEDE9FE),
      skinColor: Color(0xFFF5C6A5),
      hairColor: Color(0xFF1F2937),
      shirtColor: Color(0xFF0D9488),
      accentColor: Color(0xFF7C3AED),
      hairStyle: PresetHairStyle.bun,
      hasGlasses: true,
      hasEarrings: true,
    ),
    // 2 Baba
    PresetAvatar(
      id: 'baba_1',
      label: 'Baba 1',
      category: PresetAvatarCategory.father,
      bgColor: Color(0xFFDBEAFE),
      skinColor: Color(0xFFF2C29B),
      hairColor: Color(0xFF27272A),
      shirtColor: Color(0xFF1D4ED8),
      accentColor: Color(0xFF60A5FA),
      hairStyle: PresetHairStyle.shortClassic,
      hasBeard: true,
    ),
    PresetAvatar(
      id: 'baba_2',
      label: 'Baba 2',
      category: PresetAvatarCategory.father,
      bgColor: Color(0xFFD1FAE5),
      skinColor: Color(0xFFF8D0B0),
      hairColor: Color(0xFF5C3A21),
      shirtColor: Color(0xFF0F766E),
      accentColor: Color(0xFF34D399),
      hairStyle: PresetHairStyle.shortSidePart,
      hasGlasses: true,
      hasBeard: true,
    ),
    // 3 Kız Çocuk
    PresetAvatar(
      id: 'kiz_1',
      label: 'Kız Çocuk 1',
      category: PresetAvatarCategory.girl,
      bgColor: Color(0xFFFFEDD5),
      skinColor: Color(0xFFFBD5B8),
      hairColor: Color(0xFF5A3825),
      shirtColor: Color(0xFFEC4899),
      accentColor: Color(0xFFF43F5E),
      hairStyle: PresetHairStyle.pigtails,
      isChild: true,
    ),
    PresetAvatar(
      id: 'kiz_2',
      label: 'Kız Çocuk 2',
      category: PresetAvatarCategory.girl,
      bgColor: Color(0xFFFEF3C7),
      skinColor: Color(0xFFF3C39E),
      hairColor: Color(0xFF3B2314),
      shirtColor: Color(0xFF8B5CF6),
      accentColor: Color(0xFFF59E0B),
      hairStyle: PresetHairStyle.curlyBand,
      isChild: true,
    ),
    PresetAvatar(
      id: 'kiz_3',
      label: 'Kız Çocuk 3',
      category: PresetAvatarCategory.girl,
      bgColor: Color(0xFFE0F2FE),
      skinColor: Color(0xFFFCE0C8),
      hairColor: Color(0xFFB47B38),
      shirtColor: Color(0xFF06B6D4),
      accentColor: Color(0xFFFBBF24),
      hairStyle: PresetHairStyle.bobStar,
      isChild: true,
    ),
    // 3 Erkek Çocuk
    PresetAvatar(
      id: 'erkek_1',
      label: 'Erkek Çocuk 1',
      category: PresetAvatarCategory.boy,
      bgColor: Color(0xFFE0E7FF),
      skinColor: Color(0xFFF9CFAF),
      hairColor: Color(0xFF3F2A1D),
      shirtColor: Color(0xFF2563EB),
      accentColor: Color(0xFF38BDF8),
      hairStyle: PresetHairStyle.messyBoy,
      isChild: true,
    ),
    PresetAvatar(
      id: 'erkek_2',
      label: 'Erkek Çocuk 2',
      category: PresetAvatarCategory.boy,
      bgColor: Color(0xFFDCFCE7),
      skinColor: Color(0xFFF4C5A1),
      hairColor: Color(0xFF292524),
      shirtColor: Color(0xFFF97316),
      accentColor: Color(0xFFEF4444),
      hairStyle: PresetHairStyle.capBoy,
      isChild: true,
    ),
    PresetAvatar(
      id: 'erkek_3',
      label: 'Erkek Çocuk 3',
      category: PresetAvatarCategory.boy,
      bgColor: Color(0xFFFEF9C3),
      skinColor: Color(0xFFFAD4B6),
      hairColor: Color(0xFF27272A),
      shirtColor: Color(0xFF16A34A),
      accentColor: Color(0xFF0EA5E9),
      hairStyle: PresetHairStyle.curlyBoy,
      hasGlasses: true,
      isChild: true,
    ),
  ];

  /// Avatarı yüksek çözünürlüklü PNG baytlarına dönüştürür.
  static Future<Uint8List> renderToPngBytes(
    PresetAvatar avatar, {
    int size = 512,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final painter = PresetAvatarPainter(avatar: avatar);
    painter.paint(canvas, Size(size.toDouble(), size.toDouble()));
    final picture = recorder.endRecording();
    final image = await picture.toImage(size, size);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }
}

class PresetAvatarView extends StatelessWidget {
  final PresetAvatar avatar;
  final double size;

  const PresetAvatarView({
    super.key,
    required this.avatar,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: CustomPaint(
        size: Size(size, size),
        painter: PresetAvatarPainter(avatar: avatar),
      ),
    );
  }
}

class PresetAvatarPainter extends CustomPainter {
  final PresetAvatar avatar;

  const PresetAvatarPainter({required this.avatar});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // 1. Arka Plan
    final bgPaint = Paint()..color = avatar.bgColor;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // Hafif dairesel arka plan parıltısı
    final glowPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35);
    canvas.drawCircle(Offset(cx, cy * 0.85), w * 0.42, glowPaint);

    final hairPaint = Paint()..color = avatar.hairColor;
    final skinPaint = Paint()..color = avatar.skinColor;
    final shirtPaint = Paint()..color = avatar.shirtColor;
    final accentPaint = Paint()..color = avatar.accentColor;

    // 2. Arka Saç Katmanı (Uzun saç, at kuyruğu, kıvırcık)
    _drawBackHair(canvas, w, h, cx, cy, hairPaint, accentPaint);

    // 3. Omuzlar / Kıyafet
    final shoulderPath = Path()
      ..moveTo(w * 0.14, h * 1.02)
      ..quadraticBezierTo(w * 0.20, h * 0.72, cx, h * 0.72)
      ..quadraticBezierTo(w * 0.80, h * 0.72, w * 0.86, h * 1.02)
      ..close();
    canvas.drawPath(shoulderPath, shirtPaint);

    // Yaka detayı
    final collarPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.025
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, h * 0.72), width: w * 0.24, height: h * 0.12),
      0.15,
      2.84,
      false,
      collarPaint,
    );

    // 4. Boyun
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, h * 0.69), width: w * 0.16, height: h * 0.14),
        Radius.circular(w * 0.06),
      ),
      skinPaint,
    );

    // 5. Kulaklar
    final headRadius = avatar.isChild ? w * 0.23 : w * 0.24;
    final headCenterY = avatar.isChild ? h * 0.48 : h * 0.46;
    canvas.drawCircle(
      Offset(cx - headRadius * 0.96, headCenterY + h * 0.02),
      w * 0.048,
      skinPaint,
    );
    canvas.drawCircle(
      Offset(cx + headRadius * 0.96, headCenterY + h * 0.02),
      w * 0.048,
      skinPaint,
    );

    // Küpeler (Anne avatarları)
    if (avatar.hasEarrings) {
      final earringPaint = Paint()..color = const Color(0xFFFBBF24);
      canvas.drawCircle(
        Offset(cx - headRadius * 0.98, headCenterY + h * 0.068),
        w * 0.022,
        earringPaint,
      );
      canvas.drawCircle(
        Offset(cx + headRadius * 0.98, headCenterY + h * 0.068),
        w * 0.022,
        earringPaint,
      );
    }

    // 6. Kafa / Yüz
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, headCenterY),
        width: headRadius * 2.0,
        height: headRadius * 2.15,
      ),
      skinPaint,
    );

    // 7. Yanak Allığı
    final blushPaint = Paint()
      ..color = const Color(0xFFF472B6).withValues(alpha: avatar.isChild ? 0.34 : 0.22);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - headRadius * 0.56, headCenterY + headRadius * 0.26),
        width: w * 0.095,
        height: h * 0.055,
      ),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + headRadius * 0.56, headCenterY + headRadius * 0.26),
        width: w * 0.095,
        height: h * 0.055,
      ),
      blushPaint,
    );

    // 8. Sakal (Baba avatarları)
    if (avatar.hasBeard) {
      final beardPaint = Paint()
        ..color = avatar.hairColor.withValues(alpha: 0.78);
      final beardPath = Path()
        ..moveTo(cx - headRadius * 0.82, headCenterY + headRadius * 0.20)
        ..quadraticBezierTo(
          cx - headRadius * 0.78,
          headCenterY + headRadius * 1.12,
          cx,
          headCenterY + headRadius * 1.12,
        )
        ..quadraticBezierTo(
          cx + headRadius * 0.78,
          headCenterY + headRadius * 1.12,
          cx + headRadius * 0.82,
          headCenterY + headRadius * 0.20,
        )
        ..quadraticBezierTo(
          cx,
          headCenterY + headRadius * 0.58,
          cx - headRadius * 0.82,
          headCenterY + headRadius * 0.20,
        )
        ..close();
      canvas.drawPath(beardPath, beardPaint);
    }

    // 9. Gözler & Kaşlar
    final eyeY = headCenterY - headRadius * 0.06;
    final eyeOffsetX = headRadius * 0.40;
    final eyePaint = Paint()..color = const Color(0xFF1E293B);
    final eyeShinePaint = Paint()..color = Colors.white;

    canvas.drawCircle(Offset(cx - eyeOffsetX, eyeY), w * 0.032, eyePaint);
    canvas.drawCircle(Offset(cx + eyeOffsetX, eyeY), w * 0.032, eyePaint);
    canvas.drawCircle(
      Offset(cx - eyeOffsetX - w * 0.009, eyeY - w * 0.01),
      w * 0.011,
      eyeShinePaint,
    );
    canvas.drawCircle(
      Offset(cx + eyeOffsetX - w * 0.009, eyeY - w * 0.01),
      w * 0.011,
      eyeShinePaint,
    );

    final browPaint = Paint()
      ..color = avatar.hairColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx - eyeOffsetX, eyeY - h * 0.055),
        width: w * 0.11,
        height: h * 0.04,
      ),
      3.4,
      2.6,
      false,
      browPaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx + eyeOffsetX, eyeY - h * 0.055),
        width: w * 0.11,
        height: h * 0.04,
      ),
      3.4,
      2.6,
      false,
      browPaint,
    );

    // 10. Gözlük (Varsa)
    if (avatar.hasGlasses) {
      final glassStroke = Paint()
        ..color = const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.02;
      final glassFill = Paint()..color = Colors.white.withValues(alpha: 0.25);
      final leftLens = Rect.fromCenter(
        center: Offset(cx - eyeOffsetX, eyeY),
        width: w * 0.16,
        height: w * 0.13,
      );
      final rightLens = Rect.fromCenter(
        center: Offset(cx + eyeOffsetX, eyeY),
        width: w * 0.16,
        height: w * 0.13,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(leftLens, Radius.circular(w * 0.045)),
        glassFill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rightLens, Radius.circular(w * 0.045)),
        glassFill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(leftLens, Radius.circular(w * 0.045)),
        glassStroke,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rightLens, Radius.circular(w * 0.045)),
        glassStroke,
      );
      canvas.drawLine(
        Offset(leftLens.right, eyeY),
        Offset(rightLens.left, eyeY),
        glassStroke,
      );
    }

    // 11. Gülümseme (Bembeyaz parlayan dişlerle)
    final smileY = headCenterY + headRadius * 0.34;
    final smileRect = Rect.fromCenter(
      center: Offset(cx, smileY),
      width: headRadius * 0.72,
      height: headRadius * 0.42,
    );
    final mouthFill = Paint()..color = Colors.white;
    final mouthStroke = Paint()
      ..color = const Color(0xFF9F1239)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.018
      ..strokeCap = StrokeCap.round;

    final smilePath = Path()
      ..arcTo(smileRect, 0.1, 2.94, false)
      ..close();
    canvas.drawPath(smilePath, mouthFill);
    canvas.drawPath(smilePath, mouthStroke);

    // 12. Ön Saç / Şapka Katmanı
    _drawFrontHair(canvas, w, h, cx, headCenterY, headRadius, hairPaint, accentPaint);
  }

  void _drawBackHair(
    Canvas canvas,
    double w,
    double h,
    double cx,
    double cy,
    Paint hairPaint,
    Paint accentPaint,
  ) {
    switch (avatar.hairStyle) {
      case PresetHairStyle.wavyLong:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, h * 0.54), width: w * 0.62, height: h * 0.58),
            Radius.circular(w * 0.26),
          ),
          hairPaint,
        );
        break;
      case PresetHairStyle.bun:
        canvas.drawCircle(Offset(cx, h * 0.18), w * 0.13, hairPaint);
        canvas.drawCircle(Offset(cx, h * 0.26), w * 0.045, accentPaint);
        canvas.drawCircle(Offset(cx, h * 0.44), w * 0.28, hairPaint);
        break;
      case PresetHairStyle.pigtails:
        canvas.drawCircle(Offset(cx - w * 0.29, h * 0.48), w * 0.12, hairPaint);
        canvas.drawCircle(Offset(cx + w * 0.29, h * 0.48), w * 0.12, hairPaint);
        canvas.drawCircle(Offset(cx - w * 0.23, h * 0.42), w * 0.04, accentPaint);
        canvas.drawCircle(Offset(cx + w * 0.23, h * 0.42), w * 0.04, accentPaint);
        break;
      case PresetHairStyle.curlyBand:
        for (final dx in [-0.26, -0.22, 0.22, 0.26]) {
          canvas.drawCircle(Offset(cx + w * dx, h * 0.50), w * 0.11, hairPaint);
        }
        canvas.drawCircle(Offset(cx, h * 0.44), w * 0.28, hairPaint);
        break;
      case PresetHairStyle.bobStar:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, h * 0.49), width: w * 0.58, height: h * 0.42),
            Radius.circular(w * 0.24),
          ),
          hairPaint,
        );
        break;
      default:
        break;
    }
  }

  void _drawFrontHair(
    Canvas canvas,
    double w,
    double h,
    double cx,
    double headCenterY,
    double r,
    Paint hairPaint,
    Paint accentPaint,
  ) {
    switch (avatar.hairStyle) {
      case PresetHairStyle.wavyLong:
      case PresetHairStyle.bun:
      case PresetHairStyle.pigtails:
        final bangsPath = Path()
          ..moveTo(cx - r * 1.02, headCenterY - r * 0.18)
          ..quadraticBezierTo(cx - r * 0.95, headCenterY - r * 1.18, cx, headCenterY - r * 1.12)
          ..quadraticBezierTo(cx + r * 0.95, headCenterY - r * 1.18, cx + r * 1.02, headCenterY - r * 0.18)
          ..quadraticBezierTo(cx + r * 0.38, headCenterY - r * 0.58, cx, headCenterY - r * 0.72)
          ..quadraticBezierTo(cx - r * 0.38, headCenterY - r * 0.58, cx - r * 1.02, headCenterY - r * 0.18)
          ..close();
        canvas.drawPath(bangsPath, hairPaint);
        break;

      case PresetHairStyle.curlyBand:
        for (final offset in [
          Offset(-0.75, -0.65),
          Offset(-0.40, -0.95),
          Offset(0.0, -1.05),
          Offset(0.40, -0.95),
          Offset(0.75, -0.65),
        ]) {
          canvas.drawCircle(
            Offset(cx + r * offset.dx, headCenterY + r * offset.dy),
            r * 0.36,
            hairPaint,
          );
        }
        // Renkli saç bandı
        final bandPaint = Paint()
          ..color = avatar.accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.045
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, headCenterY), width: r * 1.95, height: r * 1.95),
          3.65,
          2.1,
          false,
          bandPaint,
        );
        break;

      case PresetHairStyle.bobStar:
        final bobPath = Path()
          ..moveTo(cx - r * 1.04, headCenterY - r * 0.10)
          ..quadraticBezierTo(cx - r * 0.95, headCenterY - r * 1.18, cx, headCenterY - r * 1.14)
          ..quadraticBezierTo(cx + r * 0.95, headCenterY - r * 1.18, cx + r * 1.04, headCenterY - r * 0.10)
          ..lineTo(cx + r * 0.72, headCenterY - r * 0.52)
          ..lineTo(cx - r * 0.72, headCenterY - r * 0.52)
          ..close();
        canvas.drawPath(bobPath, hairPaint);
        // Küçük toka
        canvas.drawCircle(
          Offset(cx + r * 0.65, headCenterY - r * 0.62),
          w * 0.04,
          accentPaint,
        );
        break;

      case PresetHairStyle.shortClassic:
      case PresetHairStyle.shortSidePart:
        final shortPath = Path()
          ..moveTo(cx - r * 0.98, headCenterY - r * 0.25)
          ..quadraticBezierTo(cx - r * 0.98, headCenterY - r * 1.18, cx, headCenterY - r * 1.15)
          ..quadraticBezierTo(cx + r * 0.98, headCenterY - r * 1.18, cx + r * 0.98, headCenterY - r * 0.25)
          ..quadraticBezierTo(cx + r * 0.5, headCenterY - r * 0.72, cx - r * 0.15, headCenterY - r * 0.62)
          ..quadraticBezierTo(cx - r * 0.65, headCenterY - r * 0.72, cx - r * 0.98, headCenterY - r * 0.25)
          ..close();
        canvas.drawPath(shortPath, hairPaint);
        break;

      case PresetHairStyle.messyBoy:
        final messyPath = Path()
          ..moveTo(cx - r * 1.0, headCenterY - r * 0.22)
          ..quadraticBezierTo(cx - r * 1.0, headCenterY - r * 1.15, cx - r * 0.25, headCenterY - r * 1.20)
          ..lineTo(cx - r * 0.05, headCenterY - r * 1.32)
          ..lineTo(cx + r * 0.20, headCenterY - r * 1.18)
          ..quadraticBezierTo(cx + r * 1.0, headCenterY - r * 1.15, cx + r * 1.0, headCenterY - r * 0.22)
          ..quadraticBezierTo(cx + r * 0.45, headCenterY - r * 0.70, cx, headCenterY - r * 0.55)
          ..quadraticBezierTo(cx - r * 0.45, headCenterY - r * 0.72, cx - r * 1.0, headCenterY - r * 0.22)
          ..close();
        canvas.drawPath(messyPath, hairPaint);
        break;

      case PresetHairStyle.capBoy:
        // Spor şapka kubbesi
        final capPaint = Paint()..color = avatar.accentColor;
        final capRect = Rect.fromCenter(
          center: Offset(cx, headCenterY - r * 0.32),
          width: r * 2.08,
          height: r * 1.65,
        );
        canvas.drawArc(capRect, 3.14, 3.14, true, capPaint);
        // Şapka siperliği
        final brimPaint = Paint()..color = avatar.shirtColor;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx + r * 0.22, headCenterY - r * 0.42),
              width: r * 1.85,
              height: r * 0.28,
            ),
            Radius.circular(r * 0.14),
          ),
          brimPaint,
        );
        // Şapka ön rozeti
        canvas.drawCircle(
          Offset(cx, headCenterY - r * 0.76),
          r * 0.18,
          Paint()..color = Colors.white,
        );
        break;

      case PresetHairStyle.curlyBoy:
        for (final offset in [
          Offset(-0.78, -0.58),
          Offset(-0.45, -0.92),
          Offset(0.0, -1.02),
          Offset(0.45, -0.92),
          Offset(0.78, -0.58),
        ]) {
          canvas.drawCircle(
            Offset(cx + r * offset.dx, headCenterY + r * offset.dy),
            r * 0.34,
            hairPaint,
          );
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant PresetAvatarPainter oldDelegate) =>
      oldDelegate.avatar.id != avatar.id;
}

/// 10 hazır aile avatarını gösteren alt sayfa (BottomSheet).
Future<PresetAvatar?> showPresetAvatarPickerSheet(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final mutedColor =
      isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

  return showModalBottomSheet<PresetAvatar>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return Container(
        decoration: BoxDecoration(
          color: Theme.of(sheetContext).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Theme.of(sheetContext).dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Row(
                children: [
                  const Icon(
                    Icons.face_retouching_natural_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'avatar.preset_sheet_title'.tr(),
                          style: Theme.of(sheetContext)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'avatar.preset_sheet_subtitle'.tr(),
                          style: TextStyle(fontSize: 12, color: mutedColor),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: PresetAvatar.all.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.92,
                ),
                itemBuilder: (context, index) {
                  final avatar = PresetAvatar.all[index];
                  return Material(
                    color: isDark
                        ? AppColors.backgroundDark.withValues(alpha: 0.6)
                        : AppColors.inputFillLight,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.of(sheetContext).pop(avatar),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.primary.withValues(alpha: 0.35),
                                  width: 1.5,
                                ),
                              ),
                              child: PresetAvatarView(avatar: avatar, size: 62),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'avatar.presets.${avatar.id}'.tr(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      );
    },
  );
}
