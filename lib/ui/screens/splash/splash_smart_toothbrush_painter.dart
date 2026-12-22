import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Yüksek detaylı 3B akıllı diş fırçası çizicisi.
///
/// Yatay tasarım koordinatı `-102 .. 120` X aralığında kuruludur ve [Size]
/// oranlarına göre otomatik ölçeklenerek kırpılmadan merkezlenir.
class SplashSmartToothbrushPainter extends CustomPainter {
  /// Fırçalama yönüne göre kıl uçlarının esneme miktarı (`-1.0 .. 1.0`).
  final double bristleBend;

  /// Kıllar üzerindeki jel macun şeridinin kalan hacmi (`0.0 .. 1.0`).
  final double pasteAmount;

  /// Güç düğmesi LED'i, alt durum LED'leri ve Wi-Fi dalga nabzı (`0.0 .. 1.0`).
  final double pulsePhase;

  /// Hareket yaylarının yönü ve yoğunluğu (`-1.0 .. 1.0`).
  final double motionDirection;

  /// Fırçalama hareket yaylarının çizilip çizilmeyeceği.
  final bool showMotionArcs;

  const SplashSmartToothbrushPainter({
    this.bristleBend = 0.0,
    this.pasteAmount = 1.0,
    this.pulsePhase = 0.0,
    this.motionDirection = 0.0,
    this.showMotionArcs = true,
  });

  // 6 ayrı kıl demetinin yerel X merkezleri
  static const List<double> _tuftXs = [-91, -82, -73, -64, -55, -46];

  // Alt saptaki 3 mini durum/şarj LED rengi
  static const List<Color> _statusLedColors = [
    Color(0xFF00E676),
    Color(0xFF40C4FF),
    Color(0xFFFFD700),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // Tasarım alanı: X [-102..120] (~222), Y [-46..22] (~68)
    // Parıltı ve hareket yayları için güvenli pay bırakılır.
    final scale = math.min(size.width / 236.0, size.height / 94.0);
    if (scale <= 0) return;

    final clampedBend = bristleBend.clamp(-1.0, 1.0);
    final clampedPaste = pasteAmount.clamp(0.0, 1.0);
    final clampedMotion = motionDirection.clamp(-1.0, 1.0);
    final normalizedPulse = pulsePhase % 1.0;

    canvas.save();
    canvas.translate(
      size.width * 0.5 - 8.0 * scale,
      size.height * 0.60,
    );
    canvas.scale(scale, scale);

    // 1. Yumuşak alt gölge ve hareket yayları
    _drawShadowAndMotionArcs(canvas, clampedMotion);

    // 2. Arka + ön katmanlı 6 kıl demeti
    _drawBristles(canvas, clampedBend);

    // 3. S-dalga formunda 3B jel diş macunu
    if (clampedPaste > 0.04) {
      _drawToothpasteGel(canvas, clampedBend, clampedPaste);
    }

    // 4. Fırça kafası, arka yastık, seramik boyun ve Wi-Fi sinyal dalgaları
    _drawHeadNeckAndWifi(canvas, normalizedPulse);

    // 5. Akıllı gövde, krom yaka halkası ve ergonomik kauçuk tutuş pedi
    _drawBodyCollarAndGrip(canvas);

    // 6. Güç düğmesi, alt durum LED'leri ve uçtaki altın parıltı
    _drawSmartLightsAndSparkle(canvas, clampedBend, normalizedPulse);

    canvas.restore();
  }

