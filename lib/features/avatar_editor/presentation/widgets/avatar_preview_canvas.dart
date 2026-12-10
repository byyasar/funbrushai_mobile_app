import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/avatar_config.dart';

/// `RepaintBoundary` + `Stack` + `InteractiveViewer` tabanlı canlı avatar tuvali.
class AvatarPreviewCanvas extends StatelessWidget {
  final AvatarConfig config;
  final GlobalKey repaintBoundaryKey;
  final double size;

  const AvatarPreviewCanvas({
    super.key,
    required this.config,
    required this.repaintBoundaryKey,
    this.size = 210,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: size + 20,
      height: size + 20,
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  AppColors.primaryLight.withValues(alpha: 0.75),
                  AppColors.primary,
                  AppColors.tealLight.withValues(alpha: 0.8),
                ]
              : [
                  AppColors.primary,
                  AppColors.primaryLight,
                  AppColors.tealLight,
                ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: isDark ? 0.36 : 0.24),
            blurRadius: 24,
            spreadRadius: -2,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: AppColors.tealLight.withValues(alpha: isDark ? 0.16 : 0.18),
            blurRadius: 14,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark ? AppColors.cardDark : Colors.white,
        ),
        child: ClipOval(
          child: InteractiveViewer(
            minScale: 1.0,
            maxScale: 2.2,
            panEnabled: true,
            scaleEnabled: true,
            child: RepaintBoundary(
              key: repaintBoundaryKey,
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: AvatarCompositePainter(config: config),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Küçük önizlemelerde de yeniden kullanılan katmanlı vektör avatar ressamı.
class AvatarCompositePainter extends CustomPainter {
  final AvatarConfig config;

  const AvatarCompositePainter({required this.config});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    // Katman 0: Arka Plan
    _drawBackground(canvas, w, h, cx);

    // Katman 1: Arka Saç
    _drawBackHair(canvas, w, h, cx);

    // Katman 2: Kıyafet & Boyun
    _drawClothingAndNeck(canvas, w, h, cx);

    // Katman 3: Yüz & Kulaklar
    final isChildFace = config.faceId == 'face_child';
    final headR = isChildFace ? w * 0.235 : w * 0.245;
    final headCy = isChildFace ? h * 0.48 : h * 0.46;
    _drawFace(canvas, w, h, cx, headCy, headR);

    // Katman 4: Gözler & Kaşlar
    _drawEyes(canvas, w, h, cx, headCy, headR);

    // Katman 5: Ağız / İfade (ve Sakal/Bıyık)
    _drawMouth(canvas, w, h, cx, headCy, headR);

    // Katman 6: Ön Saç
    _drawFrontHair(canvas, w, h, cx, headCy, headR);

    // Katman 7: Aksesuarlar
    _drawAccessory(canvas, w, h, cx, headCy, headR);
  }

  void _drawBackground(Canvas canvas, double w, double h, double cx) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = config.backgroundColor,
    );

    switch (config.backgroundId) {
      case 'bg_radial':
        canvas.drawCircle(
          Offset(cx, h * 0.45),
          w * 0.44,
          Paint()..color = Colors.white.withValues(alpha: 0.35),
        );
        canvas.drawCircle(
          Offset(cx, h * 0.45),
          w * 0.30,
          Paint()..color = Colors.white.withValues(alpha: 0.25),
        );
        break;
      case 'bg_dots':
        final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.42);
        for (double y = h * 0.1; y < h; y += h * 0.16) {
          for (double x = w * 0.1; x < w; x += w * 0.16) {
            canvas.drawCircle(Offset(x, y), w * 0.022, dotPaint);
          }
        }
        break;
      case 'bg_stars':
        final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.55);
        final points = [
          Offset(w * 0.18, h * 0.22),
          Offset(w * 0.82, h * 0.20),
          Offset(w * 0.15, h * 0.62),
          Offset(w * 0.85, h * 0.58),
          Offset(w * 0.50, h * 0.12),
        ];
        for (final p in points) {
          _drawMiniStar(canvas, p, w * 0.042, starPaint);
        }
        break;
      default:
        break;
    }
  }

  void _drawMiniStar(Canvas canvas, Offset center, double r, Paint paint) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final radius = i.isEven ? r : r * 0.42;
      final angle = (i * math.pi / 5) - math.pi / 2;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  Paint _hairStrandPaint(double w, {double strokeFactor = 0.013}) {
    final isLight = config.hairColor.computeLuminance() > 0.42;
    return Paint()
      ..color = isLight
          ? const Color(0xFF1E293B).withValues(alpha: 0.36)
          : Colors.white.withValues(alpha: 0.36)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * strokeFactor
      ..strokeCap = StrokeCap.round;
  }

  void _drawBackHair(Canvas canvas, double w, double h, double cx) {
    final hairPaint = Paint()..color = config.hairColor;
    switch (config.hairId) {
      case 'hair_wavy':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx, h * 0.55),
              width: w * 0.62,
              height: h * 0.56,
            ),
            Radius.circular(w * 0.26),
          ),
          hairPaint,
        );
        break;
      case 'hair_bun':
        canvas.drawCircle(Offset(cx, h * 0.17), w * 0.125, hairPaint);
        canvas.drawCircle(
          Offset(cx, h * 0.25),
          w * 0.04,
          Paint()..color = config.accessoryColor,
        );
        canvas.drawCircle(Offset(cx, h * 0.44), w * 0.28, hairPaint);
        break;
      case 'hair_pigtails':
        canvas.drawCircle(Offset(cx - w * 0.29, h * 0.49), w * 0.12, hairPaint);
        canvas.drawCircle(Offset(cx + w * 0.29, h * 0.49), w * 0.12, hairPaint);
        final tiePaint = Paint()..color = config.accessoryColor;
        canvas.drawCircle(Offset(cx - w * 0.23, h * 0.42), w * 0.038, tiePaint);
        canvas.drawCircle(Offset(cx + w * 0.23, h * 0.42), w * 0.038, tiePaint);
        break;
      case 'hair_curly':
        for (final dx in [-0.26, -0.22, 0.22, 0.26]) {
          canvas.drawCircle(Offset(cx + w * dx, h * 0.50), w * 0.11, hairPaint);
        }
        canvas.drawCircle(Offset(cx, h * 0.44), w * 0.28, hairPaint);
        break;
      case 'hair_bob':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx, h * 0.49),
              width: w * 0.58,
              height: h * 0.42,
            ),
            Radius.circular(w * 0.24),
          ),
          hairPaint,
        );
        break;
      case 'hair_ponytail':
        canvas.drawCircle(Offset(cx, h * 0.44), w * 0.275, hairPaint);
        final tailPath = Path()
          ..moveTo(cx + w * 0.22, h * 0.34)
          ..quadraticBezierTo(cx + w * 0.42, h * 0.36, cx + w * 0.38, h * 0.62)
          ..quadraticBezierTo(cx + w * 0.36, h * 0.72, cx + w * 0.27, h * 0.73)
          ..quadraticBezierTo(cx + w * 0.22, h * 0.62, cx + w * 0.24, h * 0.45)
          ..close();
        canvas.drawPath(tailPath, hairPaint);
        canvas.drawCircle(
          Offset(cx + w * 0.23, h * 0.38),
          w * 0.042,
          Paint()..color = config.accessoryColor,
        );
        break;
      case 'hair_braids':
        canvas.drawCircle(Offset(cx, h * 0.44), w * 0.275, hairPaint);
        final tiePaint = Paint()..color = config.accessoryColor;
        for (final sign in [-1.0, 1.0]) {
          final bx = cx + sign * w * 0.24;
          for (int i = 0; i < 4; i++) {
            final by = h * (0.55 + i * 0.072);
            final br = w * (0.058 - i * 0.004);
            canvas.drawCircle(Offset(bx, by), br, hairPaint);
          }
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(bx, h * 0.81),
                width: w * 0.075,
                height: h * 0.028,
              ),
              Radius.circular(w * 0.014),
            ),
            tiePaint,
          );
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(bx, h * 0.855),
              width: w * 0.065,
              height: h * 0.06,
            ),
            hairPaint,
          );
        }
        break;
      case 'hair_double_bun':
        canvas.drawCircle(Offset(cx, h * 0.44), w * 0.275, hairPaint);
        canvas.drawCircle(Offset(cx - w * 0.23, h * 0.22), w * 0.105, hairPaint);
        canvas.drawCircle(Offset(cx + w * 0.23, h * 0.22), w * 0.105, hairPaint);
        final bunTiePaint = Paint()..color = config.accessoryColor;
        canvas.drawCircle(Offset(cx - w * 0.19, h * 0.28), w * 0.036, bunTiePaint);
        canvas.drawCircle(Offset(cx + w * 0.19, h * 0.28), w * 0.036, bunTiePaint);
        break;
      case 'hair_bangs':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx, h * 0.56),
              width: w * 0.60,
              height: h * 0.58,
            ),
            Radius.circular(w * 0.22),
          ),
          hairPaint,
        );
        break;
      case 'hair_afro':
        final afroCenter = Offset(cx, h * 0.40);
        canvas.drawCircle(afroCenter, w * 0.34, hairPaint);
        for (int i = 0; i < 12; i++) {
          final angle = (i * math.pi * 2) / 12;
          final px = afroCenter.dx + w * 0.28 * math.cos(angle);
          final py = afroCenter.dy + h * 0.25 * math.sin(angle);
          canvas.drawCircle(Offset(px, py), w * 0.11, hairPaint);
        }
        break;
      case 'hair_side_part':
        canvas.drawCircle(Offset(cx, h * 0.44), w * 0.265, hairPaint);
        break;
      case 'hair_hijab':
        // Başörtüsü arka/omuz şalı
        final hijabBack = Path()
          ..moveTo(cx - w * 0.34, h * 0.86)
          ..quadraticBezierTo(cx - w * 0.36, h * 0.42, cx - w * 0.26, h * 0.24)
          ..quadraticBezierTo(cx, h * 0.14, cx + w * 0.26, h * 0.24)
          ..quadraticBezierTo(cx + w * 0.36, h * 0.42, cx + w * 0.34, h * 0.86)
          ..close();
        canvas.drawPath(hijabBack, hairPaint);
        break;
      case 'hair_elder_bun':
        final strandPaint = _hairStrandPaint(w);
        // Klasik üst/arka nine topuzu + dönen çizgiler
        final bunCenter = Offset(cx, h * 0.175);
        canvas.drawCircle(bunCenter, w * 0.125, hairPaint);
        canvas.drawArc(
          Rect.fromCircle(center: bunCenter, radius: w * 0.085),
          0.3,
          2.5,
          false,
          strandPaint,
        );
        canvas.drawArc(
          Rect.fromCircle(center: bunCenter, radius: w * 0.055),
          3.4,
          2.4,
          false,
          strandPaint,
        );
        canvas.drawCircle(Offset(cx, h * 0.44), w * 0.275, hairPaint);
        break;
      case 'hair_elder_wave':
        final strandPaint = _hairStrandPaint(w);
        canvas.drawCircle(Offset(cx, h * 0.43), w * 0.285, hairPaint);
        for (final sign in [-1.0, 1.0]) {
          final p1 = Offset(cx + sign * w * 0.26, h * 0.42);
          final p2 = Offset(cx + sign * w * 0.25, h * 0.52);
          canvas.drawCircle(p1, w * 0.095, hairPaint);
          canvas.drawCircle(p2, w * 0.088, hairPaint);
          canvas.drawArc(
            Rect.fromCircle(center: p1, radius: w * 0.055),
            sign > 0 ? -0.8 : 2.3,
            1.7,
            false,
            strandPaint,
          );
          canvas.drawArc(
            Rect.fromCircle(center: p2, radius: w * 0.05),
            sign > 0 ? -0.6 : 2.1,
            1.6,
            false,
            strandPaint,
          );
        }
        break;
      case 'hair_elder_fluffy':
        for (final sign in [-1.0, 1.0]) {
          canvas.drawCircle(Offset(cx + sign * w * 0.28, h * 0.39), w * 0.095, hairPaint);
          canvas.drawCircle(Offset(cx + sign * w * 0.29, h * 0.47), w * 0.085, hairPaint);
        }
        break;
      case 'hair_long_straight':
        final straightPath = Path()
          ..moveTo(cx - w * 0.28, h * 0.36)
          ..quadraticBezierTo(cx, h * 0.16, cx + w * 0.28, h * 0.36)
          ..lineTo(cx + w * 0.32, h * 0.84)
          ..quadraticBezierTo(cx, h * 0.88, cx - w * 0.32, h * 0.84)
          ..close();
        canvas.drawPath(straightPath, hairPaint);
        final straightStrand = _hairStrandPaint(w, strokeFactor: 0.011);
        for (final sign in [-1.0, 1.0]) {
          canvas.drawLine(
            Offset(cx + sign * w * 0.26, h * 0.48),
            Offset(cx + sign * w * 0.28, h * 0.78),
            straightStrand,
          );
        }
        break;
      case 'hair_shoulder_wave':
        final waveBack = Path()
          ..moveTo(cx - w * 0.29, h * 0.38)
          ..quadraticBezierTo(cx, h * 0.16, cx + w * 0.29, h * 0.38)
          ..cubicTo(cx + w * 0.37, h * 0.50, cx + w * 0.30, h * 0.62, cx + w * 0.35, h * 0.74)
          ..quadraticBezierTo(cx + w * 0.22, h * 0.79, cx, h * 0.76)
          ..quadraticBezierTo(cx - w * 0.22, h * 0.79, cx - w * 0.35, h * 0.74)
          ..cubicTo(cx - w * 0.30, h * 0.62, cx - w * 0.37, h * 0.50, cx - w * 0.29, h * 0.38)
          ..close();
        canvas.drawPath(waveBack, hairPaint);
        final waveStrand = _hairStrandPaint(w, strokeFactor: 0.011);
        for (final sign in [-1.0, 1.0]) {
          final curve = Path()
            ..moveTo(cx + sign * w * 0.27, h * 0.46)
            ..quadraticBezierTo(cx + sign * w * 0.32, h * 0.58, cx + sign * w * 0.28, h * 0.70);
          canvas.drawPath(curve, waveStrand);
        }
        break;
      case 'hair_side_bun':
        canvas.drawCircle(Offset(cx, h * 0.44), w * 0.275, hairPaint);
        canvas.drawCircle(Offset(cx - w * 0.22, h * 0.22), w * 0.11, hairPaint);
        canvas.drawCircle(
          Offset(cx - w * 0.18, h * 0.28),
          w * 0.036,
          Paint()..color = config.accessoryColor,
        );
        break;
      case 'hair_low_ponytail':
        canvas.drawCircle(Offset(cx, h * 0.44), w * 0.275, hairPaint);
        final lowTail = Path()
          ..moveTo(cx + w * 0.20, h * 0.55)
          ..quadraticBezierTo(cx + w * 0.34, h * 0.58, cx + w * 0.30, h * 0.75)
          ..quadraticBezierTo(cx + w * 0.22, h * 0.79, cx + w * 0.17, h * 0.67)
          ..close();
        canvas.drawPath(lowTail, hairPaint);
        canvas.drawCircle(
          Offset(cx + w * 0.21, h * 0.58),
          w * 0.036,
          Paint()..color = config.accessoryColor,
        );
        break;
      case 'hair_curtain':
        canvas.drawCircle(Offset(cx, h * 0.44), w * 0.265, hairPaint);
        break;
      case 'hair_shaggy':
        // Çene hizasına inen katlı orta uzun arka saç
        final shaggyBack = Path()
          ..moveTo(cx - w * 0.28, h * 0.34)
          ..quadraticBezierTo(cx, h * 0.16, cx + w * 0.28, h * 0.34)
          ..lineTo(cx + w * 0.31, h * 0.64)
          ..lineTo(cx + w * 0.22, h * 0.72)
          ..lineTo(cx - w * 0.22, h * 0.72)
          ..lineTo(cx - w * 0.31, h * 0.64)
          ..close();
        canvas.drawPath(shaggyBack, hairPaint);
        break;
      case 'hair_side_fringe':
      case 'hair_messy_fringe':
      case 'hair_pixie':
        canvas.drawCircle(Offset(cx, h * 0.43), w * 0.27, hairPaint);
        break;
      case 'hair_asym_bob':
        final asymBack = Path()
          ..moveTo(cx - w * 0.28, h * 0.34)
          ..quadraticBezierTo(cx, h * 0.16, cx + w * 0.28, h * 0.34)
          ..lineTo(cx + w * 0.30, h * 0.56)
          ..lineTo(cx + w * 0.18, h * 0.64)
          ..lineTo(cx - w * 0.18, h * 0.64)
          ..lineTo(cx - w * 0.30, h * 0.56)
          ..close();
        canvas.drawPath(asymBack, hairPaint);
        break;
      case 'hair_wavy_bob':
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        canvas.drawCircle(Offset(cx, h * 0.43), w * 0.28, hairPaint);
        for (final sign in [-1.0, 1.0]) {
          final c1 = Offset(cx + sign * w * 0.26, h * 0.42);
          final c2 = Offset(cx + sign * w * 0.27, h * 0.54);
          canvas.drawCircle(c1, w * 0.10, hairPaint);
          canvas.drawCircle(c2, w * 0.09, hairPaint);
          canvas.drawArc(
            Rect.fromCircle(center: c2, radius: w * 0.055),
            sign > 0 ? -0.5 : 2.1,
            1.6,
            false,
            strandPaint,
          );
        }
        break;
      case 'hair_wispy_bob':
        // Kulak hizasından aşağı kıvrılan ince lüleler
        canvas.drawCircle(Offset(cx, h * 0.43), w * 0.275, hairPaint);
        final wispStroke = Paint()
          ..color = config.hairColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.036
          ..strokeCap = StrokeCap.round;
        for (final sign in [-1.0, 1.0]) {
          final curl = Path()
            ..moveTo(cx + sign * w * 0.24, h * 0.52)
            ..quadraticBezierTo(cx + sign * w * 0.30, h * 0.62, cx + sign * w * 0.22, h * 0.70)
            ..quadraticBezierTo(cx + sign * w * 0.18, h * 0.74, cx + sign * w * 0.24, h * 0.77);
          canvas.drawPath(curl, wispStroke);
        }
        break;
      case 'hair_long_side_wave':
        // Omuzların altına inen yumuşak dalgalı uzun saç
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final longWave = Path()
          ..moveTo(cx - w * 0.29, h * 0.34)
          ..quadraticBezierTo(cx, h * 0.15, cx + w * 0.29, h * 0.34)
          ..cubicTo(cx + w * 0.34, h * 0.52, cx + w * 0.28, h * 0.68, cx + w * 0.36, h * 0.86)
          ..quadraticBezierTo(cx + w * 0.20, h * 0.90, cx, h * 0.86)
          ..quadraticBezierTo(cx - w * 0.20, h * 0.90, cx - w * 0.36, h * 0.86)
          ..cubicTo(cx - w * 0.28, h * 0.68, cx - w * 0.34, h * 0.52, cx - w * 0.29, h * 0.34)
          ..close();
        canvas.drawPath(longWave, hairPaint);
        for (final sign in [-1.0, 1.0]) {
          final s = Path()
            ..moveTo(cx + sign * w * 0.26, h * 0.44)
            ..quadraticBezierTo(cx + sign * w * 0.31, h * 0.62, cx + sign * w * 0.28, h * 0.80);
          canvas.drawPath(s, strandPaint);
        }
        break;
      case 'hair_layered_medium':
        // Omuz hizasında içe kıvrılan orta boy katlı saç
        final layered = Path()
          ..moveTo(cx - w * 0.28, h * 0.34)
          ..quadraticBezierTo(cx, h * 0.15, cx + w * 0.28, h * 0.34)
          ..quadraticBezierTo(cx + w * 0.36, h * 0.56, cx + w * 0.26, h * 0.78)
          ..quadraticBezierTo(cx, h * 0.82, cx - w * 0.26, h * 0.78)
          ..quadraticBezierTo(cx - w * 0.36, h * 0.56, cx - w * 0.28, h * 0.34)
          ..close();
        canvas.drawPath(layered, hairPaint);
        break;
      case 'hair_sleek_long':
      case 'hair_pulled_back_long':
      case 'hair_long_straight_bangs':
        // Omuzlara dökülen pürüzsüz uzun düz saç
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final sleek = Path()
          ..moveTo(cx - w * 0.29, h * 0.34)
          ..quadraticBezierTo(cx, h * 0.14, cx + w * 0.29, h * 0.34)
          ..quadraticBezierTo(cx + w * 0.33, h * 0.62, cx + w * 0.35, h * 0.90)
          ..lineTo(cx - w * 0.35, h * 0.90)
          ..quadraticBezierTo(cx - w * 0.33, h * 0.62, cx - w * 0.29, h * 0.34)
          ..close();
        canvas.drawPath(sleek, hairPaint);
        for (final sign in [-1.0, 1.0]) {
          canvas.drawLine(
            Offset(cx + sign * w * 0.27, h * 0.44),
            Offset(cx + sign * w * 0.30, h * 0.84),
            strandPaint,
          );
          canvas.drawLine(
            Offset(cx + sign * w * 0.22, h * 0.52),
            Offset(cx + sign * w * 0.24, h * 0.84),
            strandPaint,
          );
        }
        break;
      case 'hair_side_swept_wave':
        // Sol omza dökülen romantik büyük dalgalı saç
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        canvas.drawCircle(Offset(cx, h * 0.43), w * 0.285, hairPaint);
        // Sol tarafa hacimli dalgalı dökülme
        final leftSweep = Path()
          ..moveTo(cx - w * 0.24, h * 0.34)
          ..cubicTo(cx - w * 0.42, h * 0.44, cx - w * 0.38, h * 0.64, cx - w * 0.26, h * 0.78)
          ..quadraticBezierTo(cx - w * 0.34, h * 0.88, cx - w * 0.14, h * 0.86)
          ..quadraticBezierTo(cx - w * 0.12, h * 0.72, cx - w * 0.18, h * 0.56)
          ..close();
        canvas.drawPath(leftSweep, hairPaint);
        // Sağ tarafta hafif kıvrım
        canvas.drawCircle(Offset(cx + w * 0.26, h * 0.50), w * 0.095, hairPaint);
        final waveLine = Path()
          ..moveTo(cx - w * 0.28, h * 0.44)
          ..quadraticBezierTo(cx - w * 0.36, h * 0.58, cx - w * 0.24, h * 0.76);
        canvas.drawPath(waveLine, strandPaint);
        break;
      case 'hair_long_curls':
        // Omuzlardan aşağı sarkan dolgun uzun bukleler
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, h * 0.56), width: w * 0.58, height: h * 0.62),
            Radius.circular(w * 0.24),
          ),
          hairPaint,
        );
        for (final sign in [-1.0, 1.0]) {
          for (int i = 0; i < 4; i++) {
            final cy = h * (0.42 + i * 0.12);
            final bx = cx + sign * (w * 0.28 + (i.isOdd ? w * 0.03 : 0));
            canvas.drawCircle(Offset(bx, cy), w * 0.088, hairPaint);
            canvas.drawArc(
              Rect.fromCircle(center: Offset(bx, cy), radius: w * 0.052),
              sign > 0 ? -0.8 : 2.2,
              1.9,
              false,
              strandPaint,
            );
          }
        }
        break;
      default:
        break;
    }
  }

  void _drawClothingAndNeck(Canvas canvas, double w, double h, double cx) {
    final shirtPaint = Paint()..color = config.clothingColor;
    final outlinePaint = Paint()
      ..color = const Color(0xFF1E293B).withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.012
      ..strokeCap = StrokeCap.round;

    final shoulderPath = Path()
      ..moveTo(w * 0.12, h * 1.02)
      ..quadraticBezierTo(w * 0.19, h * 0.72, cx, h * 0.72)
      ..quadraticBezierTo(w * 0.81, h * 0.72, w * 0.88, h * 1.02)
      ..close();

    if (config.hasJersey) {
      _drawFootballJersey(canvas, shoulderPath, w, h, cx);
    } else {
      if (config.clothingId == 'cloth_coat') {
      // Beyaz doktor/laboratuvar önlüğü
      canvas.drawPath(shoulderPath, Paint()..color = const Color(0xFFF8FAFC));
      // İç renkli tişört
      final innerShirt = Path()
        ..moveTo(cx - w * 0.12, h * 0.72)
        ..lineTo(cx, h * 0.96)
        ..lineTo(cx + w * 0.12, h * 0.72)
        ..close();
      canvas.drawPath(innerShirt, shirtPaint);
      // Önlük yakaları
      final lapelPaint = Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.014;
      canvas.drawLine(Offset(cx - w * 0.13, h * 0.72), Offset(cx - w * 0.04, h * 0.92), lapelPaint);
      canvas.drawLine(Offset(cx + w * 0.13, h * 0.72), Offset(cx + w * 0.04, h * 0.92), lapelPaint);
      // Küçük cep ve artı işareti
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx + w * 0.17, h * 0.89), width: w * 0.10, height: h * 0.07),
          Radius.circular(w * 0.014),
        ),
        Paint()..color = const Color(0xFFE2E8F0),
      );
      final crossPaint = Paint()
        ..color = const Color(0xFFEF4444)
        ..strokeWidth = w * 0.016
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(cx + w * 0.17, h * 0.87), Offset(cx + w * 0.17, h * 0.91), crossPaint);
      canvas.drawLine(Offset(cx + w * 0.15, h * 0.89), Offset(cx + w * 0.19, h * 0.89), crossPaint);
    } else if (config.clothingId == 'cloth_overalls') {
      // Beyaz iç tişört + renkli askılı tulum
      canvas.drawPath(shoulderPath, Paint()..color = const Color(0xFFF8FAFC));
      // Tulum ön gövde
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - w * 0.21, h * 0.82, w * 0.42, h * 0.22),
          Radius.circular(w * 0.03),
        ),
        shirtPaint,
      );
      // Askılar
      final strapPaint = Paint()
        ..color = config.clothingColor
        ..strokeWidth = w * 0.055
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(cx - w * 0.15, h * 0.73), Offset(cx - w * 0.15, h * 0.85), strapPaint);
      canvas.drawLine(Offset(cx + w * 0.15, h * 0.73), Offset(cx + w * 0.15, h * 0.85), strapPaint);
      // Düğmeler
      final btnPaint = Paint()..color = const Color(0xFFFDE047);
      canvas.drawCircle(Offset(cx - w * 0.15, h * 0.85), w * 0.015, btnPaint);
      canvas.drawCircle(Offset(cx + w * 0.15, h * 0.85), w * 0.015, btnPaint);
    } else {
      canvas.drawPath(shoulderPath, shirtPaint);
    }

    if (config.clothingId == 'cloth_striped') {
      final stripePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeWidth = h * 0.032;
      for (final yFactor in [0.80, 0.88, 0.96]) {
        canvas.drawLine(
          Offset(w * 0.16, h * yFactor),
          Offset(w * 0.84, h * yFactor),
          stripePaint,
        );
      }
    } else if (config.clothingId == 'cloth_collar') {
      final collarPaint = Paint()..color = Colors.white.withValues(alpha: 0.9);
      final leftCollar = Path()
        ..moveTo(cx - w * 0.11, h * 0.72)
        ..lineTo(cx, h * 0.82)
        ..lineTo(cx - w * 0.04, h * 0.84)
        ..close();
      final rightCollar = Path()
        ..moveTo(cx + w * 0.11, h * 0.72)
        ..lineTo(cx, h * 0.82)
        ..lineTo(cx + w * 0.04, h * 0.84)
        ..close();
      canvas.drawPath(leftCollar, collarPaint);
      canvas.drawPath(rightCollar, collarPaint);
    } else if (config.clothingId == 'cloth_hoodie') {
      final cordPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..strokeWidth = w * 0.018
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(cx - w * 0.06, h * 0.75),
        Offset(cx - w * 0.06, h * 0.90),
        cordPaint,
      );
      canvas.drawLine(
        Offset(cx + w * 0.06, h * 0.75),
        Offset(cx + w * 0.06, h * 0.90),
        cordPaint,
      );
    } else if (config.clothingId == 'cloth_suit') {
      // Beyaz gömlek üçgeni
      final shirtV = Path()
        ..moveTo(cx - w * 0.11, h * 0.72)
        ..lineTo(cx, h * 0.92)
        ..lineTo(cx + w * 0.11, h * 0.72)
        ..close();
      canvas.drawPath(shirtV, Paint()..color = Colors.white);
      // Kravat
      final tiePaint = Paint()..color = config.accessoryColor;
      final tiePath = Path()
        ..moveTo(cx - w * 0.028, h * 0.76)
        ..lineTo(cx + w * 0.028, h * 0.76)
        ..lineTo(cx + w * 0.036, h * 0.93)
        ..lineTo(cx, h * 0.97)
        ..lineTo(cx - w * 0.036, h * 0.93)
        ..close();
      canvas.drawPath(tiePath, tiePaint);
      // Ceket yakası çizgileri
      final lapelStroke = Paint()
        ..color = Colors.white.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.016;
      canvas.drawLine(Offset(cx - w * 0.13, h * 0.73), Offset(cx - w * 0.03, h * 0.93), lapelStroke);
      canvas.drawLine(Offset(cx + w * 0.13, h * 0.73), Offset(cx + w * 0.03, h * 0.93), lapelStroke);
    } else if (config.clothingId == 'cloth_vneck') {
      final vInner = Path()
        ..moveTo(cx - w * 0.11, h * 0.72)
        ..lineTo(cx, h * 0.85)
        ..lineTo(cx + w * 0.11, h * 0.72)
        ..close();
      canvas.drawPath(vInner, Paint()..color = Colors.white.withValues(alpha: 0.92));
      final vTrim = Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.016;
      canvas.drawLine(Offset(cx - w * 0.12, h * 0.72), Offset(cx, h * 0.86), vTrim);
      canvas.drawLine(Offset(cx + w * 0.12, h * 0.72), Offset(cx, h * 0.86), vTrim);
    } else if (config.clothingId == 'cloth_scarf') {
      final scarfPaint = Paint()..color = config.accessoryColor;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, h * 0.755), width: w * 0.28, height: h * 0.08),
          Radius.circular(w * 0.04),
        ),
        scarfPaint,
      );
      final tail1 = Path()
        ..moveTo(cx - w * 0.02, h * 0.77)
        ..lineTo(cx - w * 0.09, h * 0.88)
        ..lineTo(cx - w * 0.01, h * 0.89)
        ..close();
      final tail2 = Path()
        ..moveTo(cx + w * 0.02, h * 0.77)
        ..lineTo(cx + w * 0.09, h * 0.88)
        ..lineTo(cx + w * 0.01, h * 0.89)
        ..close();
      canvas.drawPath(tail1, scarfPaint);
      canvas.drawPath(tail2, scarfPaint);
    } else if (config.clothingId == 'cloth_turtleneck') {
      // Balıkçı yaka boyun kısmı aşağıda çizilecek
    } else if (config.clothingId != 'cloth_coat' && config.clothingId != 'cloth_overalls') {
      final collarArc = Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.024
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(cx, h * 0.72),
          width: w * 0.24,
          height: h * 0.12,
        ),
        0.15,
        2.84,
        false,
        collarArc,
      );
    }
    }

    // Omuz / kol ayrım çizgileri (illüstrasyon detayı)
    canvas.drawPath(shoulderPath, outlinePaint);
    canvas.drawLine(Offset(w * 0.25, h * 0.86), Offset(w * 0.24, h * 1.0), outlinePaint);
    canvas.drawLine(Offset(w * 0.75, h * 0.86), Offset(w * 0.76, h * 1.0), outlinePaint);

    // Boyun
    final neckRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, h * 0.69),
        width: w * 0.16,
        height: h * 0.14,
      ),
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(neckRect, Paint()..color = config.skinColor);
    // Çene altı hafif boyun gölgesi
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, h * 0.655), width: w * 0.16, height: h * 0.08),
      0.1,
      2.94,
      true,
      Paint()..color = Colors.black.withValues(alpha: 0.08),
    );

    if (!config.hasJersey && config.clothingId == 'cloth_turtleneck') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, h * 0.715), width: w * 0.19, height: h * 0.09),
          Radius.circular(w * 0.03),
        ),
        shirtPaint,
      );
      canvas.drawLine(
        Offset(cx - w * 0.08, h * 0.715),
        Offset(cx + w * 0.08, h * 0.715),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.25)
          ..strokeWidth = w * 0.012,
      );
    }
  }

  /// İki renkli dikey çizgili futbol takımı forması çizimi.
  void _drawFootballJersey(
    Canvas canvas,
    Path shoulderPath,
    double w,
    double h,
    double cx,
  ) {
    final primary = config.jerseyPrimaryColor;
    final secondary = config.jerseySecondaryColor;
    final jerseyRect = Rect.fromLTWH(w * 0.10, h * 0.70, w * 0.80, h * 0.34);

    canvas.save();
    canvas.clipPath(shoulderPath);

    // 1. Ana zemin
    canvas.drawRect(jerseyRect, Paint()..color = primary);

    // 2. Forma deseni
    final secPaint = Paint()..color = secondary;
    switch (config.jerseyId) {
      case 'jersey_stripes_classic':
        // Klasik kalın dikey çubuklu (merkeze simetrik 7 şerit)
        final stripeW = w * 0.112;
        for (int i = -3; i <= 3; i++) {
          if (i.isEven) {
            final left = cx + i * stripeW - stripeW / 2;
            canvas.drawRect(
              Rect.fromLTWH(left, h * 0.70, stripeW, h * 0.34),
              secPaint,
            );
          }
        }
        break;

      case 'jersey_stripes_thin':
        // İnce dikey çubuklu (merkeze simetrik 11 şerit)
        final stripeW = w * 0.068;
        for (int i = -5; i <= 5; i++) {
          if (i.isEven) {
            final left = cx + i * stripeW - stripeW / 2;
            canvas.drawRect(
              Rect.fromLTWH(left, h * 0.70, stripeW, h * 0.34),
              secPaint,
            );
          }
        }
        break;

      case 'jersey_halves':
        // Klasik parçalı (sol yarı Renk 1, sağ yarı Renk 2)
        canvas.drawRect(
          Rect.fromLTWH(cx, h * 0.70, w * 0.42, h * 0.34),
          secPaint,
        );
        break;

      case 'jersey_center_band':
        // Göğüsten dikey inen kalın orta şerit + ince çerçeve
        final bandW = w * 0.19;
        canvas.drawRect(
          Rect.fromLTWH(cx - bandW / 2, h * 0.70, bandW, h * 0.34),
          secPaint,
        );
        final trimW = w * 0.016;
        final trimPaint = Paint()
          ..color = (secondary.computeLuminance() > 0.75
                  ? const Color(0xFF1E293B)
                  : Colors.white)
              .withValues(alpha: 0.78);
        canvas.drawRect(
          Rect.fromLTWH(cx - bandW / 2 - trimW * 1.4, h * 0.70, trimW, h * 0.34),
          trimPaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(cx + bandW / 2 + trimW * 0.4, h * 0.70, trimW, h * 0.34),
          trimPaint,
        );
        break;

      case 'jersey_double_stripe':
        // Kalp hizasından dikey inen ikili şerit
        final sW = w * 0.052;
        canvas.drawRect(
          Rect.fromLTWH(cx + w * 0.10, h * 0.70, sW, h * 0.34),
          secPaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(cx + w * 0.175, h * 0.70, sW, h * 0.34),
          secPaint,
        );
        break;
    }

    // 3. Kumaş 3B gölgelemesi (omuz yanları hafif koyu, orta hafif aydınlık)
    canvas.drawRect(
      jerseyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.black.withValues(alpha: 0.14),
            Colors.white.withValues(alpha: 0.08),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.14),
          ],
          stops: const [0.0, 0.32, 0.68, 1.0],
        ).createShader(jerseyRect),
    );

    // 4. Sportif omuz şeridi (iki omuzda ince kontrast çizgi)
    final shoulderTrimPaint = Paint()
      ..color = secondary.withValues(alpha: 0.90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.24, h * 0.755),
      Offset(w * 0.15, h * 0.89),
      shoulderTrimPaint,
    );
    canvas.drawLine(
      Offset(w * 0.76, h * 0.755),
      Offset(w * 0.85, h * 0.89),
      shoulderTrimPaint,
    );

    // 5. Sportif V-Yaka (ribana yaka + boyun gölgesi)
    final vNeckPath = Path()
      ..moveTo(cx - w * 0.115, h * 0.715)
      ..lineTo(cx, h * 0.835)
      ..lineTo(cx + w * 0.115, h * 0.715)
      ..close();
    canvas.drawPath(vNeckPath, Paint()..color = config.skinColor);
    canvas.drawPath(
      vNeckPath,
      Paint()..color = Colors.black.withValues(alpha: 0.06),
    );

    final collarColor = secondary.computeLuminance() > 0.85 &&
            primary.computeLuminance() > 0.85
        ? const Color(0xFF1E293B)
        : secondary;
    final vRibOuter = Path()
      ..moveTo(cx - w * 0.12, h * 0.715)
      ..lineTo(cx, h * 0.84)
      ..lineTo(cx + w * 0.12, h * 0.715);
    canvas.drawPath(
      vRibOuter,
      Paint()
        ..color = collarColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.036
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      vRibOuter,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.011
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  void _drawFace(
    Canvas canvas,
    double w,
    double h,
    double cx,
    double headCy,
    double r,
  ) {
    final skinPaint = Paint()..color = config.skinColor;
    final faceOutline = Paint()
      ..color = const Color(0xFF1E293B).withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.012;

    // Kulaklar (başörtüsü seçili değilse)
    if (config.hairId != 'hair_hijab') {
      final earR = w * 0.048;
      final leftEar = Offset(cx - r * 0.96, headCy + h * 0.02);
      final rightEar = Offset(cx + r * 0.96, headCy + h * 0.02);
      canvas.drawCircle(leftEar, earR, skinPaint);
      canvas.drawCircle(rightEar, earR, skinPaint);
      canvas.drawCircle(leftEar, earR, faceOutline);
      canvas.drawCircle(rightEar, earR, faceOutline);

      final earInner = Paint()
        ..color = const Color(0xFF1E293B).withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.010
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: leftEar, radius: earR * 0.45),
        1.8,
        2.6,
        false,
        earInner,
      );
      canvas.drawArc(
        Rect.fromCircle(center: rightEar, radius: earR * 0.45),
        -1.2,
        2.6,
        false,
        earInner,
      );
    }

    // Yüz şekli
    switch (config.faceId) {
      case 'face_round':
        canvas.drawCircle(Offset(cx, headCy), r * 1.04, skinPaint);
        canvas.drawCircle(Offset(cx, headCy), r * 1.04, faceOutline);
        break;
      case 'face_square':
        final rr = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, headCy),
            width: r * 1.98,
            height: r * 2.10,
          ),
          Radius.circular(r * 0.62),
        );
        canvas.drawRRect(rr, skinPaint);
        canvas.drawRRect(rr, faceOutline);
        break;
      case 'face_child':
        final rect = Rect.fromCenter(
          center: Offset(cx, headCy),
          width: r * 2.08,
          height: r * 2.02,
        );
        canvas.drawOval(rect, skinPaint);
        canvas.drawOval(rect, faceOutline);
        break;
      case 'face_chubby':
        final chubbyPath = Path()
          ..moveTo(cx, headCy - r * 1.02)
          ..cubicTo(cx + r * 0.96, headCy - r * 1.02, cx + r * 1.18, headCy - r * 0.15, cx + r * 1.12, headCy + r * 0.35)
          ..cubicTo(cx + r * 1.06, headCy + r * 0.92, cx + r * 0.56, headCy + r * 1.08, cx, headCy + r * 1.08)
          ..cubicTo(cx - r * 0.56, headCy + r * 1.08, cx - r * 1.06, headCy + r * 0.92, cx - r * 1.12, headCy + r * 0.35)
          ..cubicTo(cx - r * 1.18, headCy - r * 0.15, cx - r * 0.96, headCy - r * 1.02, cx, headCy - r * 1.02)
          ..close();
        canvas.drawPath(chubbyPath, skinPaint);
        canvas.drawPath(chubbyPath, faceOutline);
        break;
      case 'face_heart':
        final heartPath = Path()
          ..moveTo(cx, headCy - r * 1.06)
          ..cubicTo(cx + r * 1.06, headCy - r * 1.06, cx + r * 1.04, headCy + r * 0.05, cx + r * 0.72, headCy + r * 0.62)
          ..quadraticBezierTo(cx + r * 0.34, headCy + r * 1.06, cx, headCy + r * 1.08)
          ..quadraticBezierTo(cx - r * 0.34, headCy + r * 1.06, cx - r * 0.72, headCy + r * 0.62)
          ..cubicTo(cx - r * 1.04, headCy + r * 0.05, cx - r * 1.06, headCy - r * 1.06, cx, headCy - r * 1.06)
          ..close();
        canvas.drawPath(heartPath, skinPaint);
        canvas.drawPath(heartPath, faceOutline);
        break;
      case 'face_long':
        final longRect = Rect.fromCenter(
          center: Offset(cx, headCy + r * 0.02),
          width: r * 1.82,
          height: r * 2.28,
        );
        canvas.drawOval(longRect, skinPaint);
        canvas.drawOval(longRect, faceOutline);
        break;
      case 'face_freckles':
        final rect = Rect.fromCenter(
          center: Offset(cx, headCy),
          width: r * 1.96,
          height: r * 2.16,
        );
        canvas.drawOval(rect, skinPaint);
        canvas.drawOval(rect, faceOutline);
        final frecklePaint = Paint()..color = const Color(0xFFB45309).withValues(alpha: 0.42);
        for (final offset in const [
          Offset(-0.56, 0.16),
          Offset(-0.44, 0.22),
          Offset(-0.62, 0.25),
          Offset(0.56, 0.16),
          Offset(0.44, 0.22),
          Offset(0.62, 0.25),
          Offset(-0.12, 0.14),
          Offset(0.12, 0.14),
        ]) {
          canvas.drawCircle(
            Offset(cx + r * offset.dx, headCy + r * offset.dy),
            w * 0.0085,
            frecklePaint,
          );
        }
        break;
      default: // face_oval
        final rect = Rect.fromCenter(
          center: Offset(cx, headCy),
          width: r * 1.96,
          height: r * 2.16,
        );
        canvas.drawOval(rect, skinPaint);
        canvas.drawOval(rect, faceOutline);
    }

    // Minimal illüstrasyon burnu
    final nosePaint = Paint()
      ..color = const Color(0xFF1E293B).withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.013
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, headCy + r * 0.12), width: w * 0.045, height: h * 0.032),
      0.35,
      2.44,
      false,
      nosePaint,
    );

    // Yanak allığı
    final blushPaint = Paint()
      ..color = const Color(0xFFF472B6).withValues(alpha: 0.26);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - r * 0.56, headCy + r * 0.25),
        width: w * 0.09,
        height: h * 0.05,
      ),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + r * 0.56, headCy + r * 0.25),
        width: w * 0.09,
        height: h * 0.05,
      ),
      blushPaint,
    );
  }

  void _drawEyes(
    Canvas canvas,
    double w,
    double h,
    double cx,
    double headCy,
    double r,
  ) {
    final eyeY = headCy - r * 0.06;
    final dx = r * 0.40;
    final eyePaint = Paint()..color = config.eyeColor;
    final shinePaint = Paint()..color = Colors.white;
    final strokeEye = Paint()
      ..color = config.eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.025
      ..strokeCap = StrokeCap.round;

    switch (config.eyesId) {
      case 'eyes_happy':
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx - dx, eyeY + h * 0.01), width: w * 0.09, height: h * 0.06),
          3.3,
          2.8,
          false,
          strokeEye,
        );
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx + dx, eyeY + h * 0.01), width: w * 0.09, height: h * 0.06),
          3.3,
          2.8,
          false,
          strokeEye,
        );
        break;
      case 'eyes_wink':
        canvas.drawCircle(Offset(cx - dx, eyeY), w * 0.032, eyePaint);
        canvas.drawCircle(Offset(cx - dx - w * 0.009, eyeY - w * 0.01), w * 0.011, shinePaint);
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx + dx, eyeY + h * 0.01), width: w * 0.09, height: h * 0.055),
          3.3,
          2.8,
          false,
          strokeEye,
        );
        break;
      case 'eyes_lashes':
        for (final sign in [-1.0, 1.0]) {
          final ex = cx + dx * sign;
          canvas.drawCircle(Offset(ex, eyeY), w * 0.032, eyePaint);
          canvas.drawCircle(Offset(ex - w * 0.009, eyeY - w * 0.01), w * 0.011, shinePaint);
          canvas.drawLine(
            Offset(ex + sign * w * 0.025, eyeY - w * 0.018),
            Offset(ex + sign * w * 0.05, eyeY - w * 0.032),
            strokeEye..strokeWidth = w * 0.016,
          );
        }
        break;
      case 'eyes_star':
        _drawMiniStar(canvas, Offset(cx - dx, eyeY), w * 0.042, eyePaint);
        _drawMiniStar(canvas, Offset(cx + dx, eyeY), w * 0.042, eyePaint);
        break;
      default: // eyes_normal
        canvas.drawCircle(Offset(cx - dx, eyeY), w * 0.032, eyePaint);
        canvas.drawCircle(Offset(cx + dx, eyeY), w * 0.032, eyePaint);
        canvas.drawCircle(Offset(cx - dx - w * 0.009, eyeY - w * 0.01), w * 0.011, shinePaint);
        canvas.drawCircle(Offset(cx + dx - w * 0.009, eyeY - w * 0.01), w * 0.011, shinePaint);
    }

    // Kaşlar
    final browPaint = Paint()
      ..color = config.hairColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx - dx, eyeY - h * 0.055), width: w * 0.11, height: h * 0.04),
      3.4,
      2.6,
      false,
      browPaint,
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx + dx, eyeY - h * 0.055), width: w * 0.11, height: h * 0.04),
      3.4,
      2.6,
      false,
      browPaint,
    );
  }

  void _drawMouth(
    Canvas canvas,
    double w,
    double h,
    double cx,
    double headCy,
    double r,
  ) {
    final smileY = headCy + r * 0.34;

    if (config.mouthId == 'mouth_beard') {
      final beardPaint = Paint()..color = config.hairColor.withValues(alpha: 0.8);
      final beardPath = Path()
        ..moveTo(cx - r * 0.82, headCy + r * 0.20)
        ..quadraticBezierTo(cx - r * 0.78, headCy + r * 1.12, cx, headCy + r * 1.12)
        ..quadraticBezierTo(cx + r * 0.78, headCy + r * 1.12, cx + r * 0.82, headCy + r * 0.20)
        ..quadraticBezierTo(cx, headCy + r * 0.58, cx - r * 0.82, headCy + r * 0.20)
        ..close();
      canvas.drawPath(beardPath, beardPaint);
    } else if (config.mouthId == 'mouth_mustache') {
      final mustPaint = Paint()..color = config.hairColor;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx - r * 0.20, smileY - r * 0.12), width: r * 0.44, height: r * 0.18),
        mustPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx + r * 0.20, smileY - r * 0.12), width: r * 0.44, height: r * 0.18),
        mustPaint,
      );
    } else if (config.mouthId == 'mouth_goatee') {
      final goateePaint = Paint()..color = config.hairColor.withValues(alpha: 0.88);
      // Bıyık
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx - r * 0.18, smileY - r * 0.12), width: r * 0.36, height: r * 0.14),
        goateePaint,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx + r * 0.18, smileY - r * 0.12), width: r * 0.36, height: r * 0.14),
        goateePaint,
      );
      // Çene sakalı
      final chinPath = Path()
        ..moveTo(cx - r * 0.34, smileY + r * 0.20)
        ..quadraticBezierTo(cx - r * 0.28, headCy + r * 1.08, cx, headCy + r * 1.12)
        ..quadraticBezierTo(cx + r * 0.28, headCy + r * 1.08, cx + r * 0.34, smileY + r * 0.20)
        ..quadraticBezierTo(cx, smileY + r * 0.36, cx - r * 0.34, smileY + r * 0.20)
        ..close();
      canvas.drawPath(chinPath, goateePaint);
    }

    final mouthStroke = Paint()
      ..color = const Color(0xFF9F1239)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.02
      ..strokeCap = StrokeCap.round;

    switch (config.mouthId) {
      case 'mouth_soft':
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, smileY), width: r * 0.56, height: r * 0.28),
          0.25,
          2.64,
          false,
          mouthStroke,
        );
        break;
      case 'mouth_surprised':
        final oRect = Rect.fromCenter(center: Offset(cx, smileY + r * 0.08), width: r * 0.26, height: r * 0.32);
        canvas.drawOval(oRect, Paint()..color = const Color(0xFFE11D48));
        canvas.drawOval(oRect, mouthStroke);
        break;
      case 'mouth_open':
        final openRect = Rect.fromCenter(center: Offset(cx, smileY + r * 0.02), width: r * 0.66, height: r * 0.50);
        final path = Path()
          ..arcTo(openRect, 0.05, 3.04, false)
          ..close();
        canvas.drawPath(path, Paint()..color = const Color(0xFFE11D48));
        canvas.drawRect(
          Rect.fromCenter(center: Offset(cx, smileY + r * 0.04), width: r * 0.52, height: r * 0.12),
          Paint()..color = Colors.white,
        );
        canvas.drawPath(path, mouthStroke);
        break;
      default: // mouth_smile, mouth_beard, mouth_mustache
        final smileRect = Rect.fromCenter(center: Offset(cx, smileY), width: r * 0.70, height: r * 0.40);
        final path = Path()
          ..arcTo(smileRect, 0.1, 2.94, false)
          ..close();
        canvas.drawPath(path, Paint()..color = Colors.white);
        canvas.drawPath(path, mouthStroke);
    }
  }

  void _drawFrontHair(
    Canvas canvas,
    double w,
    double h,
    double cx,
    double headCy,
    double r,
  ) {
    final hairPaint = Paint()..color = config.hairColor;
    switch (config.hairId) {
      case 'hair_none':
        break;
      case 'hair_wavy':
      case 'hair_bun':
      case 'hair_pigtails':
      case 'hair_ponytail':
      case 'hair_braids':
      case 'hair_double_bun':
      case 'hair_long_straight':
      case 'hair_shoulder_wave':
      case 'hair_side_bun':
      case 'hair_low_ponytail':
        final path = Path()
          ..moveTo(cx - r * 1.02, headCy - r * 0.18)
          ..quadraticBezierTo(cx - r * 0.95, headCy - r * 1.18, cx, headCy - r * 1.12)
          ..quadraticBezierTo(cx + r * 0.95, headCy - r * 1.18, cx + r * 1.02, headCy - r * 0.18)
          ..quadraticBezierTo(cx + r * 0.38, headCy - r * 0.58, cx, headCy - r * 0.72)
          ..quadraticBezierTo(cx - r * 0.38, headCy - r * 0.58, cx - r * 1.02, headCy - r * 0.18)
          ..close();
        canvas.drawPath(path, hairPaint);
        break;
      case 'hair_bangs':
        final path = Path()
          ..moveTo(cx - r * 1.04, headCy - r * 0.05)
          ..quadraticBezierTo(cx - r * 0.98, headCy - r * 1.20, cx, headCy - r * 1.14)
          ..quadraticBezierTo(cx + r * 0.98, headCy - r * 1.20, cx + r * 1.04, headCy - r * 0.05)
          ..lineTo(cx + r * 0.82, headCy - r * 0.36)
          ..quadraticBezierTo(cx, headCy - r * 0.30, cx - r * 0.82, headCy - r * 0.36)
          ..close();
        canvas.drawPath(path, hairPaint);
        break;
      case 'hair_afro':
        for (final offset in const [
          Offset(-0.82, -0.52),
          Offset(-0.46, -0.88),
          Offset(0.0, -0.98),
          Offset(0.46, -0.88),
          Offset(0.82, -0.52),
        ]) {
          canvas.drawCircle(
            Offset(cx + r * offset.dx, headCy + r * offset.dy),
            r * 0.33,
            hairPaint,
          );
        }
        break;
      case 'hair_side_part':
        final path = Path()
          ..moveTo(cx - r * 1.0, headCy - r * 0.22)
          ..quadraticBezierTo(cx - r * 1.02, headCy - r * 1.18, cx - r * 0.35, headCy - r * 1.16)
          ..quadraticBezierTo(cx + r * 0.55, headCy - r * 1.24, cx + r * 1.02, headCy - r * 0.20)
          ..quadraticBezierTo(cx + r * 0.55, headCy - r * 0.65, cx - r * 0.28, headCy - r * 0.52)
          ..quadraticBezierTo(cx - r * 0.55, headCy - r * 0.82, cx - r * 0.62, headCy - r * 0.60)
          ..quadraticBezierTo(cx - r * 0.85, headCy - r * 0.55, cx - r * 1.0, headCy - r * 0.22)
          ..close();
        canvas.drawPath(path, hairPaint);
        break;
      case 'hair_mohawk':
        final sideShade = Paint()..color = config.hairColor.withValues(alpha: 0.22);
        final sidePath = Path()
          ..moveTo(cx - r * 0.96, headCy - r * 0.25)
          ..quadraticBezierTo(cx - r * 0.92, headCy - r * 1.06, cx, headCy - r * 1.08)
          ..quadraticBezierTo(cx + r * 0.92, headCy - r * 1.06, cx + r * 0.96, headCy - r * 0.25)
          ..quadraticBezierTo(cx, headCy - r * 0.78, cx - r * 0.96, headCy - r * 0.25)
          ..close();
        canvas.drawPath(sidePath, sideShade);

        final mohawkPath = Path()
          ..moveTo(cx - r * 0.32, headCy - r * 0.62)
          ..lineTo(cx - r * 0.42, headCy - r * 1.26)
          ..lineTo(cx - r * 0.16, headCy - r * 1.16)
          ..lineTo(cx, headCy - r * 1.50)
          ..lineTo(cx + r * 0.16, headCy - r * 1.16)
          ..lineTo(cx + r * 0.42, headCy - r * 1.26)
          ..lineTo(cx + r * 0.32, headCy - r * 0.62)
          ..quadraticBezierTo(cx, headCy - r * 0.74, cx - r * 0.32, headCy - r * 0.62)
          ..close();
        canvas.drawPath(mohawkPath, hairPaint);
        break;
      case 'hair_buzz':
        final path = Path()
          ..moveTo(cx - r * 0.95, headCy - r * 0.30)
          ..quadraticBezierTo(cx - r * 0.94, headCy - r * 1.12, cx, headCy - r * 1.10)
          ..quadraticBezierTo(cx + r * 0.94, headCy - r * 1.12, cx + r * 0.95, headCy - r * 0.30)
          ..quadraticBezierTo(cx + r * 0.55, headCy - r * 0.68, cx, headCy - r * 0.68)
          ..quadraticBezierTo(cx - r * 0.55, headCy - r * 0.68, cx - r * 0.95, headCy - r * 0.30)
          ..close();
        canvas.drawPath(path, hairPaint);
        break;
      case 'hair_pompadour':
        final path = Path()
          ..moveTo(cx - r * 0.96, headCy - r * 0.25)
          ..quadraticBezierTo(cx - r * 1.02, headCy - r * 1.05, cx - r * 0.52, headCy - r * 1.28)
          ..quadraticBezierTo(cx + r * 0.12, headCy - r * 1.56, cx + r * 0.84, headCy - r * 1.12)
          ..quadraticBezierTo(cx + r * 1.04, headCy - r * 0.78, cx + r * 0.96, headCy - r * 0.25)
          ..quadraticBezierTo(cx + r * 0.62, headCy - r * 0.72, cx - r * 0.10, headCy - r * 0.68)
          ..quadraticBezierTo(cx - r * 0.62, headCy - r * 0.72, cx - r * 0.96, headCy - r * 0.25)
          ..close();
        canvas.drawPath(path, hairPaint);
        break;
      case 'hair_hijab':
        // Yüzü zarifçe çerçeveleyen başörtüsü kenarı ve boyun örtüsü
        final hijabFrame = Path()
          ..moveTo(cx - r * 1.08, headCy + r * 0.10)
          ..quadraticBezierTo(cx - r * 1.12, headCy - r * 1.18, cx, headCy - r * 1.22)
          ..quadraticBezierTo(cx + r * 1.12, headCy - r * 1.18, cx + r * 1.08, headCy + r * 0.10)
          ..quadraticBezierTo(cx + r * 1.18, headCy + r * 0.95, cx + r * 0.92, headCy + r * 1.48)
          ..lineTo(cx - r * 0.92, headCy + r * 1.48)
          ..quadraticBezierTo(cx - r * 1.18, headCy + r * 0.95, cx - r * 1.08, headCy + r * 0.10)
          ..moveTo(cx, headCy - r * 0.86)
          ..cubicTo(cx - r * 0.84, headCy - r * 0.86, cx - r * 0.90, headCy + r * 0.82, cx, headCy + r * 0.98)
          ..cubicTo(cx + r * 0.90, headCy + r * 0.82, cx + r * 0.84, headCy - r * 0.86, cx, headCy - r * 0.86)
          ..fillType = PathFillType.evenOdd;
        canvas.drawPath(hijabFrame, hairPaint);
        // Şal katlama çizgisi
        final foldPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.013
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, headCy + r * 0.95), width: r * 1.75, height: r * 0.65),
          0.35,
          2.44,
          false,
          foldPaint,
        );
        break;
      case 'hair_receding':
        // Yanlardan saçlı (klasik / dede stili) + belirgin tel çizgileri
        final strandPaint = _hairStrandPaint(w);
        for (final sign in [-1.0, 1.0]) {
          final tuft = Path()
            ..moveTo(cx + sign * r * 0.98, headCy - r * 0.12)
            ..quadraticBezierTo(cx + sign * r * 1.12, headCy - r * 0.56, cx + sign * r * 0.84, headCy - r * 0.78)
            ..quadraticBezierTo(cx + sign * r * 0.70, headCy - r * 0.54, cx + sign * r * 0.88, headCy - r * 0.12)
            ..close();
          canvas.drawPath(tuft, hairPaint);
          canvas.drawLine(
            Offset(cx + sign * r * 0.96, headCy - r * 0.24),
            Offset(cx + sign * r * 0.90, headCy - r * 0.64),
            strandPaint,
          );
          canvas.drawLine(
            Offset(cx + sign * r * 1.02, headCy - r * 0.34),
            Offset(cx + sign * r * 0.98, headCy - r * 0.58),
            strandPaint,
          );
        }
        break;
      case 'hair_elder_bun':
        final strandPaint = _hairStrandPaint(w);
        final path = Path()
          ..moveTo(cx - r * 1.04, headCy - r * 0.12)
          ..quadraticBezierTo(cx - r * 1.02, headCy - r * 1.16, cx, headCy - r * 1.12)
          ..quadraticBezierTo(cx + r * 1.02, headCy - r * 1.16, cx + r * 1.04, headCy - r * 0.12)
          ..quadraticBezierTo(cx + r * 0.42, headCy - r * 0.54, cx, headCy - r * 0.76)
          ..quadraticBezierTo(cx - r * 0.42, headCy - r * 0.54, cx - r * 1.04, headCy - r * 0.12)
          ..close();
        canvas.drawPath(path, hairPaint);
        // Ortadan ayrık belirgin taranma çizgileri
        for (final sign in [-1.0, 1.0]) {
          final s1 = Path()
            ..moveTo(cx + sign * r * 0.06, headCy - r * 1.02)
            ..quadraticBezierTo(cx + sign * r * 0.56, headCy - r * 0.96, cx + sign * r * 0.92, headCy - r * 0.48);
          final s2 = Path()
            ..moveTo(cx + sign * r * 0.06, headCy - r * 0.88)
            ..quadraticBezierTo(cx + sign * r * 0.54, headCy - r * 0.78, cx + sign * r * 0.95, headCy - r * 0.28);
          final s3 = Path()
            ..moveTo(cx + sign * r * 0.18, headCy - r * 1.08)
            ..quadraticBezierTo(cx + sign * r * 0.66, headCy - r * 1.04, cx + sign * r * 0.96, headCy - r * 0.64);
          canvas.drawPath(s1, strandPaint);
          canvas.drawPath(s2, strandPaint);
          canvas.drawPath(s3, strandPaint);
        }
        break;
      case 'hair_elder_wave':
        final strandPaint = _hairStrandPaint(w);
        // Kabarık kısa permalı yaşlı kadın ön saçı
        for (final offset in const [
          Offset(-0.82, -0.45),
          Offset(-0.52, -0.84),
          Offset(-0.14, -0.98),
          Offset(0.24, -0.96),
          Offset(0.60, -0.80),
          Offset(0.84, -0.42),
        ]) {
          final center = Offset(cx + r * offset.dx, headCy + r * offset.dy);
          canvas.drawCircle(center, r * 0.30, hairPaint);
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: r * 0.18),
            -2.4,
            2.1,
            false,
            strandPaint,
          );
        }
        // Yana doğru dalga çizgileri
        final wave1 = Path()
          ..moveTo(cx - r * 0.68, headCy - r * 0.72)
          ..quadraticBezierTo(cx - r * 0.22, headCy - r * 0.92, cx + r * 0.24, headCy - r * 0.78)
          ..quadraticBezierTo(cx + r * 0.56, headCy - r * 0.68, cx + r * 0.80, headCy - r * 0.44);
        canvas.drawPath(wave1, strandPaint);
        break;
      case 'hair_elder_combed':
        final strandPaint = _hairStrandPaint(w);
        // Alnı hafif açık, geriye ve yana taranmış klasik beyefendi/dede saçı
        final combedPath = Path()
          ..moveTo(cx - r * 0.98, headCy - r * 0.20)
          ..quadraticBezierTo(cx - r * 1.02, headCy - r * 1.10, cx - r * 0.32, headCy - r * 1.20)
          ..quadraticBezierTo(cx + r * 0.46, headCy - r * 1.24, cx + r * 1.00, headCy - r * 0.20)
          ..quadraticBezierTo(cx + r * 0.78, headCy - r * 0.66, cx + r * 0.42, headCy - r * 0.78)
          ..quadraticBezierTo(cx, headCy - r * 0.72, cx - r * 0.44, headCy - r * 0.80)
          ..quadraticBezierTo(cx - r * 0.80, headCy - r * 0.68, cx - r * 0.98, headCy - r * 0.20)
          ..close();
        canvas.drawPath(combedPath, hairPaint);
        // Paralel geriye/yana taranma çizgileri
        for (final dy in [-1.06, -0.94, -0.82]) {
          final line = Path()
            ..moveTo(cx - r * 0.64, headCy + r * (dy + 0.14))
            ..quadraticBezierTo(cx - r * 0.08, headCy + r * dy, cx + r * 0.62, headCy + r * (dy + 0.10));
          canvas.drawPath(line, strandPaint);
        }
        // Şakak çizgileri
        for (final sign in [-1.0, 1.0]) {
          canvas.drawLine(
            Offset(cx + sign * r * 0.88, headCy - r * 0.34),
            Offset(cx + sign * r * 0.82, headCy - r * 0.68),
            strandPaint,
          );
        }
        break;
      case 'hair_elder_fluffy':
        final strandPaint = _hairStrandPaint(w);
        // Kabarık yan saçlar (sevimli dede / Einstein stili)
        for (final sign in [-1.0, 1.0]) {
          final pTop = Offset(cx + sign * r * 0.96, headCy - r * 0.56);
          final pMid = Offset(cx + sign * r * 1.08, headCy - r * 0.26);
          canvas.drawCircle(pTop, r * 0.28, hairPaint);
          canvas.drawCircle(pMid, r * 0.25, hairPaint);
          // Dışa doğru kabarık tel çizgileri
          canvas.drawArc(
            Rect.fromCircle(center: pTop, radius: r * 0.17),
            sign > 0 ? -1.4 : 2.4,
            2.1,
            false,
            strandPaint,
          );
          canvas.drawArc(
            Rect.fromCircle(center: pMid, radius: r * 0.15),
            sign > 0 ? -1.0 : 2.1,
            1.9,
            false,
            strandPaint,
          );
        }
        // Tepede 2 ince neşeli saç teli
        final wisp1 = Path()
          ..moveTo(cx - r * 0.12, headCy - r * 1.02)
          ..quadraticBezierTo(cx - r * 0.04, headCy - r * 1.28, cx + r * 0.16, headCy - r * 1.24);
        final wisp2 = Path()
          ..moveTo(cx + r * 0.04, headCy - r * 1.04)
          ..quadraticBezierTo(cx + r * 0.14, headCy - r * 1.24, cx + r * 0.32, headCy - r * 1.16);
        final wispPaint = Paint()
          ..color = config.hairColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.016
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(wisp1, wispPaint);
        canvas.drawPath(wisp2, wispPaint);
        break;
      case 'hair_short_curly':
        // Kısa sıkı kıvırcık erkek/çocuk saçı
        for (final offset in const [
          Offset(-0.78, -0.58),
          Offset(-0.54, -0.84),
          Offset(-0.22, -0.98),
          Offset(0.10, -1.00),
          Offset(0.42, -0.92),
          Offset(0.70, -0.72),
          Offset(0.84, -0.46),
          Offset(-0.84, -0.34),
        ]) {
          canvas.drawCircle(
            Offset(cx + r * offset.dx, headCy + r * offset.dy),
            r * 0.25,
            hairPaint,
          );
        }
        break;
      case 'hair_curtain':
        // Ortadan iki yana ayrık modern perde saç
        final leftCurtain = Path()
          ..moveTo(cx, headCy - r * 1.14)
          ..quadraticBezierTo(cx - r * 0.96, headCy - r * 1.16, cx - r * 1.02, headCy - r * 0.16)
          ..quadraticBezierTo(cx - r * 0.62, headCy - r * 0.42, cx - r * 0.08, headCy - r * 0.72)
          ..close();
        final rightCurtain = Path()
          ..moveTo(cx, headCy - r * 1.14)
          ..quadraticBezierTo(cx + r * 0.96, headCy - r * 1.16, cx + r * 1.02, headCy - r * 0.16)
          ..quadraticBezierTo(cx + r * 0.62, headCy - r * 0.42, cx + r * 0.08, headCy - r * 0.72)
          ..close();
        canvas.drawPath(leftCurtain, hairPaint);
        canvas.drawPath(rightCurtain, hairPaint);
        break;
      case 'hair_quiff':
        // Yukarı doğru fırça / enerjik kısa kesim
        final quiffPath = Path()
          ..moveTo(cx - r * 0.94, headCy - r * 0.26)
          ..quadraticBezierTo(cx - r * 0.96, headCy - r * 0.96, cx - r * 0.56, headCy - r * 1.26)
          ..quadraticBezierTo(cx, headCy - r * 1.48, cx + r * 0.56, headCy - r * 1.26)
          ..quadraticBezierTo(cx + r * 0.96, headCy - r * 0.96, cx + r * 0.94, headCy - r * 0.26)
          ..quadraticBezierTo(cx + r * 0.52, headCy - r * 0.72, cx, headCy - r * 0.72)
          ..quadraticBezierTo(cx - r * 0.52, headCy - r * 0.72, cx - r * 0.94, headCy - r * 0.26)
          ..close();
        canvas.drawPath(quiffPath, hairPaint);
        break;
      case 'hair_neat_side':
        // Görselde seçili olan temiz yana taranmış modern kısa kesim
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final neatPath = Path()
          ..moveTo(cx - r * 0.96, headCy - r * 0.18)
          ..quadraticBezierTo(cx - r * 0.98, headCy - r * 1.10, cx - r * 0.22, headCy - r * 1.16)
          ..quadraticBezierTo(cx + r * 0.68, headCy - r * 1.22, cx + r * 0.98, headCy - r * 0.20)
          ..quadraticBezierTo(cx + r * 0.80, headCy - r * 0.64, cx + r * 0.42, headCy - r * 0.74)
          ..quadraticBezierTo(cx - r * 0.10, headCy - r * 0.66, cx - r * 0.56, headCy - r * 0.76)
          ..quadraticBezierTo(cx - r * 0.82, headCy - r * 0.64, cx - r * 0.96, headCy - r * 0.18)
          ..close();
        canvas.drawPath(neatPath, hairPaint);
        final sweep1 = Path()
          ..moveTo(cx - r * 0.56, headCy - r * 0.98)
          ..quadraticBezierTo(cx, headCy - r * 1.08, cx + r * 0.64, headCy - r * 0.84);
        final sweep2 = Path()
          ..moveTo(cx - r * 0.42, headCy - r * 0.84)
          ..quadraticBezierTo(cx + r * 0.08, headCy - r * 0.92, cx + r * 0.62, headCy - r * 0.72);
        canvas.drawPath(sweep1, strandPaint);
        canvas.drawPath(sweep2, strandPaint);
        break;
      case 'hair_m_line':
        // Olgun M-tipi açık alın saç çizgisi
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final mPath = Path()
          ..moveTo(cx - r * 0.96, headCy - r * 0.14)
          ..quadraticBezierTo(cx - r * 0.98, headCy - r * 1.08, cx, headCy - r * 1.12)
          ..quadraticBezierTo(cx + r * 0.98, headCy - r * 1.08, cx + r * 0.96, headCy - r * 0.14)
          ..quadraticBezierTo(cx + r * 0.84, headCy - r * 0.52, cx + r * 0.66, headCy - r * 0.86)
          ..quadraticBezierTo(cx + r * 0.36, headCy - r * 0.94, cx, headCy - r * 0.68)
          ..quadraticBezierTo(cx - r * 0.36, headCy - r * 0.94, cx - r * 0.66, headCy - r * 0.86)
          ..quadraticBezierTo(cx - r * 0.84, headCy - r * 0.52, cx - r * 0.96, headCy - r * 0.14)
          ..close();
        canvas.drawPath(mPath, hairPaint);
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, headCy - r * 0.88), width: r * 0.96, height: r * 0.28),
          math.pi * 1.1,
          math.pi * 0.8,
          false,
          strandPaint,
        );
        break;
      case 'hair_island_tuft':
        // Şakakları açık, tepede ön tutamlı olgun stil
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        for (final sign in [-1.0, 1.0]) {
          final side = Path()
            ..moveTo(cx + sign * r * 0.96, headCy - r * 0.12)
            ..quadraticBezierTo(cx + sign * r * 1.04, headCy - r * 0.54, cx + sign * r * 0.84, headCy - r * 0.78)
            ..quadraticBezierTo(cx + sign * r * 0.72, headCy - r * 0.50, cx + sign * r * 0.86, headCy - r * 0.12)
            ..close();
          canvas.drawPath(side, hairPaint);
        }
        final tuftPath = Path()
          ..moveTo(cx - r * 0.34, headCy - r * 0.94)
          ..quadraticBezierTo(cx, headCy - r * 1.18, cx + r * 0.34, headCy - r * 0.94)
          ..quadraticBezierTo(cx, headCy - r * 0.72, cx - r * 0.34, headCy - r * 0.94)
          ..close();
        canvas.drawPath(tuftPath, hairPaint);
        canvas.drawLine(
          Offset(cx - r * 0.16, headCy - r * 0.96),
          Offset(cx + r * 0.16, headCy - r * 0.96),
          strandPaint,
        );
        break;
      case 'hair_swept_spiky':
        // Sağa yukarı taranmış dikenli modern kesim
        final sweptPath = Path()
          ..moveTo(cx - r * 0.96, headCy - r * 0.22)
          ..quadraticBezierTo(cx - r * 0.98, headCy - r * 1.02, cx - r * 0.42, headCy - r * 1.18)
          ..lineTo(cx - r * 0.18, headCy - r * 1.36)
          ..lineTo(cx + r * 0.06, headCy - r * 1.24)
          ..lineTo(cx + r * 0.36, headCy - r * 1.42)
          ..lineTo(cx + r * 0.54, headCy - r * 1.20)
          ..lineTo(cx + r * 0.86, headCy - r * 1.26)
          ..quadraticBezierTo(cx + r * 1.04, headCy - r * 0.78, cx + r * 0.96, headCy - r * 0.22)
          ..quadraticBezierTo(cx + r * 0.58, headCy - r * 0.68, cx, headCy - r * 0.68)
          ..quadraticBezierTo(cx - r * 0.58, headCy - r * 0.68, cx - r * 0.96, headCy - r * 0.22)
          ..close();
        canvas.drawPath(sweptPath, hairPaint);
        break;
      case 'hair_side_fringe':
        // Alnı çapraz örten katlı uzun yan perçem
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final fringePath = Path()
          ..moveTo(cx - r * 1.02, headCy - r * 0.06)
          ..quadraticBezierTo(cx - r * 1.04, headCy - r * 1.18, cx, headCy - r * 1.18)
          ..quadraticBezierTo(cx + r * 1.04, headCy - r * 1.18, cx + r * 1.02, headCy - r * 0.08)
          ..lineTo(cx + r * 0.76, headCy - r * 0.34)
          ..lineTo(cx + r * 0.54, headCy - r * 0.20)
          ..lineTo(cx + r * 0.24, headCy - r * 0.42)
          ..lineTo(cx - r * 0.10, headCy - r * 0.26)
          ..lineTo(cx - r * 0.46, headCy - r * 0.52)
          ..lineTo(cx - r * 0.78, headCy - r * 0.32)
          ..close();
        canvas.drawPath(fringePath, hairPaint);
        final diag = Path()
          ..moveTo(cx - r * 0.52, headCy - r * 0.96)
          ..quadraticBezierTo(cx + r * 0.12, headCy - r * 0.78, cx + r * 0.64, headCy - r * 0.40);
        canvas.drawPath(diag, strandPaint);
        break;
      case 'hair_faux_hawk':
        // Yanlar kısa, tam ortada öne/yukarı tek sivri tepe
        final fauxPath = Path()
          ..moveTo(cx - r * 0.94, headCy - r * 0.24)
          ..quadraticBezierTo(cx - r * 0.92, headCy - r * 0.98, cx - r * 0.36, headCy - r * 1.12)
          ..quadraticBezierTo(cx - r * 0.12, headCy - r * 1.38, cx, headCy - r * 1.46)
          ..quadraticBezierTo(cx + r * 0.12, headCy - r * 1.38, cx + r * 0.36, headCy - r * 1.12)
          ..quadraticBezierTo(cx + r * 0.92, headCy - r * 0.98, cx + r * 0.94, headCy - r * 0.24)
          ..quadraticBezierTo(cx + r * 0.56, headCy - r * 0.70, cx, headCy - r * 0.66)
          ..quadraticBezierTo(cx - r * 0.56, headCy - r * 0.70, cx - r * 0.94, headCy - r * 0.24)
          ..close();
        canvas.drawPath(fauxPath, hairPaint);
        break;
      case 'hair_caesar':
        // Sezar kesimi — alında temiz düz kısa kesim
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final caesarPath = Path()
          ..moveTo(cx - r * 0.96, headCy - r * 0.22)
          ..quadraticBezierTo(cx - r * 0.96, headCy - r * 1.14, cx, headCy - r * 1.14)
          ..quadraticBezierTo(cx + r * 0.96, headCy - r * 1.14, cx + r * 0.96, headCy - r * 0.22)
          ..lineTo(cx + r * 0.78, headCy - r * 0.56)
          ..lineTo(cx - r * 0.78, headCy - r * 0.56)
          ..close();
        canvas.drawPath(caesarPath, hairPaint);
        for (final dx in [-0.42, -0.14, 0.14, 0.42]) {
          canvas.drawLine(
            Offset(cx + r * dx, headCy - r * 0.72),
            Offset(cx + r * dx, headCy - r * 0.56),
            strandPaint,
          );
        }
        break;
      case 'hair_slick_back':
        // Hacimli geriye taranmış dik kesim
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final slickPath = Path()
          ..moveTo(cx - r * 0.96, headCy - r * 0.20)
          ..quadraticBezierTo(cx - r * 1.00, headCy - r * 1.16, cx - r * 0.44, headCy - r * 1.28)
          ..quadraticBezierTo(cx, headCy - r * 1.38, cx + r * 0.44, headCy - r * 1.28)
          ..quadraticBezierTo(cx + r * 1.00, headCy - r * 1.16, cx + r * 0.96, headCy - r * 0.20)
          ..quadraticBezierTo(cx + r * 0.72, headCy - r * 0.74, cx, headCy - r * 0.76)
          ..quadraticBezierTo(cx - r * 0.72, headCy - r * 0.74, cx - r * 0.96, headCy - r * 0.20)
          ..close();
        canvas.drawPath(slickPath, hairPaint);
        for (final dx in [-0.36, 0.0, 0.36]) {
          final line = Path()
            ..moveTo(cx + r * dx * 0.85, headCy - r * 0.84)
            ..quadraticBezierTo(cx + r * dx, headCy - r * 1.06, cx + r * dx * 0.75, headCy - r * 1.22);
          canvas.drawPath(line, strandPaint);
        }
        break;
      case 'hair_wavy_crop':
        // Kısa dalgalı kenarlı kesim
        final cropPath = Path()
          ..moveTo(cx - r * 0.98, headCy - r * 0.22)
          ..quadraticBezierTo(cx - r * 1.06, headCy - r * 0.78, cx - r * 0.70, headCy - r * 1.08)
          ..quadraticBezierTo(cx - r * 0.32, headCy - r * 1.24, cx, headCy - r * 1.18)
          ..quadraticBezierTo(cx + r * 0.32, headCy - r * 1.24, cx + r * 0.70, headCy - r * 1.08)
          ..quadraticBezierTo(cx + r * 1.06, headCy - r * 0.78, cx + r * 0.98, headCy - r * 0.22)
          ..quadraticBezierTo(cx + r * 0.62, headCy - r * 0.64, cx + r * 0.28, headCy - r * 0.60)
          ..quadraticBezierTo(cx, headCy - r * 0.74, cx - r * 0.28, headCy - r * 0.60)
          ..quadraticBezierTo(cx - r * 0.62, headCy - r * 0.64, cx - r * 0.98, headCy - r * 0.22)
          ..close();
        canvas.drawPath(cropPath, hairPaint);
        break;
      case 'hair_spiky_fringe':
        // Alına doğru sivri tutamlar inen kesim
        final spikyF = Path()
          ..moveTo(cx - r * 0.98, headCy - r * 0.16)
          ..quadraticBezierTo(cx - r * 1.02, headCy - r * 1.14, cx, headCy - r * 1.18)
          ..quadraticBezierTo(cx + r * 1.02, headCy - r * 1.14, cx + r * 0.98, headCy - r * 0.16)
          ..lineTo(cx + r * 0.72, headCy - r * 0.56)
          ..lineTo(cx + r * 0.50, headCy - r * 0.28)
          ..lineTo(cx + r * 0.24, headCy - r * 0.58)
          ..lineTo(cx, headCy - r * 0.24)
          ..lineTo(cx - r * 0.24, headCy - r * 0.58)
          ..lineTo(cx - r * 0.50, headCy - r * 0.28)
          ..lineTo(cx - r * 0.72, headCy - r * 0.56)
          ..close();
        canvas.drawPath(spikyF, hairPaint);
        break;
      case 'hair_shaggy':
        // Yüzü çerçeveleyen çene hizası katlı orta uzun saç
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final shaggyFront = Path()
          ..moveTo(cx - r * 1.06, headCy + r * 0.34)
          ..quadraticBezierTo(cx - r * 1.12, headCy - r * 1.14, cx, headCy - r * 1.18)
          ..quadraticBezierTo(cx + r * 1.12, headCy - r * 1.14, cx + r * 1.06, headCy + r * 0.34)
          ..quadraticBezierTo(cx + r * 0.88, headCy + r * 0.62, cx + r * 0.76, headCy + r * 0.72)
          ..quadraticBezierTo(cx + r * 0.90, headCy + r * 0.10, cx + r * 0.76, headCy - r * 0.42)
          ..lineTo(cx + r * 0.32, headCy - r * 0.24)
          ..lineTo(cx + r * 0.04, headCy - r * 0.56)
          ..lineTo(cx - r * 0.28, headCy - r * 0.28)
          ..lineTo(cx - r * 0.76, headCy - r * 0.42)
          ..quadraticBezierTo(cx - r * 0.90, headCy + r * 0.10, cx - r * 0.76, headCy + r * 0.72)
          ..quadraticBezierTo(cx - r * 0.88, headCy + r * 0.62, cx - r * 1.06, headCy + r * 0.34)
          ..close();
        canvas.drawPath(shaggyFront, hairPaint);
        for (final sign in [-1.0, 1.0]) {
          final lock = Path()
            ..moveTo(cx + sign * r * 0.88, headCy - r * 0.52)
            ..quadraticBezierTo(cx + sign * r * 0.98, headCy + r * 0.05, cx + sign * r * 0.84, headCy + r * 0.54);
          canvas.drawPath(lock, strandPaint);
        }
        break;
      case 'hair_messy_fringe':
        // Alna dökülen çok katlı dağınık genç saçı
        final messyPath = Path()
          ..moveTo(cx - r * 1.04, headCy - r * 0.10)
          ..lineTo(cx - r * 1.10, headCy - r * 0.56)
          ..lineTo(cx - r * 0.92, headCy - r * 0.84)
          ..lineTo(cx - r * 0.82, headCy - r * 1.10)
          ..lineTo(cx - r * 0.42, headCy - r * 1.14)
          ..lineTo(cx - r * 0.12, headCy - r * 1.28)
          ..lineTo(cx + r * 0.18, headCy - r * 1.18)
          ..lineTo(cx + r * 0.56, headCy - r * 1.24)
          ..lineTo(cx + r * 0.86, headCy - r * 1.02)
          ..lineTo(cx + r * 1.08, headCy - r * 0.62)
          ..lineTo(cx + r * 1.04, headCy - r * 0.10)
          ..lineTo(cx + r * 0.76, headCy - r * 0.44)
          ..lineTo(cx + r * 0.54, headCy - r * 0.24)
          ..lineTo(cx + r * 0.30, headCy - r * 0.48)
          ..lineTo(cx + r * 0.04, headCy - r * 0.22)
          ..lineTo(cx - r * 0.22, headCy - r * 0.48)
          ..lineTo(cx - r * 0.48, headCy - r * 0.24)
          ..lineTo(cx - r * 0.74, headCy - r * 0.46)
          ..close();
        canvas.drawPath(messyPath, hairPaint);
        break;
      case 'hair_pixie':
        // Zarif yandan taranmış kısa kadın pixie kesimi
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final pixiePath = Path()
          ..moveTo(cx - r * 0.98, headCy - r * 0.14)
          ..quadraticBezierTo(cx - r * 1.02, headCy - r * 1.16, cx, headCy - r * 1.16)
          ..quadraticBezierTo(cx + r * 1.04, headCy - r * 1.14, cx + r * 0.98, headCy - r * 0.08)
          ..quadraticBezierTo(cx + r * 0.62, headCy - r * 0.56, cx - r * 0.32, headCy - r * 0.42)
          ..quadraticBezierTo(cx - r * 0.72, headCy - r * 0.64, cx - r * 0.98, headCy - r * 0.14)
          ..close();
        canvas.drawPath(pixiePath, hairPaint);
        final pixieLine = Path()
          ..moveTo(cx - r * 0.46, headCy - r * 0.96)
          ..quadraticBezierTo(cx + r * 0.14, headCy - r * 0.92, cx + r * 0.72, headCy - r * 0.52);
        canvas.drawPath(pixieLine, strandPaint);
        break;
      case 'hair_asym_bob':
        // Ortadan ayrık, yanları sivri uçlu katlı kısa bob
        final asymFront = Path()
          ..moveTo(cx, headCy - r * 1.16)
          ..quadraticBezierTo(cx - r * 1.06, headCy - r * 1.16, cx - r * 1.08, headCy + r * 0.16)
          ..lineTo(cx - r * 0.82, headCy + r * 0.46)
          ..quadraticBezierTo(cx - r * 0.86, headCy - r * 0.18, cx - r * 0.10, headCy - r * 0.68)
          ..lineTo(cx, headCy - r * 0.86)
          ..lineTo(cx + r * 0.10, headCy - r * 0.68)
          ..quadraticBezierTo(cx + r * 0.86, headCy - r * 0.18, cx + r * 0.82, headCy + r * 0.46)
          ..lineTo(cx + r * 1.08, headCy + r * 0.16)
          ..quadraticBezierTo(cx + r * 1.06, headCy - r * 1.16, cx, headCy - r * 1.16)
          ..close();
        canvas.drawPath(asymFront, hairPaint);
        break;
      case 'hair_wavy_bob':
        // Yandan ayrık kabarık dalgalı bob
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final wavyBob = Path()
          ..moveTo(cx - r * 1.06, headCy + r * 0.04)
          ..quadraticBezierTo(cx - r * 1.16, headCy - r * 1.08, cx - r * 0.24, headCy - r * 1.18)
          ..quadraticBezierTo(cx + r * 0.72, headCy - r * 1.24, cx + r * 1.08, headCy - r * 0.06)
          ..quadraticBezierTo(cx + r * 0.66, headCy - r * 0.54, cx + r * 0.12, headCy - r * 0.46)
          ..quadraticBezierTo(cx - r * 0.30, headCy - r * 0.82, cx - r * 0.68, headCy - r * 0.54)
          ..quadraticBezierTo(cx - r * 0.92, headCy - r * 0.34, cx - r * 1.06, headCy + r * 0.04)
          ..close();
        canvas.drawPath(wavyBob, hairPaint);
        final waveLine = Path()
          ..moveTo(cx - r * 0.26, headCy - r * 1.02)
          ..quadraticBezierTo(cx + r * 0.34, headCy - r * 0.96, cx + r * 0.78, headCy - r * 0.48);
        canvas.drawPath(waveLine, strandPaint);
        break;
      case 'hair_wispy_bob':
        // İnce tüy gibi kahküllü bob
        final wispy = Path()
          ..moveTo(cx - r * 1.04, headCy - r * 0.02)
          ..quadraticBezierTo(cx - r * 1.04, headCy - r * 1.16, cx, headCy - r * 1.16)
          ..quadraticBezierTo(cx + r * 1.04, headCy - r * 1.16, cx + r * 1.04, headCy - r * 0.02)
          ..lineTo(cx + r * 0.76, headCy - r * 0.42)
          ..lineTo(cx + r * 0.54, headCy - r * 0.24)
          ..lineTo(cx + r * 0.32, headCy - r * 0.46)
          ..lineTo(cx + r * 0.06, headCy - r * 0.22)
          ..lineTo(cx - r * 0.18, headCy - r * 0.46)
          ..lineTo(cx - r * 0.46, headCy - r * 0.24)
          ..lineTo(cx - r * 0.74, headCy - r * 0.44)
          ..close();
        canvas.drawPath(wispy, hairPaint);
        break;
      case 'hair_long_side_wave':
      case 'hair_layered_medium':
      case 'hair_side_swept_wave':
        // Yumuşak yan perçemli uzun/orta kadın ön saçı
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final sideWave = Path()
          ..moveTo(cx - r * 1.04, headCy - r * 0.06)
          ..quadraticBezierTo(cx - r * 1.04, headCy - r * 1.18, cx + r * 0.10, headCy - r * 1.16)
          ..quadraticBezierTo(cx + r * 1.06, headCy - r * 1.14, cx + r * 1.04, headCy - r * 0.06)
          ..quadraticBezierTo(cx + r * 0.72, headCy - r * 0.62, cx + r * 0.32, headCy - r * 0.72)
          ..quadraticBezierTo(cx - r * 0.18, headCy - r * 0.38, cx - r * 0.84, headCy - r * 0.34)
          ..close();
        canvas.drawPath(sideWave, hairPaint);
        final sweep = Path()
          ..moveTo(cx + r * 0.32, headCy - r * 0.96)
          ..quadraticBezierTo(cx - r * 0.22, headCy - r * 0.82, cx - r * 0.76, headCy - r * 0.44);
        canvas.drawPath(sweep, strandPaint);
        break;
      case 'hair_sleek_long':
      case 'hair_long_curls':
        // Ortadan/hafif yandan ayrık dolgun uzun ön saç
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final sleekFront = Path()
          ..moveTo(cx - r * 1.05, headCy + r * 0.06)
          ..quadraticBezierTo(cx - r * 1.05, headCy - r * 1.18, cx, headCy - r * 1.16)
          ..quadraticBezierTo(cx + r * 1.05, headCy - r * 1.18, cx + r * 1.05, headCy + r * 0.06)
          ..quadraticBezierTo(cx + r * 0.76, headCy - r * 0.56, cx, headCy - r * 0.76)
          ..quadraticBezierTo(cx - r * 0.76, headCy - r * 0.56, cx - r * 1.05, headCy + r * 0.06)
          ..close();
        canvas.drawPath(sleekFront, hairPaint);
        for (final sign in [-1.0, 1.0]) {
          final curve = Path()
            ..moveTo(cx + sign * r * 0.08, headCy - r * 0.96)
            ..quadraticBezierTo(cx + sign * r * 0.64, headCy - r * 0.84, cx + sign * r * 0.92, headCy - r * 0.28);
          canvas.drawPath(curve, strandPaint);
        }
        break;
      case 'hair_pulled_back_long':
        // Alnı tamamen açık geriye taranmış uzun saç
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final pulled = Path()
          ..moveTo(cx - r * 1.02, headCy - r * 0.16)
          ..quadraticBezierTo(cx - r * 1.02, headCy - r * 1.18, cx, headCy - r * 1.18)
          ..quadraticBezierTo(cx + r * 1.02, headCy - r * 1.18, cx + r * 1.02, headCy - r * 0.16)
          ..quadraticBezierTo(cx + r * 0.84, headCy - r * 0.80, cx, headCy - r * 0.86)
          ..quadraticBezierTo(cx - r * 0.84, headCy - r * 0.80, cx - r * 1.02, headCy - r * 0.16)
          ..close();
        canvas.drawPath(pulled, hairPaint);
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, headCy - r * 0.74), width: r * 1.50, height: r * 0.55),
          math.pi * 1.15,
          math.pi * 0.70,
          false,
          strandPaint,
        );
        break;
      case 'hair_long_straight_bangs':
        // Büyük önizlemedeki düz kahküllü (hafif aralıklı) uzun düz saç
        final strandPaint = _hairStrandPaint(w, strokeFactor: 0.011);
        final bangsPath = Path()
          ..moveTo(cx - r * 1.06, headCy + r * 0.02)
          ..quadraticBezierTo(cx - r * 1.04, headCy - r * 1.18, cx, headCy - r * 1.16)
          ..quadraticBezierTo(cx + r * 1.04, headCy - r * 1.18, cx + r * 1.06, headCy + r * 0.02)
          ..lineTo(cx + r * 0.84, headCy - r * 0.30)
          ..lineTo(cx + r * 0.56, headCy - r * 0.32)
          ..lineTo(cx + r * 0.48, headCy - r * 0.44)
          ..lineTo(cx + r * 0.40, headCy - r * 0.32)
          ..lineTo(cx + r * 0.06, headCy - r * 0.32)
          ..lineTo(cx, headCy - r * 0.46)
          ..lineTo(cx - r * 0.06, headCy - r * 0.32)
          ..lineTo(cx - r * 0.42, headCy - r * 0.32)
          ..lineTo(cx - r * 0.50, headCy - r * 0.44)
          ..lineTo(cx - r * 0.58, headCy - r * 0.32)
          ..lineTo(cx - r * 0.84, headCy - r * 0.30)
          ..close();
        canvas.drawPath(bangsPath, hairPaint);
        for (final dx in [-0.62, -0.26, 0.26, 0.62]) {
          canvas.drawLine(
            Offset(cx + r * dx, headCy - r * 0.88),
            Offset(cx + r * dx * 1.04, headCy - r * 0.36),
            strandPaint,
          );
        }
        break;
      case 'hair_curly':
        for (final offset in const [
          Offset(-0.75, -0.65),
          Offset(-0.40, -0.95),
          Offset(0.0, -1.05),
          Offset(0.40, -0.95),
          Offset(0.75, -0.65),
        ]) {
          canvas.drawCircle(
            Offset(cx + r * offset.dx, headCy + r * offset.dy),
            r * 0.35,
            hairPaint,
          );
        }
        break;
      case 'hair_bob':
        final path = Path()
          ..moveTo(cx - r * 1.04, headCy - r * 0.10)
          ..quadraticBezierTo(cx - r * 0.95, headCy - r * 1.18, cx, headCy - r * 1.14)
          ..quadraticBezierTo(cx + r * 0.95, headCy - r * 1.18, cx + r * 1.04, headCy - r * 0.10)
          ..lineTo(cx + r * 0.72, headCy - r * 0.52)
          ..lineTo(cx - r * 0.72, headCy - r * 0.52)
          ..close();
        canvas.drawPath(path, hairPaint);
        break;
      case 'hair_spiky':
        final path = Path()
          ..moveTo(cx - r * 1.0, headCy - r * 0.22)
          ..quadraticBezierTo(cx - r * 1.0, headCy - r * 1.15, cx - r * 0.25, headCy - r * 1.20)
          ..lineTo(cx - r * 0.05, headCy - r * 1.35)
          ..lineTo(cx + r * 0.22, headCy - r * 1.18)
          ..quadraticBezierTo(cx + r * 1.0, headCy - r * 1.15, cx + r * 1.0, headCy - r * 0.22)
          ..quadraticBezierTo(cx + r * 0.45, headCy - r * 0.70, cx, headCy - r * 0.55)
          ..quadraticBezierTo(cx - r * 0.45, headCy - r * 0.72, cx - r * 1.0, headCy - r * 0.22)
          ..close();
        canvas.drawPath(path, hairPaint);
        break;
      default: // hair_short
        final path = Path()
          ..moveTo(cx - r * 0.98, headCy - r * 0.25)
          ..quadraticBezierTo(cx - r * 0.98, headCy - r * 1.18, cx, headCy - r * 1.15)
          ..quadraticBezierTo(cx + r * 0.98, headCy - r * 1.18, cx + r * 0.98, headCy - r * 0.25)
          ..quadraticBezierTo(cx + r * 0.5, headCy - r * 0.72, cx - r * 0.15, headCy - r * 0.62)
          ..quadraticBezierTo(cx - r * 0.65, headCy - r * 0.72, cx - r * 0.98, headCy - r * 0.25)
          ..close();
        canvas.drawPath(path, hairPaint);
    }
  }

  void _drawAccessory(
    Canvas canvas,
    double w,
    double h,
    double cx,
    double headCy,
    double r,
  ) {
    final accPaint = Paint()..color = config.accessoryColor;
    final eyeY = headCy - r * 0.06;
    final dx = r * 0.40;

    switch (config.accessoryId) {
      case 'acc_glasses':
      case 'acc_sunglasses':
        final isSun = config.accessoryId == 'acc_sunglasses';
        final stroke = Paint()
          ..color = config.accessoryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.022;
        final fill = Paint()
          ..color = isSun
              ? config.accessoryColor.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.25);
        final left = Rect.fromCenter(center: Offset(cx - dx, eyeY), width: w * 0.16, height: w * 0.13);
        final right = Rect.fromCenter(center: Offset(cx + dx, eyeY), width: w * 0.16, height: w * 0.13);
        canvas.drawRRect(RRect.fromRectAndRadius(left, Radius.circular(w * 0.045)), fill);
        canvas.drawRRect(RRect.fromRectAndRadius(right, Radius.circular(w * 0.045)), fill);
        canvas.drawRRect(RRect.fromRectAndRadius(left, Radius.circular(w * 0.045)), stroke);
        canvas.drawRRect(RRect.fromRectAndRadius(right, Radius.circular(w * 0.045)), stroke);
        canvas.drawLine(Offset(left.right, eyeY), Offset(right.left, eyeY), stroke);
        break;
      case 'acc_cap':
        final capRect = Rect.fromCenter(
          center: Offset(cx, headCy - r * 0.35),
          width: r * 2.12,
          height: r * 1.68,
        );
        canvas.drawArc(capRect, 3.14, 3.14, true, accPaint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx + r * 0.22, headCy - r * 0.44),
              width: r * 1.85,
              height: r * 0.26,
            ),
            Radius.circular(r * 0.13),
          ),
          Paint()..color = config.clothingColor,
        );
        break;
      case 'acc_crown':
        final crownPaint = Paint()..color = const Color(0xFFF59E0B);
        final crownPath = Path()
          ..moveTo(cx - r * 0.58, headCy - r * 0.92)
          ..lineTo(cx - r * 0.45, headCy - r * 1.42)
          ..lineTo(cx - r * 0.18, headCy - r * 1.12)
          ..lineTo(cx, headCy - r * 1.52)
          ..lineTo(cx + r * 0.18, headCy - r * 1.12)
          ..lineTo(cx + r * 0.45, headCy - r * 1.42)
          ..lineTo(cx + r * 0.58, headCy - r * 0.92)
          ..close();
        canvas.drawPath(crownPath, crownPaint);
        break;
      case 'acc_earrings':
        canvas.drawCircle(Offset(cx - r * 0.98, headCy + h * 0.068), w * 0.025, accPaint);
        canvas.drawCircle(Offset(cx + r * 0.98, headCy + h * 0.068), w * 0.025, accPaint);
        break;
      case 'acc_bow':
        final bx = cx + r * 0.56;
        final by = headCy - r * 0.85;
        canvas.drawOval(Rect.fromCenter(center: Offset(bx - w * 0.04, by), width: w * 0.08, height: w * 0.055), accPaint);
        canvas.drawOval(Rect.fromCenter(center: Offset(bx + w * 0.04, by), width: w * 0.08, height: w * 0.055), accPaint);
        canvas.drawCircle(Offset(bx, by), w * 0.022, Paint()..color = Colors.white);
        break;
      case 'acc_round_glasses':
        final stroke = Paint()
          ..color = config.accessoryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.018;
        final fill = Paint()..color = Colors.white.withValues(alpha: 0.25);
        final glassR = w * 0.075;
        canvas.drawCircle(Offset(cx - dx, eyeY), glassR, fill);
        canvas.drawCircle(Offset(cx + dx, eyeY), glassR, fill);
        canvas.drawCircle(Offset(cx - dx, eyeY), glassR, stroke);
        canvas.drawCircle(Offset(cx + dx, eyeY), glassR, stroke);
        canvas.drawLine(
          Offset(cx - dx + glassR, eyeY),
          Offset(cx + dx - glassR, eyeY),
          stroke,
        );
        canvas.drawLine(
          Offset(cx - dx - glassR, eyeY),
          Offset(cx - r * 0.94, eyeY - h * 0.01),
          stroke,
        );
        canvas.drawLine(
          Offset(cx + dx + glassR, eyeY),
          Offset(cx + r * 0.94, eyeY - h * 0.01),
          stroke,
        );
        break;
      case 'acc_star_glasses':
        final starFill = Paint()..color = config.accessoryColor.withValues(alpha: 0.35);
        final starStroke = Paint()
          ..color = config.accessoryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.018
          ..strokeJoin = StrokeJoin.round;
        _drawMiniStar(canvas, Offset(cx - dx, eyeY), w * 0.095, starFill);
        _drawMiniStar(canvas, Offset(cx + dx, eyeY), w * 0.095, starFill);
        _drawMiniStar(canvas, Offset(cx - dx, eyeY), w * 0.095, starStroke);
        _drawMiniStar(canvas, Offset(cx + dx, eyeY), w * 0.095, starStroke);
        canvas.drawLine(
          Offset(cx - dx + w * 0.055, eyeY),
          Offset(cx + dx - w * 0.055, eyeY),
          starStroke,
        );
        break;
      case 'acc_beanie':
        final beanieRect = Rect.fromCenter(
          center: Offset(cx, headCy - r * 0.42),
          width: r * 2.16,
          height: r * 1.72,
        );
        canvas.drawArc(beanieRect, math.pi, math.pi, true, accPaint);
        canvas.drawCircle(
          Offset(cx, headCy - r * 1.34),
          r * 0.22,
          accPaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx, headCy - r * 0.48),
              width: r * 2.24,
              height: r * 0.34,
            ),
            Radius.circular(r * 0.16),
          ),
          accPaint,
        );
        final cuffLine = Paint()
          ..color = Colors.white.withValues(alpha: 0.28)
          ..strokeWidth = w * 0.012;
        for (final offset in [-0.72, -0.36, 0.0, 0.36, 0.72]) {
          canvas.drawLine(
            Offset(cx + r * offset, headCy - r * 0.62),
            Offset(cx + r * offset, headCy - r * 0.34),
            cuffLine,
          );
        }
        break;
      case 'acc_headphones':
        final bandPaint = Paint()
          ..color = config.accessoryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.034
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(cx, headCy - r * 0.04),
            width: r * 2.24,
            height: r * 2.24,
          ),
          math.pi,
          math.pi,
          false,
          bandPaint,
        );
        final padOuter = Paint()..color = config.accessoryColor;
        final padInner = Paint()..color = const Color(0xFF1E293B);
        for (final sign in [-1.0, 1.0]) {
          final px = cx + sign * r * 1.06;
          final py = headCy + h * 0.01;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(px, py),
                width: w * 0.078,
                height: h * 0.15,
              ),
              Radius.circular(w * 0.036),
            ),
            padOuter,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(px - sign * w * 0.018, py),
                width: w * 0.032,
                height: h * 0.115,
              ),
              Radius.circular(w * 0.016),
            ),
            padInner,
          );
        }
        break;
      case 'acc_headband':
        final bandStroke = Paint()
          ..color = config.accessoryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.034
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(cx, headCy - r * 0.12),
            width: r * 2.02,
            height: r * 1.94,
          ),
          math.pi * 1.12,
          math.pi * 0.76,
          false,
          bandStroke,
        );
        break;
      case 'acc_cat_ears':
        final bandStroke = Paint()
          ..color = config.accessoryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.022;
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(cx, headCy - r * 0.10),
            width: r * 2.04,
            height: r * 1.98,
          ),
          math.pi * 1.15,
          math.pi * 0.70,
          false,
          bandStroke,
        );
        final innerEarPaint = Paint()..color = const Color(0xFFF9A8D4);
        for (final sign in [-1.0, 1.0]) {
          final outer = Path()
            ..moveTo(cx + sign * r * 0.28, headCy - r * 0.96)
            ..lineTo(cx + sign * r * 0.68, headCy - r * 1.44)
            ..lineTo(cx + sign * r * 0.84, headCy - r * 0.78)
            ..close();
          final inner = Path()
            ..moveTo(cx + sign * r * 0.42, headCy - r * 0.96)
            ..lineTo(cx + sign * r * 0.65, headCy - r * 1.28)
            ..lineTo(cx + sign * r * 0.74, headCy - r * 0.86)
            ..close();
          canvas.drawPath(outer, accPaint);
          canvas.drawPath(inner, innerEarPaint);
        }
        break;
      case 'acc_tiara':
        final silverStroke = Paint()
          ..color = const Color(0xFFE2E8F0)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.022
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round;
        final tiaraPath = Path()
          ..moveTo(cx - r * 0.62, headCy - r * 0.92)
          ..quadraticBezierTo(cx - r * 0.36, headCy - r * 1.26, cx - r * 0.22, headCy - r * 1.08)
          ..lineTo(cx, headCy - r * 1.44)
          ..lineTo(cx + r * 0.22, headCy - r * 1.08)
          ..quadraticBezierTo(cx + r * 0.36, headCy - r * 1.26, cx + r * 0.62, headCy - r * 0.92);
        canvas.drawPath(tiaraPath, silverStroke);
        final gemPath = Path()
          ..moveTo(cx, headCy - r * 1.32)
          ..lineTo(cx + r * 0.10, headCy - r * 1.15)
          ..lineTo(cx, headCy - r * 1.00)
          ..lineTo(cx - r * 0.10, headCy - r * 1.15)
          ..close();
        canvas.drawPath(gemPath, accPaint);
        canvas.drawCircle(Offset(cx - r * 0.36, headCy - r * 1.08), w * 0.016, accPaint);
        canvas.drawCircle(Offset(cx + r * 0.36, headCy - r * 1.08), w * 0.016, accPaint);
        break;
      case 'acc_bowtie':
        final by = h * 0.755;
        final leftWing = Path()
          ..moveTo(cx, by)
          ..lineTo(cx - w * 0.095, by - h * 0.048)
          ..lineTo(cx - w * 0.095, by + h * 0.048)
          ..close();
        final rightWing = Path()
          ..moveTo(cx, by)
          ..lineTo(cx + w * 0.095, by - h * 0.048)
          ..lineTo(cx + w * 0.095, by + h * 0.048)
          ..close();
        canvas.drawPath(leftWing, accPaint);
        canvas.drawPath(rightWing, accPaint);
        canvas.drawCircle(Offset(cx, by), w * 0.026, accPaint);
        canvas.drawCircle(
          Offset(cx, by),
          w * 0.012,
          Paint()..color = Colors.white.withValues(alpha: 0.45),
        );
        break;
      case 'acc_bandana':
        final bandanaPath = Path()
          ..moveTo(cx - r * 0.98, headCy - r * 0.42)
          ..quadraticBezierTo(cx, headCy - r * 0.72, cx + r * 0.98, headCy - r * 0.42)
          ..lineTo(cx + r * 0.94, headCy - r * 0.68)
          ..quadraticBezierTo(cx, headCy - r * 0.96, cx - r * 0.94, headCy - r * 0.68)
          ..close();
        canvas.drawPath(bandanaPath, accPaint);
        final knotTail1 = Path()
          ..moveTo(cx + r * 0.92, headCy - r * 0.52)
          ..lineTo(cx + r * 1.24, headCy - r * 0.36)
          ..lineTo(cx + r * 1.14, headCy - r * 0.24)
          ..close();
        final knotTail2 = Path()
          ..moveTo(cx + r * 0.92, headCy - r * 0.50)
          ..lineTo(cx + r * 1.18, headCy - r * 0.16)
          ..lineTo(cx + r * 1.04, headCy - r * 0.14)
          ..close();
        canvas.drawPath(knotTail1, accPaint);
        canvas.drawPath(knotTail2, accPaint);
        canvas.drawCircle(Offset(cx + r * 0.94, headCy - r * 0.52), w * 0.025, accPaint);
        break;
      case 'acc_party_hat':
        final hatPath = Path()
          ..moveTo(cx - r * 0.46, headCy - r * 0.90)
          ..lineTo(cx, headCy - r * 1.56)
          ..lineTo(cx + r * 0.46, headCy - r * 0.90)
          ..close();
        canvas.drawPath(hatPath, accPaint);
        final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
        canvas.drawCircle(Offset(cx - r * 0.12, headCy - r * 1.06), w * 0.016, dotPaint);
        canvas.drawCircle(Offset(cx + r * 0.15, headCy - r * 1.02), w * 0.016, dotPaint);
        canvas.drawCircle(Offset(cx, headCy - r * 1.24), w * 0.015, dotPaint);
        canvas.drawCircle(
          Offset(cx, headCy - r * 1.56),
          w * 0.032,
          Paint()..color = const Color(0xFFFDE047),
        );
        break;
      case 'acc_stethoscope':
        final tubePaint = Paint()
          ..color = const Color(0xFF334155)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.022
          ..strokeCap = StrokeCap.round;
        // Boyundan aşağı iki yana inen stetoskop borusu
        final stethPath = Path()
          ..moveTo(cx - w * 0.10, h * 0.71)
          ..quadraticBezierTo(cx - w * 0.14, h * 0.84, cx - w * 0.11, h * 0.92);
        final stethRight = Path()
          ..moveTo(cx + w * 0.10, h * 0.71)
          ..quadraticBezierTo(cx + w * 0.15, h * 0.84, cx + w * 0.12, h * 0.90);
        canvas.drawPath(stethPath, tubePaint);
        canvas.drawPath(stethRight, tubePaint);
        // Dinleme başlığı (sol)
        canvas.drawCircle(Offset(cx - w * 0.11, h * 0.93), w * 0.032, Paint()..color = const Color(0xFF94A3B8));
        canvas.drawCircle(Offset(cx - w * 0.11, h * 0.93), w * 0.018, accPaint);
        // Kulaklık ucu (sağ)
        canvas.drawCircle(Offset(cx + w * 0.12, h * 0.91), w * 0.018, accPaint);
        break;
      case 'acc_grad_cap':
        // Kep başlığı
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, headCy - r * 0.96), width: r * 1.38, height: r * 0.34),
            Radius.circular(r * 0.08),
          ),
          accPaint,
        );
        // Dörtgen üst tabla
        final boardPath = Path()
          ..moveTo(cx, headCy - r * 1.46)
          ..lineTo(cx + r * 1.15, headCy - r * 1.12)
          ..lineTo(cx, headCy - r * 0.82)
          ..lineTo(cx - r * 1.15, headCy - r * 1.12)
          ..close();
        canvas.drawPath(boardPath, accPaint);
        // Altın püskül
        final tasselPaint = Paint()
          ..color = const Color(0xFFF59E0B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.016
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(cx, headCy - r * 1.12), Offset(cx + r * 0.88, headCy - r * 1.04), tasselPaint);
        canvas.drawLine(Offset(cx + r * 0.88, headCy - r * 1.04), Offset(cx + r * 0.92, headCy - r * 0.62), tasselPaint);
        canvas.drawCircle(Offset(cx + r * 0.92, headCy - r * 0.58), w * 0.022, Paint()..color = const Color(0xFFF59E0B));
        break;
      case 'acc_chef_hat':
        final chefWhite = Paint()..color = const Color(0xFFF8FAFC);
        final chefOutline = Paint()
          ..color = const Color(0xFF94A3B8).withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.012;
        // Kabarık üst bulutlar
        for (final pos in [
          Offset(cx - r * 0.52, headCy - r * 1.20),
          Offset(cx, headCy - r * 1.34),
          Offset(cx + r * 0.52, headCy - r * 1.20),
        ]) {
          canvas.drawCircle(pos, r * 0.42, chefWhite);
          canvas.drawCircle(pos, r * 0.42, chefOutline);
        }
        // Şapka gövdesi
        final bandRect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, headCy - r * 0.94), width: r * 1.48, height: r * 0.44),
          Radius.circular(r * 0.10),
        );
        canvas.drawRRect(bandRect, chefWhite);
        canvas.drawRRect(bandRect, chefOutline);
        // Renkli şerit
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, headCy - r * 0.80), width: r * 1.50, height: r * 0.14),
            Radius.circular(r * 0.06),
          ),
          accPaint,
        );
        break;
      case 'acc_fedora':
        // Klasik fötr şapka
        final crownPath = Path()
          ..moveTo(cx - r * 0.78, headCy - r * 0.74)
          ..lineTo(cx - r * 0.62, headCy - r * 1.38)
          ..quadraticBezierTo(cx, headCy - r * 1.28, cx + r * 0.62, headCy - r * 1.38)
          ..lineTo(cx + r * 0.78, headCy - r * 0.74)
          ..close();
        canvas.drawPath(crownPath, accPaint);
        // Şapka kurdelesi
        canvas.drawRect(
          Rect.fromCenter(center: Offset(cx, headCy - r * 0.84), width: r * 1.50, height: r * 0.14),
          Paint()..color = Colors.white.withValues(alpha: 0.75),
        );
        // Geniş siperlik
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, headCy - r * 0.72), width: r * 2.38, height: r * 0.34),
          accPaint,
        );
        break;
      case 'acc_officer_cap':
        // Kaptan / memur şapkası üstü
        final topPath = Path()
          ..moveTo(cx - r * 0.88, headCy - r * 0.78)
          ..lineTo(cx - r * 1.02, headCy - r * 1.24)
          ..quadraticBezierTo(cx, headCy - r * 1.44, cx + r * 1.02, headCy - r * 1.24)
          ..lineTo(cx + r * 0.88, headCy - r * 0.78)
          ..close();
        canvas.drawPath(topPath, accPaint);
        // Koyu siperlik
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, headCy - r * 0.72), width: r * 1.92, height: r * 0.22),
            Radius.circular(r * 0.11),
          ),
          Paint()..color = const Color(0xFF0F172A),
        );
        // Altın şerit ve amblem
        canvas.drawRect(
          Rect.fromCenter(center: Offset(cx, headCy - r * 0.84), width: r * 1.76, height: r * 0.09),
          Paint()..color = const Color(0xFFF59E0B),
        );
        _drawMiniStar(
          canvas,
          Offset(cx, headCy - r * 1.12),
          w * 0.032,
          Paint()..color = const Color(0xFFF59E0B),
        );
        break;
      case 'acc_turban':
        // Katlı sarık / türban
        final turbanBase = Path()
          ..moveTo(cx - r * 1.04, headCy - r * 0.36)
          ..quadraticBezierTo(cx - r * 1.16, headCy - r * 1.28, cx, headCy - r * 1.46)
          ..quadraticBezierTo(cx + r * 1.16, headCy - r * 1.28, cx + r * 1.04, headCy - r * 0.36)
          ..quadraticBezierTo(cx, headCy - r * 0.66, cx - r * 1.04, headCy - r * 0.36)
          ..close();
        canvas.drawPath(turbanBase, accPaint);
        final foldStroke = Paint()
          ..color = Colors.white.withValues(alpha: 0.32)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.014
          ..strokeCap = StrokeCap.round;
        final fold1 = Path()
          ..moveTo(cx - r * 0.88, headCy - r * 0.54)
          ..quadraticBezierTo(cx - r * 0.10, headCy - r * 1.18, cx + r * 0.72, headCy - r * 1.06);
        final fold2 = Path()
          ..moveTo(cx + r * 0.88, headCy - r * 0.54)
          ..quadraticBezierTo(cx + r * 0.10, headCy - r * 1.18, cx - r * 0.72, headCy - r * 1.06);
        canvas.drawPath(fold1, foldStroke);
        canvas.drawPath(fold2, foldStroke);
        break;
      case 'acc_rect_glasses':
        final stroke = Paint()
          ..color = config.accessoryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.017;
        final fill = Paint()..color = Colors.white.withValues(alpha: 0.24);
        final leftR = Rect.fromCenter(center: Offset(cx - dx, eyeY), width: w * 0.165, height: w * 0.105);
        final rightR = Rect.fromCenter(center: Offset(cx + dx, eyeY), width: w * 0.165, height: w * 0.105);
        canvas.drawRRect(RRect.fromRectAndRadius(leftR, Radius.circular(w * 0.022)), fill);
        canvas.drawRRect(RRect.fromRectAndRadius(rightR, Radius.circular(w * 0.022)), fill);
        canvas.drawRRect(RRect.fromRectAndRadius(leftR, Radius.circular(w * 0.022)), stroke);
        canvas.drawRRect(RRect.fromRectAndRadius(rightR, Radius.circular(w * 0.022)), stroke);
        canvas.drawLine(Offset(leftR.right, eyeY - h * 0.01), Offset(rightR.left, eyeY - h * 0.01), stroke);
        canvas.drawLine(Offset(leftR.left, eyeY - h * 0.015), Offset(cx - r * 0.94, eyeY - h * 0.015), stroke);
        canvas.drawLine(Offset(rightR.right, eyeY - h * 0.015), Offset(cx + r * 0.94, eyeY - h * 0.015), stroke);
        break;
      case 'acc_cat_glasses':
        final stroke = Paint()
          ..color = config.accessoryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.019
          ..strokeJoin = StrokeJoin.round;
        final fill = Paint()..color = Colors.white.withValues(alpha: 0.25);
        for (final sign in [-1.0, 1.0]) {
          final ex = cx + sign * dx;
          final catLens = Path()
            ..moveTo(ex - sign * w * 0.068, eyeY - h * 0.032)
            ..lineTo(ex + sign * w * 0.095, eyeY - h * 0.055)
            ..quadraticBezierTo(ex + sign * w * 0.075, eyeY + h * 0.055, ex, eyeY + h * 0.052)
            ..quadraticBezierTo(ex - sign * w * 0.070, eyeY + h * 0.048, ex - sign * w * 0.068, eyeY - h * 0.032)
            ..close();
          canvas.drawPath(catLens, fill);
          canvas.drawPath(catLens, stroke);
        }
        canvas.drawLine(
          Offset(cx - dx + w * 0.068, eyeY - h * 0.012),
          Offset(cx + dx - w * 0.068, eyeY - h * 0.012),
          stroke,
        );
        break;
      case 'acc_front_cap':
        // Önden bakan klasik spor şapka
        final domeRect = Rect.fromCenter(
          center: Offset(cx, headCy - r * 0.44),
          width: r * 2.10,
          height: r * 1.66,
        );
        canvas.drawArc(domeRect, math.pi, math.pi, true, accPaint);
        // Tepe düğmesi
        canvas.drawCircle(Offset(cx, headCy - r * 1.28), w * 0.020, accPaint);
        // Öne bakan kavisli siperlik
        final visorPath = Path()
          ..moveTo(cx - r * 1.04, headCy - r * 0.44)
          ..quadraticBezierTo(cx, headCy - r * 0.68, cx + r * 1.04, headCy - r * 0.44)
          ..quadraticBezierTo(cx, headCy - r * 0.26, cx - r * 1.04, headCy - r * 0.44)
          ..close();
        canvas.drawPath(visorPath, accPaint);
        canvas.drawPath(
          visorPath,
          Paint()..color = Colors.black.withValues(alpha: 0.16),
        );
        break;
      case 'acc_necklace':
        // Boyun / yaka hizasında inci kolye
        final pearlPaint = Paint()..color = const Color(0xFFF8FAFC);
        final pearlOutline = Paint()
          ..color = const Color(0xFF94A3B8).withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.008;
        const count = 9;
        for (int i = 0; i < count; i++) {
          final t = i / (count - 1); // 0..1
          final angle = 0.28 + t * (math.pi - 0.56);
          final px = cx + w * 0.135 * math.cos(angle);
          final py = h * 0.71 + h * 0.075 * math.sin(angle);
          canvas.drawCircle(Offset(px, py), w * 0.016, pearlPaint);
          canvas.drawCircle(Offset(px, py), w * 0.016, pearlOutline);
        }
        break;
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant AvatarCompositePainter oldDelegate) =>
      oldDelegate.config != config;
}
