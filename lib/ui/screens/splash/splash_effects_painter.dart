import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Açılış hikâyesi boyunca uykulu `z Z`, 3B sabun köpükleri,
/// arka plan parlama halkası, 4 köşeli yıldız patlaması ve çapraz parlaklık
/// süpürmesini (`sheen`) çizen hafif 60 FPS efekt çizicisi.
class SplashEffectsPainter extends CustomPainter {
  /// Köpük yalpalaması ve küçük faz kaymaları için geçen süre (saniye).
  final double elapsedSeconds;

  /// Uykulu `z Z` harflerinin ilerlemesi (`0.0 .. 1.0`).
  final double zzzProgress;

  /// 12 adet 3B sabun köpüğünün ilerlemesi (`0.0 .. 1.0`).
  final double foamProgress;

  /// Parlama halkası ve 6 yıldız patlamasının ilerlemesi (`0.0 .. 1.0`).
  final double sparkleProgress;

  /// Maskot üzerindeki çapraz parlaklık şeridi ilerlemesi (`0.0 .. 1.0`).
  final double sheenProgress;

  /// Koyu tema uyumu için efekt parlaklığını dengeler.
  final bool isDark;

  const SplashEffectsPainter({
    required this.elapsedSeconds,
    required this.zzzProgress,
    required this.foamProgress,
    required this.sparkleProgress,
    required this.sheenProgress,
    required this.isDark,
  });

  // 12 adet deterministik köpük tohumu: (dxOran, dyOran, yarıçap)
  static const List<(double, double, double)> _foamSeeds = [
    (-0.24, -0.07, 10.0),
    (-0.10, -0.15, 13.0),
    (0.09, -0.12, 12.0),
    (0.23, -0.03, 10.0),
    (-0.17, 0.08, 12.0),
    (0.03, 0.11, 14.0),
    (0.19, 0.09, 10.0),
    (-0.03, -0.02, 9.0),
    (0.28, -0.11, 8.0),
    (-0.28, 0.01, 8.5),
    (0.14, -0.18, 7.5),
    (-0.14, 0.15, 8.0),
  ];

  // 6 adet deterministik 4 köşeli yıldız tohumu: (dxOran, dyOran, renk, yarıçap)
  static const List<(double, double, Color, double)> _starSeeds = [
    (-0.33, -0.15, Color(0xFFFFD700), 11.0),
    (0.34, -0.13, Colors.white, 10.0),
    (-0.29, 0.13, Color(0xFF40C4FF), 8.5),
    (0.31, 0.14, Color(0xFFFFD700), 9.5),
    (0.0, -0.24, Color(0xFFFFF59D), 12.0),
    (-0.12, 0.21, Color(0xFF2DD4BF), 7.5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final center = Offset(size.width * 0.5, size.height * 0.42);
    final ref = math.min(size.width, size.height * 0.55);

    // 1. Dönüşüm arka plan parlama halkası
    if (sparkleProgress > 0.0) {
      _drawTransformGlow(canvas, size, center);
    }

    // 2. Çapraz beyaz parlaklık şeridi (sheen)
    if (sheenProgress > 0.0 && sheenProgress < 1.0) {
      _drawSheenSweep(canvas, center, ref);
    }

    // 3. Uykulu faz: sağ üstte yüzen z ve Z harfleri
    if (zzzProgress > 0.0 && zzzProgress < 1.0) {
      _drawSleepyZzz(canvas, size, center, ref);
    }

    // 4. Fırçalama fazı: 12 adet 3B sabun köpüğü
    if (foamProgress > 0.0 && foamProgress < 1.0) {
      _drawFoamBubbles(canvas, size, center, ref);
    }

    // 5. Dönüşüm fazı: 6 adet 4 köşeli yıldız patlaması
    if (sparkleProgress > 0.0) {
      _drawSparkleBurst(canvas, size, center, ref);
    }
  }

  void _drawTransformGlow(Canvas canvas, Size size, Offset center) {
    final t = sparkleProgress.clamp(0.0, 1.0);
    final eased = _easeInOutCubic(t);
    final peakAlpha = isDark ? 0.22 : 0.28;
    final radius = math.min(size.width * 0.72, 340.0);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: peakAlpha * eased),
            const Color(0xFF80D8FF).withValues(alpha: peakAlpha * 0.35 * eased),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  void _drawSheenSweep(Canvas canvas, Offset center, double ref) {
    final t = sheenProgress.clamp(0.0, 1.0);
    final toothWidth = ref * 0.48;
    final toothHeight = ref * 0.44;
    final sweepX = lerpDouble(-toothWidth * 0.95, toothWidth * 0.95, t)!;
    final clipRect = Rect.fromCenter(
      center: center,
      width: toothWidth * 1.15,
      height: toothHeight * 1.15,
    );

    canvas.save();
    canvas.clipPath(
      Path()..addOval(clipRect),
    );
    canvas.translate(center.dx + sweepX, center.dy);
    canvas.rotate(0.45);

    final bandWidth = toothWidth * 0.44;
    final bandRect = Rect.fromLTWH(
      -bandWidth * 0.5,
      -toothHeight * 1.1,
      bandWidth,
      toothHeight * 2.2,
    );
    final maxAlpha = isDark ? 0.62 : 0.76;
    canvas.drawRect(
      bandRect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: maxAlpha),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(bandRect),
    );
    canvas.restore();
  }