  /// 1. Katman: Yumuşak alt gölge ve kavisli hareket yayları.
  void _drawShadowAndMotionArcs(Canvas canvas, double motionDir) {
    final shadowRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-90, 4, 206, 22),
      const Radius.circular(12),
    );
    canvas.drawRRect(
      shadowRect,
      Paint()..color = const Color(0xFF0A1C38).withValues(alpha: 0.22),
    );

    if (!showMotionArcs || motionDir.abs() <= 0.08) return;

    final dirSign = motionDir >= 0 ? 1.0 : -1.0;
    final arcAlpha = math.min(0.65, motionDir.abs() * 0.72);
    final arcPaint = Paint()
      ..color = Colors.white.withValues(alpha: arcAlpha)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 3; i++) {
      final radius = 22.0 + i * 6.0;
      final center = Offset(-68.0 - dirSign * (8.0 + i * 7.0), -18.0 + i * 3.0);
      arcPaint.strokeWidth = 2.4 - i * 0.5;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi * 0.78,
        math.pi * 0.56,
        false,
        arcPaint,
      );
    }
  }

  /// 2. Katman: Arka ve ön sıralı 6 adet 3 renkli esneyen kıl demeti.
  void _drawBristles(Canvas canvas, double bend) {
    final tipShift = bend * 6.5;

    // Arka kıl sırası (derinlik için biraz daha koyu tonlarda)
    for (var i = 0; i < _tuftXs.length; i++) {
      final bx = _tuftXs[i];
      final height = (i == 0 || i == 5) ? 20.0 : 18.0;
      final backPath = Path()
        ..moveTo(bx - 3.2, -7.0)
        ..quadraticBezierTo(
          bx - 3.2 + tipShift * 0.4,
          -7.0 - height * 0.55,
          bx - 2.6 + tipShift,
          -7.0 - height,
        )
        ..lineTo(bx + 2.6 + tipShift, -7.0 - height)
        ..quadraticBezierTo(
          bx + 3.2 + tipShift * 0.4,
          -7.0 - height * 0.55,
          bx + 3.2,
          -7.0,
        )
        ..close();

      canvas.drawPath(
        backPath,
        Paint()
          ..color =
              i.isEven ? const Color(0xFFE3F2FD) : const Color(0xFFB2EBF2),
      );
    }

    final borderPaint = Paint()
      ..color = const Color(0xFF1565C0).withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    final innerLinePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round;

    // Ön ana kıl demetleri
    for (var i = 0; i < _tuftXs.length; i++) {
      final bx = _tuftXs[i];
      final isEdge = i == 0 || i == 5;
      final height = isEdge ? 22.0 : ((i == 2 || i == 3) ? 20.0 : 19.0);
      final tipColor = isEdge
          ? const Color(0xFF2DD4BF)
          : (i.isOdd ? const Color(0xFF40C4FF) : const Color(0xFF90CAF9));

      final tuftPath = Path()
        ..moveTo(bx - 3.6, -6.0)
        ..quadraticBezierTo(
          bx - 3.6 + tipShift * 0.38,
          -6.0 - height * 0.52,
          bx - 2.9 + tipShift,
          -6.0 - height,
        )
        ..quadraticBezierTo(
          bx + tipShift,
          -6.0 - height - 2.4,
          bx + 2.9 + tipShift,
          -6.0 - height,
        )
        ..quadraticBezierTo(
          bx + 3.6 + tipShift * 0.38,
          -6.0 - height * 0.52,
          bx + 3.6,
          -6.0,
        )
        ..close();

      final gradPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.white,
            const Color(0xFFF5FBFF),
            tipColor,
            tipColor,
          ],
          stops: const [0.0, 0.62, 0.66, 1.0],
        ).createShader(
          Rect.fromLTWH(
            bx - 4.0 + math.min(0.0, tipShift),
            -8.5 - height,
            8.0 + tipShift.abs(),
            height + 2.5,
          ),
        );

      canvas.drawPath(tuftPath, gradPaint);
      canvas.drawPath(tuftPath, borderPaint);

      // Kıl içi ince ayrım çizgisi
      final innerLine = Path()
        ..moveTo(bx, -7.0)
        ..quadraticBezierTo(
          bx + tipShift * 0.38,
          -6.0 - height * 0.52,
          bx + tipShift,
          -6.0 - height + 1.5,
        );
      canvas.drawPath(innerLine, innerLinePaint);
    }
  }

  /// 3. Katman: Kıllar üzerinde S-dalga formunda 3B jel diş macunu.
  void _drawToothpasteGel(Canvas canvas, double bend, double amount) {
    final tipShift = bend * 6.5;
    final pScale = 0.45 + amount * 0.55;
    final pAlpha = (amount * 1.15).clamp(0.0, 1.0);
    final startX = -92.0 + tipShift * 0.9;
    final endX = lerpDouble(-80.0, -45.0, amount)! + tipShift * 0.9;
    const baseY = -27.0;
    final midX = (startX + endX) * 0.5;
    final waveAmp = 7.5 * pScale;

    final pastePath = Path()
      ..moveTo(startX, baseY + 1.5)
      ..cubicTo(
        startX + 4.0,
        baseY - waveAmp * 1.55,
        midX - 6.0,
        baseY + waveAmp * 0.25,
        midX,
        baseY - waveAmp * 0.95,
      )
      ..cubicTo(
        midX + 6.0,
        baseY - waveAmp * 1.85,
        endX - 4.0,
        baseY + waveAmp * 0.2,
        endX + 4.0 * pScale,
        baseY - 2.0,
      )
      ..quadraticBezierTo(
        endX + 1.0,
        baseY + 5.5 * pScale,
        endX - 6.0,
        baseY + 5.0 * pScale,
      )
      ..lineTo(startX + 2.0, baseY + 5.0 * pScale)
      ..quadraticBezierTo(
        startX - 5.0,
        baseY + 4.0 * pScale,
        startX,
        baseY + 1.5,
      )
      ..close();

    final pastePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF5EEAD4).withValues(alpha: pAlpha),
          const Color(0xFF2DD4BF).withValues(alpha: pAlpha),
          const Color(0xFF0D9488).withValues(alpha: pAlpha),
        ],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(
        Rect.fromLTRB(startX - 5.0, baseY - 12.0, endX + 6.0, baseY + 6.0),
      );
    canvas.drawPath(pastePath, pastePaint);

    // Parlak beyaz iç şerit
    final shinePath = Path()
      ..moveTo(startX + 4.0, baseY - 2.5 * pScale)
      ..cubicTo(
        startX + 10.0,
        baseY - waveAmp * 1.15,
        midX - 3.0,
        baseY - waveAmp * 0.1,
        endX - 3.0,
        baseY - waveAmp * 0.65,
      );
    canvas.drawPath(
      shinePath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.88 * pAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6 * pScale
        ..strokeCap = StrokeCap.round,
    );

    // Islak jel parlama noktası
    canvas.drawCircle(
      Offset(startX + 11.0, baseY - waveAmp * 0.72),
      1.8 * pScale,
      Paint()..color = Colors.white.withValues(alpha: 0.95 * pAlpha),
    );
  }

  /// 4. Katman: Kavisli fırça kafası, arka yastık, seramik boyun ve Wi-Fi dalgaları.
  void _drawHeadNeckAndWifi(Canvas canvas, double pulse) {
    // Fırça kafası tabanı
    final headRRect = RRect.fromRectAndCorners(
      const Rect.fromLTWH(-98, -7.5, 58, 13.5),
      topLeft: const Radius.circular(7),
      topRight: const Radius.circular(4),
      bottomRight: const Radius.circular(5),
      bottomLeft: const Radius.circular(7),
    );
    canvas.drawRRect(
      headRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFE3F2FD), Color(0xFF90CAF9)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(const Rect.fromLTWH(-98, -10, 58, 18)),
    );
    canvas.drawRRect(
      headRRect,
      Paint()
        ..color = const Color(0xFF64B5F6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Arka yumuşak dil temizleyici / yastık detayı
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-92, 4.2, 40, 2.8),
        const Radius.circular(1.4),
      ),
      Paint()..color = const Color(0xFF2DD4BF),
    );

    // Konik beyaz seramik boyun
    final neckPath = Path()
      ..moveTo(-42.0, -6.5)
      ..quadraticBezierTo(-26.0, -7.5, -10.0, -10.5)
      ..lineTo(-10.0, 10.5)
      ..quadraticBezierTo(-26.0, 7.5, -42.0, 5.8)
      ..close();

    canvas.drawPath(
      neckPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFEDF6FD), Color(0xFFB8D7F2)],
          stops: [0.0, 0.5, 1.0],
        ).createShader(const Rect.fromLTWH(-42, -9, 32, 18)),
    );
    canvas.drawPath(
      neckPath,
      Paint()
        ..color = const Color(0xFF90CAF9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // Boyun üst cam parıltısı
    canvas.drawLine(
      const Offset(-39.0, -3.6),
      const Offset(-13.0, -6.8),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    // Boyun üstünde nabızla yayılan 3 kavisli Wi-Fi / AI sinyal dalgası
    final wifiPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 3; i++) {
      final waveCycle = (pulse + i * 0.24) % 1.0;
      final wAlpha = math.sin(waveCycle * math.pi) * 0.92;
      if (wAlpha <= 0.02) continue;
      wifiPaint.color = Colors.white.withValues(alpha: wAlpha);
      final radius = 6.0 + i * 5.2;
      canvas.drawArc(
        Rect.fromCircle(center: const Offset(-26.0, -13.0), radius: radius),
        -math.pi * 0.80,
        math.pi * 0.60,
        false,
        wifiPaint,
      );
    }
  }

  /// 5. Katman: 3B krom yaka halkası, akıllı gövde gradyanı ve ergonomik tutuş pedi.
  void _drawBodyCollarAndGrip(Canvas canvas) {
    final bodyPath = Path()
      ..moveTo(-5.0, -12.5)
      ..lineTo(100.0, -14.0)
      ..cubicTo(116.0, -14.0, 118.0, -7.0, 118.0, 0.0)
      ..cubicTo(118.0, 7.0, 116.0, 14.0, 100.0, 14.0)
      ..lineTo(-5.0, 12.5)
      ..close();

    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF40C4FF), Color(0xFF2979FF), Color(0xFF0D9488)],
          stops: [0.0, 0.45, 1.0],
        ).createShader(const Rect.fromLTWH(-8, -14, 122, 28)),
    );

    // Gövde içi üst cam parlama ve alt derinlik gölgesi (saveLayer yok)
    canvas.save();
    canvas.clipPath(bodyPath);

    canvas.drawRect(
      const Rect.fromLTWH(-10, 6.2, 134, 10),
      Paint()..color = const Color(0xFF07264E).withValues(alpha: 0.22),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(2, -12.2, 104, 7.5),
        const Radius.circular(4),
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.68),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(const Rect.fromLTWH(0, -13, 104, 9)),
    );
    canvas.restore();

    // 3B metalik krom yaka halkası
    final collarRRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-11, -13.2, 9.5, 26.4),
      const Radius.circular(3.2),
    );
    canvas.drawRRect(
      collarRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF90A4AE),
            Colors.white,
            Color(0xFFCFD8DC),
            Color(0xFF607D8B),
            Color(0xFFB0BEC5),
          ],
          stops: [0.0, 0.28, 0.55, 0.82, 1.0],
        ).createShader(const Rect.fromLTWH(-11, -13.5, 9.5, 27)),
    );
    canvas.drawRRect(
      collarRRect,
      Paint()
        ..color = const Color(0xFF37474F).withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    // Ergonomik koyu-teal kauçuk tutuş pedi
    final gripRRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(35, -8.5, 44, 17),
      const Radius.circular(8.5),
    );
    canvas.drawRRect(
      gripRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B5E6F), Color(0xFF0F766E)],
        ).createShader(const Rect.fromLTWH(35, -9, 44, 18)),
    );
    canvas.drawRRect(
      gripRRect,
      Paint()
        ..color = const Color(0xFF5EEAD4).withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // 4 ince kaymaz tırtık çizgisi
    final ridgePaint = Paint()
      ..color = const Color(0xFFB2EBF2).withValues(alpha: 0.55)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final gx = 45.0 + i * 7.8;
      canvas.drawLine(Offset(gx, -5.2), Offset(gx - 2.2, 5.2), ridgePaint);
    }
  }

  /// 6. Katman: Güç düğmesi + LED halka, 3 şarj LED'i ve uç altın parıltı.
  void _drawSmartLightsAndSparkle(Canvas canvas, double bend, double pulse) {
    const btnCenter = Offset(16.0, 0.0);
    final glowPulse = 0.55 + 0.45 * math.sin(pulse * math.pi * 2);

    // Nefes alan camgöbeği LED halo
    canvas.drawCircle(
      btnCenter,
      14.0,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF40C4FF).withValues(alpha: 0.75 * glowPulse),
            const Color(0xFF40C4FF).withValues(alpha: 0.0),
          ],
          stops: const [0.36, 1.0],
        ).createShader(Rect.fromCircle(center: btnCenter, radius: 14.0)),
    );

    // Gömülü dairesel güç düğmesi
    canvas.drawCircle(
      btnCenter,
      8.2,
      Paint()..color = const Color(0xFF0D47A1),
    );
    canvas.drawCircle(
      btnCenter,
      8.2,
      Paint()
        ..color = const Color(0xFF80D8FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7,
    );

    // Beyaz power simgesi
    final powerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(16.0, 0.4), radius: 3.8),
      -math.pi * 0.25,
      math.pi * 1.5,
      false,
      powerPaint,
    );
    canvas.drawLine(
      const Offset(16.0, -4.4),
      const Offset(16.0, -0.6),
      powerPaint,
    );

    // Alt sapta sırayla nabız atan 3 mini durum/şarj LED'i
    final socketPaint = Paint()
      ..color = const Color(0xFF001428).withValues(alpha: 0.45);
    for (var i = 0; i < _statusLedColors.length; i++) {
      final center = Offset(89.0 + i * 7.8, 0.0);
      final activeWave = 0.45 +
          0.55 * math.max(0.0, math.sin(pulse * math.pi * 2 - i * 1.1));
      canvas.drawCircle(center, 2.8, socketPaint);
      canvas.drawCircle(
        center,
        2.2,
        Paint()..color = _statusLedColors[i].withValues(alpha: activeWave),
      );
    }

    // Fırça ucunda 4 köşeli altın parıltı
    final tipShift = bend * 6.5;
    _drawFourPointStar(
      canvas,
      Offset(-96.0 + tipShift * 0.7, -32.0),
      6.5 + 2.2 * math.sin(pulse * math.pi * 2),
      const Color(0xFFFFD700).withValues(alpha: 0.85),
      pulse * 1.2,
    );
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

  @override
  bool shouldRepaint(covariant SplashSmartToothbrushPainter oldDelegate) {
    return oldDelegate.bristleBend != bristleBend ||
        oldDelegate.pasteAmount != pasteAmount ||
        oldDelegate.pulsePhase != pulsePhase ||
        oldDelegate.motionDirection != motionDirection ||
        oldDelegate.showMotionArcs != showMotionArcs;
  }
}