  void _drawSleepyZzz(Canvas canvas, Size size, Offset center, double ref) {
    final t = zzzProgress.clamp(0.0, 1.0);
    final fadeIn = (t / 0.22).clamp(0.0, 1.0);
    final fadeOut = 1.0 - ((t - 0.65) / 0.35).clamp(0.0, 1.0);
    final alpha = fadeIn * fadeOut * 0.90;
    if (alpha <= 0.01) return;

    final smallStyle = TextStyle(
      color: Colors.white.withValues(alpha: alpha),
      fontSize: (ref * 0.072).clamp(16.0, 26.0),
      fontWeight: FontWeight.w700,
    );
    final bigStyle = TextStyle(
      color: Colors.white.withValues(alpha: alpha),
      fontSize: (ref * 0.095).clamp(20.0, 34.0),
      fontWeight: FontWeight.w700,
    );

    final smallPainter = TextPainter(
      text: TextSpan(text: 'z', style: smallStyle),
      textDirection: TextDirection.ltr,
    )..layout();

    final bigPainter = TextPainter(
      text: TextSpan(text: 'Z', style: bigStyle),
      textDirection: TextDirection.ltr,
    )..layout();

    smallPainter.paint(
      canvas,
      Offset(
        center.dx + ref * 0.22,
        center.dy - ref * 0.22 - t * 14.0,
      ),
    );
    bigPainter.paint(
      canvas,
      Offset(
        center.dx + ref * 0.31,
        center.dy - ref * 0.32 - t * 20.0,
      ),
    );

    smallPainter.dispose();
    bigPainter.dispose();
  }

  void _drawFoamBubbles(Canvas canvas, Size size, Offset center, double ref) {
    final t = foamProgress.clamp(0.0, 1.0);
    final pulse = math.sin(t * math.pi);
    final alpha = pulse * 0.94;
    if (alpha <= 0.01) return;

    final expand = 0.60 + 0.62 * t;
    final bubbleScale = ref / 245.0;

    for (var i = 0; i < _foamSeeds.length; i++) {
      final (dxRatio, dyRatio, baseRadius) = _foamSeeds[i];
      final x = center.dx +
          dxRatio * ref * 1.45 * expand +
          math.sin(elapsedSeconds * 8.0 + i) * 3.0;
      final y = center.dy + dyRatio * size.height * 0.85 * expand - t * 14.0;
      final r = (baseRadius * bubbleScale * (0.65 + 0.45 * pulse))
          .clamp(3.0, 22.0);
      _drawSoapBubble(canvas, Offset(x, y), r, alpha);
    }
  }

  void _drawSoapBubble(
    Canvas canvas,
    Offset center,
    double radius,
    double alpha,
  ) {
    if (radius <= 0.5 || alpha <= 0.01) return;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [
            Colors.white.withValues(alpha: 0.82 * alpha),
            const Color(0xFF80DEEA).withValues(alpha: 0.30 * alpha),
            const Color(0xFF40C4FF).withValues(alpha: 0.62 * alpha),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.72 * alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, radius * 0.12),
    );

    // Parlak beyaz yansıma noktası
    canvas.drawCircle(
      Offset(center.dx - radius * 0.32, center.dy - radius * 0.32),
      radius * 0.24,
      Paint()..color = Colors.white.withValues(alpha: 0.95 * alpha),
    );
  }

  void _drawSparkleBurst(Canvas canvas, Size size, Offset center, double ref) {
    final t = sparkleProgress.clamp(0.0, 1.0);
    // Başlangıçta parlak patlama, sonrasında hafifçe sönüp yerleşir
    final pulse = t < 1.0
        ? math.sin(t * math.pi)
        : (0.45 + 0.15 * math.sin(elapsedSeconds * 3.0));
    if (pulse <= 0.01) return;

    final spread = _easeOutCubic((t * 1.4).clamp(0.0, 1.0));
    final starScale = (ref / 245.0).clamp(0.8, 1.35);

    for (var i = 0; i < _starSeeds.length; i++) {
      final (dxRatio, dyRatio, color, baseRadius) = _starSeeds[i];
      final pos = Offset(
        center.dx + dxRatio * ref * 1.45 * spread,
        center.dy + dyRatio * size.height * 0.85 * spread,
      );
      final r = baseRadius * starScale * (0.5 + 0.6 * pulse);
      _drawFourPointStar(
        canvas,
        pos,
        r,
        color.withValues(alpha: pulse.clamp(0.0, 1.0)),
        t * 1.7 + i * 0.3,
      );
    }
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double rotation,
  ) {
    if (radius <= 0.3) return;
    final inner = radius * 0.27;
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = (i * math.pi) / 4;
      final r = i.isEven ? radius : inner;
      final px = math.cos(angle) * r;
      final py = math.sin(angle) * r;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  double _easeOutCubic(double t) => 1.0 - math.pow(1.0 - t, 3).toDouble();

  double _easeInOutCubic(double t) {
    if (t < 0.5) return 4.0 * t * t * t;
    return 1.0 - math.pow(-2.0 * t + 2.0, 3).toDouble() / 2.0;
  }

  @override
  bool shouldRepaint(covariant SplashEffectsPainter oldDelegate) {
    return oldDelegate.elapsedSeconds != elapsedSeconds ||
        oldDelegate.zzzProgress != zzzProgress ||
        oldDelegate.foamProgress != foamProgress ||
        oldDelegate.sparkleProgress != sparkleProgress ||
        oldDelegate.sheenProgress != sheenProgress ||
        oldDelegate.isDark != isDark;
  }
}
