import 'dart:math';
import 'package:flutter/material.dart';
import '../../../data/models/mascot_model.dart';

class MascotPainter extends CustomPainter {
  final MascotMood mood;
  final String hatId;
  final String costumeId;
  final String toolId;
  final double animationValue; // 0.0 - 1.0 (zıplama veya nefes alma)

  MascotPainter({
    required this.mood,
    required this.hatId,
    required this.costumeId,
    required this.toolId,
    this.animationValue = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = min(size.width, size.height);
    final wave = sin(animationValue * 2 * pi);
    final bounce = wave * (s * 0.022);
    final center = Offset(size.width / 2, size.height * 0.55 + bounce);
    // Güvenli marjin (safe-area) için dengelenmiş gövde oranları
    final w = s * 0.52;
    final h = s * 0.48;

    final toothPath = _buildToothPath(center, w, h);

    // 0. ZEMİN GÖLGESİ (Gerçek elips radyal gradyan)
    _drawGroundShadow(canvas, size, s, wave);

    // 1. KOSTÜM ARKA KATMANI (Kahraman Pelerini / Köpük Zırhı Arka Halesi)
    _drawBackCostume(canvas, center, w, h, wave);

    // 2. SEVİMLİ KOLLAR
    _drawArms(canvas, center, w, h, wave);

    // 3. 3B SERAMİK DİŞ GÖVDESİ
    _drawToothBody(canvas, toothPath, center, w, h);

    // 4. KOSTÜM ÖN KATMANI (Pelerin yakası, Köpük zırhı omuzlukları, Doktor önlüğü)
    _drawFrontCostume(canvas, toothPath, center, w, h, wave);

    // 5. YÜZ İFADESİ (Radyal allık, parlak gözler, kaşlar, ağız)
    _drawFace(canvas, center, w, h, wave);

    // 6. MİKROPLAR, IŞILTILAR VEYA UYKU EFEKTİ
    if (mood == MascotMood.dirtyMicrobes) {
      _drawMicrobes(canvas, center, w, h, wave);
    } else if (mood == MascotMood.sparkling) {
      _drawSparkles(canvas, center, w, h, wave);
    } else if (mood == MascotMood.sleepy) {
      _drawSleepyZzz(canvas, center, w, h, wave);
    }

    // 7. ŞAPKA KATMANI
    _drawHat(canvas, center, w, h);

    // 8. EL ALETİ / FIRÇA / SİHİRLİ ASA KATMANI + ÖN EL KAVRAMASI
    _drawTool(canvas, center, w, h, wave);

    // 9. KÖPÜK ZIRHI ÖN KORUMA BALONU & YÜZEN BALONCUKLAR
    if (costumeId == 'costume_armor') {
      _drawBubbleArmorOverlay(canvas, center, w, h, wave);
    }
  }

  Path _buildToothPath(Offset center, double w, double h) {
    final top = center.dy - h * 0.50;
    final bottom = center.dy + h * 0.52;
    final left = center.dx - w * 0.50;
    final right = center.dx + w * 0.50;

    return Path()
      ..moveTo(center.dx, top + h * 0.13)
      // Üst sol tepe
      ..cubicTo(
        center.dx - w * 0.24,
        top - h * 0.08,
        left - w * 0.02,
        top + h * 0.04,
        left + w * 0.03,
        center.dy - h * 0.04,
      )
      // Sol yanak ve sol kök
      ..cubicTo(
        left - w * 0.01,
        center.dy + h * 0.34,
        left + w * 0.16,
        bottom + h * 0.02,
        center.dx - w * 0.14,
        bottom,
      )
      // Kökler arası yumuşak vadi
      ..quadraticBezierTo(
        center.dx,
        center.dy + h * 0.23,
        center.dx + w * 0.14,
        bottom,
      )
      // Sağ kök ve sağ yanak
      ..cubicTo(
        right - w * 0.16,
        bottom + h * 0.02,
        right + w * 0.01,
        center.dy + h * 0.34,
        right - w * 0.03,
        center.dy - h * 0.04,
      )
      // Üst sağ tepe
      ..cubicTo(
        right + w * 0.02,
        top + h * 0.04,
        center.dx + w * 0.24,
        top - h * 0.08,
        center.dx,
        top + h * 0.13,
      )
      ..close();
  }

  void _drawGroundShadow(Canvas canvas, Size size, double s, double wave) {
    final scale = 1.0 - (wave * 0.07);
    final radius = s * 0.24 * scale;

    canvas.save();
    canvas.translate(size.width / 2, size.height * 0.875);
    canvas.scale(1.0, 0.22);

    final circleRect = Rect.fromCircle(center: Offset.zero, radius: radius);
    final shadowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF1E3A5F).withValues(alpha: 0.24),
          const Color(0xFF1E3A5F).withValues(alpha: 0.10),
          const Color(0xFF1E3A5F).withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(circleRect);

    canvas.drawCircle(Offset.zero, radius, shadowPaint);
    canvas.restore();
  }

  void _drawArms(Canvas canvas, Offset center, double w, double h, double wave) {
    final isDirty = mood == MascotMood.dirtyMicrobes;
    final armColor = isDirty ? const Color(0xFFE5ECC8) : const Color(0xFFF3F9FF);
    final strokeColor =
        isDirty ? const Color(0xFF8EA16F) : const Color(0xFF84C1F5);

    final armFill = Paint()
      ..color = armColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.12
      ..strokeCap = StrokeCap.round;

    final armOutline = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.165
      ..strokeCap = StrokeCap.round;

    // Sol kol (hafif sallanır)
    final leftWave = wave * h * 0.038;
    final leftStart = Offset(center.dx - w * 0.44, center.dy + h * 0.06);
    final leftEnd = Offset(center.dx - w * 0.61, center.dy + h * 0.14 - leftWave);
    canvas.drawLine(leftStart, leftEnd, armOutline);
    canvas.drawLine(leftStart, leftEnd, armFill);

    // Sağ kol (alet tutuyorsa hafif yukarı, değilse neşeli)
    final hasTool = toolId != 'tool_none' && toolId.isNotEmpty;
    final rightStart = Offset(center.dx + w * 0.44, center.dy + h * 0.06);
    final rightEnd = hasTool
        ? Offset(center.dx + w * 0.60, center.dy + h * 0.03 + leftWave * 0.55)
        : Offset(center.dx + w * 0.61, center.dy + h * 0.14 + leftWave);
    canvas.drawLine(rightStart, rightEnd, armOutline);
    canvas.drawLine(rightStart, rightEnd, armFill);
  }

  void _drawBackCostume(
    Canvas canvas,
    Offset center,
    double w,
    double h,
    double wave,
  ) {
    if (costumeId == 'costume_cape') {
      final flutter = wave * w * 0.035;
      final capeRect = Rect.fromCenter(
        center: Offset(center.dx, center.dy + h * 0.27),
        width: w * 1.32,
        height: h * 0.90,
      );

      // Dış canlı kırmızı pelerin (HomeCard dairesi içinde kalacak dengeli genişlik)
      final outerPath = Path()
        ..moveTo(center.dx - w * 0.36, center.dy - h * 0.06)
        ..cubicTo(
          center.dx - w * 0.66 - flutter,
          center.dy + h * 0.24,
          center.dx - w * 0.66 - flutter,
          center.dy + h * 0.53,
          center.dx - w * 0.50 - flutter,
          center.dy + h * 0.59,
        )
        ..quadraticBezierTo(
          center.dx - w * 0.18,
          center.dy + h * 0.48,
          center.dx,
          center.dy + h * 0.55,
        )
        ..quadraticBezierTo(
          center.dx + w * 0.18,
          center.dy + h * 0.48,
          center.dx + w * 0.50 + flutter,
          center.dy + h * 0.59,
        )
        ..cubicTo(
          center.dx + w * 0.66 + flutter,
          center.dy + h * 0.53,
          center.dx + w * 0.66 + flutter,
          center.dy + h * 0.24,
          center.dx + w * 0.36,
          center.dy - h * 0.06,
        )
        ..close();

      final outerPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF5252), Color(0xFFD32F2F), Color(0xFF9A0007)],
        ).createShader(capeRect);

      canvas.drawShadow(outerPath, Colors.black.withValues(alpha: 0.16), 6, true);
      canvas.drawPath(outerPath, outerPaint);

      // Pelerin iç kıvrım gölgesi
      final innerFold = Path()
        ..moveTo(center.dx - w * 0.28, center.dy + h * 0.08)
        ..quadraticBezierTo(
          center.dx - w * 0.44 - flutter * 0.5,
          center.dy + h * 0.42,
          center.dx - w * 0.33 - flutter * 0.5,
          center.dy + h * 0.52,
        )
        ..lineTo(center.dx + w * 0.33 + flutter * 0.5, center.dy + h * 0.52)
        ..quadraticBezierTo(
          center.dx + w * 0.44 + flutter * 0.5,
          center.dy + h * 0.42,
          center.dx + w * 0.28,
          center.dy + h * 0.08,
        )
        ..close();
      canvas.drawPath(
        innerFold,
        Paint()..color = const Color(0xFF7F0000).withValues(alpha: 0.32),
      );

      // Pelerin kenar altın dikiş
      canvas.drawPath(
        outerPath,
        Paint()
          ..color = const Color(0xFFFFD54F).withValues(alpha: 0.62)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.022,
      );
    } else if (costumeId == 'costume_armor') {
      // Köpük Zırhı Arka Katmanı: Yumuşak turkuaz-iridescent koruyucu hale
      final auraRadius = w * 0.72 + wave * w * 0.015;
      final auraCenter = Offset(center.dx, center.dy + h * 0.02);
      final auraRect = Rect.fromCircle(center: auraCenter, radius: auraRadius);
      canvas.drawCircle(
        auraCenter,
        auraRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF40C4FF).withValues(alpha: 0.06),
              const Color(0xFF26C6DA).withValues(alpha: 0.18),
              const Color(0xFF80DEEA).withValues(alpha: 0.28),
              const Color(0xFFE0F7FA).withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.62, 0.88, 1.0],
          ).createShader(auraRect),
      );
    }
  }

  void _drawToothBody(
    Canvas canvas,
    Path toothPath,
    Offset center,
    double w,
    double h,
  ) {
    final top = center.dy - h * 0.50;
    final isDirty = mood == MascotMood.dirtyMicrobes;
    final bodyRect =
        Rect.fromCenter(center: center, width: w * 1.05, height: h * 1.08);

    // 3B Seramik radyal gradyan
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.28, -0.45),
        radius: 1.05,
        colors: isDirty
            ? const [
                Color(0xFFF7F8E8),
                Color(0xFFE7ECC9),
                Color(0xFFC8D4A6),
              ]
            : const [
                Color(0xFFFFFFFF),
                Color(0xFFF3F9FF),
                Color(0xFFD6ECFF),
              ],
        stops: const [0.0, 0.58, 1.0],
      ).createShader(bodyRect);

    // Yumuşak dış gölge
    canvas.drawShadow(
      toothPath,
      (isDirty ? const Color(0xFF6B7C4B) : const Color(0xFF1976D2))
          .withValues(alpha: 0.18),
      12,
      true,
    );
    canvas.drawPath(toothPath, bodyPaint);

    // Alt kenar iç 3B gölgeleme (clip içinde)
    canvas.save();
    canvas.clipPath(toothPath);

    final bottomGlow = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          (isDirty ? const Color(0xFF9EAE78) : const Color(0xFF64B5F6))
              .withValues(alpha: 0.22),
        ],
        stops: const [0.62, 1.0],
      ).createShader(bodyRect);
    canvas.drawRect(bodyRect, bottomGlow);

    // Parlak seramik yansıma (sol üst tepe)
    if (!isDirty) {
      final leftHighlight = Path()
        ..moveTo(center.dx - w * 0.34, top + h * 0.18)
        ..quadraticBezierTo(
          center.dx - w * 0.30,
          top + h * 0.06,
          center.dx - w * 0.14,
          top + h * 0.09,
        );
      canvas.drawPath(
        leftHighlight,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.92)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.065
          ..strokeCap = StrokeCap.round,
      );

      // İkinci küçük parlaklık noktası (sağ üst tepe)
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + w * 0.24, top + h * 0.13),
          width: w * 0.11,
          height: h * 0.055,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.72),
      );
    }

    canvas.restore();

    // Pürüzsüz dış kontur
    final strokePaint = Paint()
      ..color = isDirty ? const Color(0xFF8CA06E) : const Color(0xFF7EC2F8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.036
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(toothPath, strokePaint);
  }

  void _drawFrontCostume(
    Canvas canvas,
    Path toothPath,
    Offset center,
    double w,
    double h,
    double wave,
  ) {
    if (costumeId == 'costume_cape') {
      // Omuzlara kadar kavisli bağlanan pelerin yakası (toothPath içinde clip'li)
      canvas.save();
      canvas.clipPath(toothPath);

      final collarPath = Path()
        ..moveTo(center.dx - w * 0.50, center.dy + h * 0.09)
        ..quadraticBezierTo(
          center.dx,
          center.dy + h * 0.28,
          center.dx + w * 0.50,
          center.dy + h * 0.09,
        );

      // Hafif yaka gölgesi
      canvas.drawPath(
        collarPath.shift(Offset(0, h * 0.02)),
        Paint()
          ..color = const Color(0xFF7F0000).withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.068
          ..strokeCap = StrokeCap.round,
      );

      canvas.drawPath(
        collarPath,
        Paint()
          ..color = const Color(0xFFD32F2F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.058
          ..strokeCap = StrokeCap.round,
      );
      canvas.restore();

      // Altın madalyon toka + yıldız kabartması
      final claspCenter = Offset(center.dx, center.dy + h * 0.19);
      canvas.drawCircle(
        claspCenter.translate(0, h * 0.012),
        w * 0.072,
        Paint()..color = const Color(0xFF7F0000).withValues(alpha: 0.24),
      );
      canvas.drawCircle(
        claspCenter,
        w * 0.070,
        Paint()..color = const Color(0xFFE65100),
      );
      canvas.drawCircle(
        claspCenter,
        w * 0.058,
        Paint()..color = const Color(0xFFFFB300),
      );
      _drawFivePointStar(
        canvas,
        claspCenter,
        w * 0.042,
        Paint()..color = const Color(0xFFFFF59D),
      );
    } else if (costumeId == 'costume_armor') {
      // Köpük Zırhı Ön Omuzluklar (Puf 3B Sabun Köpüğü Omuzlukları)
      for (final side in [-1.0, 1.0]) {
        final shoulderBubbles = [
          (Offset(center.dx + side * w * 0.44, center.dy - h * 0.04 + wave * 1.2), w * 0.105),
          (Offset(center.dx + side * w * 0.51, center.dy + h * 0.04 - wave * 1.0), w * 0.088),
          (Offset(center.dx + side * w * 0.39, center.dy + h * 0.07 + wave * 0.8), w * 0.076),
          (Offset(center.dx + side * w * 0.46, center.dy - h * 0.13 - wave * 0.9), w * 0.068),
        ];
        for (final (pos, r) in shoulderBubbles) {
          _drawSoapBubble(canvas, pos, r, solidFoam: true);
        }
      }
    } else if (costumeId == 'costume_doctor') {
      // Doktor Önlüğü: Tamamen toothPath içine clip'li, taşma sıfır!
      canvas.save();
      canvas.clipPath(toothPath);

      final coatTop = center.dy + h * 0.12;

      // 1. Buz-beyazı doktor önlüğü gövdesi (alt yarıyı sarar)
      final coatRect = Rect.fromLTRB(
        center.dx - w * 0.55,
        coatTop,
        center.dx + w * 0.55,
        center.dy + h * 0.56,
      );
      canvas.drawRect(
        coatRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF0F6FA), Color(0xFFDFECF5)],
          ).createShader(coatRect),
      );

      // 2. İç turkuaz/mint doktor gömleği (scrubs) V-yakası (beyaz dişten net ayrışır)
      final scrubsPath = Path()
        ..moveTo(center.dx - w * 0.21, coatTop - h * 0.01)
        ..lineTo(center.dx, center.dy + h * 0.27)
        ..lineTo(center.dx + w * 0.21, coatTop - h * 0.01)
        ..close();
      canvas.drawPath(
        scrubsPath,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF26C6DA), Color(0xFF0097A7)],
          ).createShader(scrubsPath.getBounds()),
      );

      // 3. Önlük V-yakaları (katlanmış yaka kanatları)
      final leftLapel = Path()
        ..moveTo(center.dx - w * 0.21, coatTop - h * 0.01)
        ..lineTo(center.dx - w * 0.29, center.dy + h * 0.19)
        ..lineTo(center.dx, center.dy + h * 0.27)
        ..close();
      final rightLapel = Path()
        ..moveTo(center.dx + w * 0.21, coatTop - h * 0.01)
        ..lineTo(center.dx + w * 0.29, center.dy + h * 0.19)
        ..lineTo(center.dx, center.dy + h * 0.27)
        ..close();

      final lapelFill = Paint()..color = Colors.white;
      final lapelStroke = Paint()
        ..color = const Color(0xFF90A4AE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.018
        ..strokeJoin = StrokeJoin.round;

      canvas.drawPath(leftLapel, lapelFill);
      canvas.drawPath(leftLapel, lapelStroke);
      canvas.drawPath(rightLapel, lapelFill);
      canvas.drawPath(rightLapel, lapelStroke);

      // 4. Orta önlük çizgisi (clip sayesinde kök boşluğuna taşmaz)
      canvas.drawLine(
        Offset(center.dx, center.dy + h * 0.27),
        Offset(center.dx, center.dy + h * 0.36),
        lapelStroke,
      );

      // 5. İki omuzdan dolanan tam steteskop
      final stethPaint = Paint()
        ..color = const Color(0xFF37474F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.026
        ..strokeCap = StrokeCap.round;

      final leftSteth = Path()
        ..moveTo(center.dx - w * 0.34, coatTop - h * 0.01)
        ..quadraticBezierTo(
          center.dx - w * 0.36,
          center.dy + h * 0.28,
          center.dx - w * 0.20,
          center.dy + h * 0.32,
        );
      canvas.drawPath(leftSteth, stethPaint);

      final rightSteth = Path()
        ..moveTo(center.dx + w * 0.34, coatTop - h * 0.01)
        ..quadraticBezierTo(
          center.dx + w * 0.35,
          center.dy + h * 0.17,
          center.dx + w * 0.26,
          center.dy + h * 0.20,
        );
      canvas.drawPath(rightSteth, stethPaint);

      // Steteskop metal diyafram ucu
      final discCenter = Offset(center.dx - w * 0.18, center.dy + h * 0.32);
      canvas.drawCircle(
        discCenter,
        w * 0.050,
        Paint()..color = const Color(0xFF546E7A),
      );
      canvas.drawCircle(
        discCenter,
        w * 0.032,
        Paint()..color = const Color(0xFFCFD8DC),
      );

      // 6. Sağ göğüs cebi + kırmızı artı rozeti
      final badgeCenter = Offset(center.dx + w * 0.22, center.dy + h * 0.30);
      canvas.drawCircle(
        badgeCenter,
        w * 0.066,
        Paint()..color = const Color(0xFFFFEBEE),
      );
      canvas.drawCircle(
        badgeCenter,
        w * 0.066,
        Paint()
          ..color = const Color(0xFFEF9A9A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.014,
      );
      final redCross = Paint()
        ..color = const Color(0xFFE53935)
        ..strokeWidth = w * 0.028
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(badgeCenter.dx, badgeCenter.dy - w * 0.034),
        Offset(badgeCenter.dx, badgeCenter.dy + w * 0.034),
        redCross,
      );
      canvas.drawLine(
        Offset(badgeCenter.dx - w * 0.034, badgeCenter.dy),
        Offset(badgeCenter.dx + w * 0.034, badgeCenter.dy),
        redCross,
      );

      canvas.restore();

      // Diş dış konturunu önlük üstünden temizce kapat
      canvas.drawPath(
        toothPath,
        Paint()
          ..color = mood == MascotMood.dirtyMicrobes
              ? const Color(0xFF8CA06E)
              : const Color(0xFF7EC2F8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.036
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  void _drawBubbleArmorOverlay(
    Canvas canvas,
    Offset center,
    double w,
    double h,
    double wave,
  ) {
    final bubbleCenter = Offset(center.dx, center.dy + h * 0.01);
    final shieldR = w * 0.68 + wave * w * 0.012;
    final shieldRect = Rect.fromCircle(center: bubbleCenter, radius: shieldR);

    // 1. Yarı saydam iridescent koruma balonu çemberi
    canvas.drawCircle(
      bubbleCenter,
      shieldR,
      Paint()
        ..shader = const SweepGradient(
          colors: [
            Color(0x8840C4FF),
            Color(0x8826C6DA),
            Color(0x66B388FF),
            Color(0x8880DEEA),
            Color(0x8840C4FF),
          ],
        ).createShader(shieldRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.034,
    );

    // 2. Balon cam parlama yayları (üst-sol ve sağ-alt)
    final glossRect =
        Rect.fromCircle(center: bubbleCenter, radius: shieldR * 0.89);
    canvas.drawArc(
      glossRect,
      1.15 * pi,
      0.34 * pi,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.036
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      glossRect,
      0.16 * pi,
      0.16 * pi,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022
        ..strokeCap = StrokeCap.round,
    );

    // 3. Etrafta yüzen 3B sabun baloncukları (yüzü kapatmayan konumlarda)
    final floatingBubbles = [
      (Offset(center.dx - w * 0.56, center.dy - h * 0.34 - wave * 3.0), w * 0.068),
      (Offset(center.dx + w * 0.54, center.dy - h * 0.36 + wave * 2.5), w * 0.056),
      (Offset(center.dx - w * 0.54, center.dy + h * 0.36 + wave * 2.0), w * 0.052),
      (Offset(center.dx + w * 0.50, center.dy + h * 0.38 - wave * 2.2), w * 0.062),
      (Offset(center.dx - w * 0.64, center.dy - h * 0.16 + wave * 1.8), w * 0.036),
    ];
    for (final (pos, r) in floatingBubbles) {
      _drawSoapBubble(canvas, pos, r, solidFoam: false);
    }
  }

  void _drawSoapBubble(
    Canvas canvas,
    Offset pos,
    double r, {
    required bool solidFoam,
  }) {
    final rect = Rect.fromCircle(center: pos, radius: r);
    if (solidFoam) {
      // Puf 3B sabun köpüğü
      canvas.drawCircle(
        pos,
        r,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.35),
            radius: 1.0,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFE0F7FA),
              Color(0xFF80DEEA),
            ],
            stops: [0.0, 0.58, 1.0],
          ).createShader(rect),
      );
      canvas.drawCircle(
        pos,
        r,
        Paint()
          ..color = const Color(0xFF26C6DA).withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, r * 0.14),
      );
    } else {
      // Şeffaf 3B sabun baloncuğu
      canvas.drawCircle(
        pos,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.3, -0.3),
            colors: [
              Colors.white.withValues(alpha: 0.45),
              const Color(0xFF80DEEA).withValues(alpha: 0.18),
              const Color(0xFF40C4FF).withValues(alpha: 0.42),
            ],
            stops: const [0.0, 0.65, 1.0],
          ).createShader(rect),
      );
      canvas.drawCircle(
        pos,
        r,
        Paint()
          ..color = const Color(0xFF40C4FF).withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, r * 0.15),
      );
    }

    // Parlak beyaz yansıma noktası
    canvas.drawCircle(
      Offset(pos.dx - r * 0.34, pos.dy - r * 0.34),
      r * 0.26,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }

  void _drawFace(Canvas canvas, Offset center, double w, double h, double wave) {
    final leftEye = Offset(center.dx - w * 0.18, center.dy - h * 0.09);
    final rightEye = Offset(center.dx + w * 0.18, center.dy - h * 0.09);

    // 1. YUMUŞAK RADYAL YANAK ALLIKLARI
    final blushAlpha = mood == MascotMood.dirtyMicrobes ? 0.22 : 0.55;
    for (final side in [-1.0, 1.0]) {
      final cheekCenter = Offset(center.dx + side * w * 0.29, center.dy + h * 0.01);
      final cheekRect = Rect.fromCenter(
        center: cheekCenter,
        width: w * 0.19,
        height: h * 0.11,
      );
      final blushPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFF758C).withValues(alpha: blushAlpha),
            const Color(0xFFFF758C).withValues(alpha: 0.0),
          ],
        ).createShader(cheekRect);
      canvas.drawOval(cheekRect, blushPaint);
    }

    // 2. GÖZLER & KAŞLAR
    if (mood == MascotMood.sleepy) {
      final eyePaint = Paint()
        ..color = const Color(0xFF263238)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.040
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCenter(center: leftEye, width: w * 0.17, height: h * 0.11),
        0.15 * pi,
        0.7 * pi,
        false,
        eyePaint,
      );
      canvas.drawArc(
        Rect.fromCenter(center: rightEye, width: w * 0.17, height: h * 0.11),
        0.15 * pi,
        0.7 * pi,
        false,
        eyePaint,
      );
    } else if (mood == MascotMood.dirtyMicrobes) {
      // Endişeli kaşlar
      final browPaint = Paint()
        ..color = const Color(0xFF455A64)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.028
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(leftEye.dx - w * 0.08, leftEye.dy - h * 0.09),
        Offset(leftEye.dx + w * 0.06, leftEye.dy - h * 0.13),
        browPaint,
      );
      canvas.drawLine(
        Offset(rightEye.dx + w * 0.08, rightEye.dy - h * 0.09),
        Offset(rightEye.dx - w * 0.06, rightEye.dy - h * 0.13),
        browPaint,
      );

      // Endişeli gözler + parlak gözyaşı damlası
      for (final eye in [leftEye, rightEye]) {
        canvas.drawCircle(eye, w * 0.072, Paint()..color = const Color(0xFF263238));
        canvas.drawCircle(
          Offset(eye.dx - w * 0.022, eye.dy - w * 0.022),
          w * 0.024,
          Paint()..color = Colors.white,
        );
      }

      // Gözyaşı damlası
      final tearTop = Offset(leftEye.dx - w * 0.05, leftEye.dy + h * 0.08);
      final tearPath = Path()
        ..moveTo(tearTop.dx, tearTop.dy)
        ..quadraticBezierTo(
          tearTop.dx - w * 0.045,
          tearTop.dy + h * 0.08,
          tearTop.dx,
          tearTop.dy + h * 0.11,
        )
        ..quadraticBezierTo(
          tearTop.dx + w * 0.045,
          tearTop.dy + h * 0.08,
          tearTop.dx,
          tearTop.dy,
        )
        ..close();
      canvas.drawPath(
        tearPath,
        Paint()..color = const Color(0xFF40C4FF),
      );
    } else {
      // Neşeli / Parlak çok-katmanlı gözler
      final eyeR = w * 0.084;
      for (final eye in [leftEye, rightEye]) {
        // Koyu derin göz bebeği
        canvas.drawCircle(
          eye,
          eyeR,
          Paint()..color = const Color(0xFF1A2332),
        );
        // Alt iris mavi parıltısı
        canvas.drawArc(
          Rect.fromCircle(center: eye, radius: eyeR * 0.72),
          0.2 * pi,
          0.6 * pi,
          false,
          Paint()
            ..color = const Color(0xFF40C4FF).withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = eyeR * 0.28
            ..strokeCap = StrokeCap.round,
        );
        // Ana büyük parlama noktası
        canvas.drawCircle(
          Offset(eye.dx - eyeR * 0.34, eye.dy - eyeR * 0.34),
          eyeR * 0.34,
          Paint()..color = Colors.white,
        );
        // İkincil minik parlama noktası
        canvas.drawCircle(
          Offset(eye.dx + eyeR * 0.32, eye.dy + eyeR * 0.28),
          eyeR * 0.16,
          Paint()..color = Colors.white.withValues(alpha: 0.9),
        );
      }

      // Tatlı kaşlar
      final browPaint = Paint()
        ..color = const Color(0xFF546E7A).withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(leftEye.dx, leftEye.dy - h * 0.11),
          width: w * 0.14,
          height: h * 0.07,
        ),
        1.15 * pi,
        0.7 * pi,
        false,
        browPaint,
      );
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(rightEye.dx, rightEye.dy - h * 0.11),
          width: w * 0.14,
          height: h * 0.07,
        ),
        1.15 * pi,
        0.7 * pi,
        false,
        browPaint,
      );
    }

    // 3. AĞIZ
    final mouthCenter = Offset(center.dx, center.dy + h * 0.035);
    final mouthStroke = Paint()
      ..color = const Color(0xFF263238)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.034
      ..strokeCap = StrokeCap.round;

    if (mood == MascotMood.dirtyMicrobes) {
      final mouthPath = Path()
        ..moveTo(mouthCenter.dx - w * 0.13, mouthCenter.dy + h * 0.04)
        ..quadraticBezierTo(
          mouthCenter.dx - w * 0.06,
          mouthCenter.dy - h * 0.03,
          mouthCenter.dx,
          mouthCenter.dy + h * 0.01,
        )
        ..quadraticBezierTo(
          mouthCenter.dx + w * 0.06,
          mouthCenter.dy + h * 0.05,
          mouthCenter.dx + w * 0.13,
          mouthCenter.dy - h * 0.01,
        );
      canvas.drawPath(mouthPath, mouthStroke);
    } else if (mood == MascotMood.sleepy) {
      canvas.drawOval(
        Rect.fromCenter(center: mouthCenter, width: w * 0.09, height: h * 0.10),
        Paint()..color = const Color(0xFF37474F),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(mouthCenter.dx, mouthCenter.dy + h * 0.02),
          width: w * 0.055,
          height: h * 0.04,
        ),
        Paint()..color = const Color(0xFFFF8A80),
      );
    } else if (mood == MascotMood.sparkling) {
      // Büyük sevimli açık gülüş + pembe dil
      final smilePath = Path()
        ..moveTo(mouthCenter.dx - w * 0.15, mouthCenter.dy - h * 0.01)
        ..quadraticBezierTo(
          mouthCenter.dx,
          mouthCenter.dy + h * 0.16,
          mouthCenter.dx + w * 0.15,
          mouthCenter.dy - h * 0.01,
        )
        ..close();
      canvas.drawPath(smilePath, Paint()..color = const Color(0xFF263238));

      canvas.save();
      canvas.clipPath(smilePath);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(mouthCenter.dx, mouthCenter.dy + h * 0.09),
          width: w * 0.16,
          height: h * 0.095,
        ),
        Paint()..color = const Color(0xFFFF6E87),
      );
      canvas.restore();
    } else {
      // Sıcak, mutlu gülüş
      final smilePath = Path()
        ..moveTo(mouthCenter.dx - w * 0.14, mouthCenter.dy)
        ..quadraticBezierTo(
          mouthCenter.dx,
          mouthCenter.dy + h * 0.13,
          mouthCenter.dx + w * 0.14,
          mouthCenter.dy,
        );
      canvas.drawPath(smilePath, mouthStroke);
    }
  }

  void _drawMicrobes(
    Canvas canvas,
    Offset center,
    double w,
    double h,
    double wave,
  ) {
    // Kostüm ve yüzle çakışmaması için dış kenarlara dengelenmiş konumlar
    final configs = [
      (Offset(center.dx - w * 0.44, center.dy + h * 0.30 + wave * 2), const Color(0xFF8E24AA), w * 0.090),
      (Offset(center.dx + w * 0.40, center.dy - h * 0.27 - wave * 2), const Color(0xFF7CB342), w * 0.084),
      (Offset(center.dx + w * 0.43, center.dy + h * 0.27 + wave * 1.5), const Color(0xFF5E35B1), w * 0.076),
    ];

    for (final (pos, color, r) in configs) {
      // 6 minik diken
      final spikePaint = Paint()
        ..color = color
        ..strokeWidth = r * 0.30
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 6; i++) {
        final angle = i * pi / 3;
        canvas.drawLine(
          pos,
          Offset(pos.dx + cos(angle) * r * 1.45, pos.dy + sin(angle) * r * 1.45),
          spikePaint,
        );
      }
      // Gövde
      canvas.drawCircle(pos, r, Paint()..color = color);
      // Yaramaz beyaz gözler
      canvas.drawCircle(
        Offset(pos.dx - r * 0.32, pos.dy - r * 0.12),
        r * 0.22,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(pos.dx + r * 0.32, pos.dy - r * 0.12),
        r * 0.22,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(pos.dx - r * 0.30, pos.dy - r * 0.10),
        r * 0.10,
        Paint()..color = const Color(0xFF1A2332),
      );
      canvas.drawCircle(
        Offset(pos.dx + r * 0.30, pos.dy - r * 0.10),
        r * 0.10,
        Paint()..color = const Color(0xFF1A2332),
      );
    }
  }

  void _drawSparkles(
    Canvas canvas,
    Offset center,
    double w,
    double h,
    double wave,
  ) {
    final pulse = 0.85 + (wave.abs() * 0.30);
    final hasTool = toolId != 'tool_none' && toolId.isNotEmpty;
    // Sağ elde alet varsa sağ-üst ışıltıyı hafifçe yukarı-içeri kaydır
    final topRightPos = hasTool
        ? Offset(center.dx + w * 0.44, center.dy - h * 0.46)
        : Offset(center.dx + w * 0.56, center.dy - h * 0.22);

    final sparkles = [
      (Offset(center.dx - w * 0.56, center.dy - h * 0.26), w * 0.105 * pulse, const Color(0xFFFFD54F)),
      (topRightPos, w * 0.090 * (1.85 - pulse), const Color(0xFF40C4FF)),
      (Offset(center.dx - w * 0.46, center.dy + h * 0.36), w * 0.078 * (1.85 - pulse), const Color(0xFFFFAB40)),
      (Offset(center.dx + w * 0.46, center.dy + h * 0.36), w * 0.095 * pulse, const Color(0xFFFFD54F)),
    ];

    for (final (pos, r, color) in sparkles) {
      _drawFourPointSparkle(canvas, pos, r, Paint()..color = color);
      canvas.drawCircle(pos, r * 0.24, Paint()..color = Colors.white);
    }
  }

  void _drawSleepyZzz(
    Canvas canvas,
    Offset center,
    double w,
    double h,
    double wave,
  ) {
    // Sağ elde aletle çakışmaması için sol-üst bölgeye konumlandırıldı
    final zPaint = Paint()
      ..color = const Color(0xFF5C6BC0).withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.026
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final p1 = Offset(center.dx - w * 0.58, center.dy - h * 0.30 - wave * 3);
    final s1 = w * 0.088;
    final z1 = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p1.dx + s1, p1.dy)
      ..lineTo(p1.dx, p1.dy + s1)
      ..lineTo(p1.dx + s1, p1.dy + s1);
    canvas.drawPath(z1, zPaint);

    final p2 = Offset(center.dx - w * 0.67, center.dy - h * 0.44 + wave * 2);
    final s2 = w * 0.064;
    final z2 = Path()
      ..moveTo(p2.dx, p2.dy)
      ..lineTo(p2.dx + s2, p2.dy)
      ..lineTo(p2.dx, p2.dy + s2)
      ..lineTo(p2.dx + s2, p2.dy + s2);
    canvas.drawPath(z2, zPaint..strokeWidth = w * 0.020);
  }

  void _drawHat(Canvas canvas, Offset center, double w, double h) {
    final hatBase = Offset(center.dx, center.dy - h * 0.43);

    if (hatId == 'hat_crown') {
      // Kavisli tabanlı Altın Taç (çift tepeli kafaya oturur)
      final crownRect = Rect.fromCenter(
        center: Offset(hatBase.dx, hatBase.dy - h * 0.08),
        width: w * 0.62,
        height: h * 0.34,
      );
      final crownPath = Path()
        ..moveTo(hatBase.dx - w * 0.28, hatBase.dy + h * 0.07)
        ..lineTo(hatBase.dx - w * 0.30, hatBase.dy - h * 0.16)
        ..lineTo(hatBase.dx - w * 0.13, hatBase.dy - h * 0.04)
        ..lineTo(hatBase.dx, hatBase.dy - h * 0.25)
        ..lineTo(hatBase.dx + w * 0.13, hatBase.dy - h * 0.04)
        ..lineTo(hatBase.dx + w * 0.30, hatBase.dy - h * 0.16)
        ..lineTo(hatBase.dx + w * 0.28, hatBase.dy + h * 0.07)
        ..quadraticBezierTo(
          hatBase.dx,
          hatBase.dy + h * 0.13,
          hatBase.dx - w * 0.28,
          hatBase.dy + h * 0.07,
        )
        ..close();

      canvas.drawShadow(crownPath, Colors.black.withValues(alpha: 0.22), 5, true);
      canvas.drawPath(
        crownPath,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF176), Color(0xFFFFB300), Color(0xFFFF8F00)],
          ).createShader(crownRect),
      );

      // Altın yüzey diyagonal parlama şeridi
      canvas.save();
      canvas.clipPath(crownPath);
      canvas.drawLine(
        Offset(hatBase.dx - w * 0.20, hatBase.dy - h * 0.26),
        Offset(hatBase.dx + w * 0.04, hatBase.dy + h * 0.14),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.34)
          ..strokeWidth = w * 0.08,
      );
      canvas.restore();

      canvas.drawPath(
        crownPath,
        Paint()
          ..color = const Color(0xFFE65100)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.022
          ..strokeJoin = StrokeJoin.round,
      );

      // Kavisli alt kırmızı kadife şerit
      final bandPath = Path()
        ..moveTo(hatBase.dx - w * 0.27, hatBase.dy + h * 0.01)
        ..quadraticBezierTo(
          hatBase.dx,
          hatBase.dy + h * 0.06,
          hatBase.dx + w * 0.27,
          hatBase.dy + h * 0.01,
        )
        ..lineTo(hatBase.dx + w * 0.27, hatBase.dy + h * 0.075)
        ..quadraticBezierTo(
          hatBase.dx,
          hatBase.dy + h * 0.125,
          hatBase.dx - w * 0.27,
          hatBase.dy + h * 0.075,
        )
        ..close();
      canvas.drawPath(bandPath, Paint()..color = const Color(0xFFD81B60));

      // Konturlu zirve inci topları (beyaz arka planda da net görünür)
      final pearlFill = Paint()..color = const Color(0xFFFFF8E1);
      final pearlStroke = Paint()
        ..color = const Color(0xFFE65100).withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.014;
      for (final (pos, r) in [
        (Offset(hatBase.dx, hatBase.dy - h * 0.26), w * 0.036),
        (Offset(hatBase.dx - w * 0.30, hatBase.dy - h * 0.17), w * 0.028),
        (Offset(hatBase.dx + w * 0.30, hatBase.dy - h * 0.17), w * 0.028),
      ]) {
        canvas.drawCircle(pos, r, pearlFill);
        canvas.drawCircle(pos, r, pearlStroke);
      }

      // Parıltılı mücevherler (yakut, zümrüt, safir)
      for (final (pos, r, color) in [
        (Offset(hatBase.dx, hatBase.dy - h * 0.07), w * 0.044, const Color(0xFFE91E63)),
        (Offset(hatBase.dx - w * 0.16, hatBase.dy - h * 0.01), w * 0.030, const Color(0xFF00E676)),
        (Offset(hatBase.dx + w * 0.16, hatBase.dy - h * 0.01), w * 0.030, const Color(0xFF40C4FF)),
      ]) {
        canvas.drawCircle(pos, r * 1.18, Paint()..color = const Color(0xFFFFD54F));
        canvas.drawCircle(pos, r, Paint()..color = color);
        canvas.drawCircle(
          Offset(pos.dx - r * 0.30, pos.dy - r * 0.30),
          r * 0.30,
          Paint()..color = Colors.white.withValues(alpha: 0.85),
        );
      }
    } else if (hatId == 'hat_cap') {
      // Dinamik -5° eğimli, kavisli oturan Spor Şapka
      canvas.save();
      canvas.translate(hatBase.dx, hatBase.dy + h * 0.02);
      canvas.rotate(-0.08);

      final capRect = Rect.fromCenter(
        center: Offset(0, 0),
        width: w * 0.64,
        height: h * 0.42,
      );
      // Kavisli alt tabanlı kubbe
      final domePath = Path()
        ..arcTo(capRect, pi, pi, false)
        ..quadraticBezierTo(0, h * 0.07, -w * 0.32, 0)
        ..close();

      canvas.drawShadow(domePath, Colors.black.withValues(alpha: 0.20), 4, true);
      canvas.drawPath(
        domePath,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF40C4FF), Color(0xFF2979FF), Color(0xFF1565C0)],
          ).createShader(capRect),
      );

      // Panel dikiş çizgileri
      final stitchPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.014;
      canvas.drawPath(
        Path()
          ..moveTo(-w * 0.16, h * 0.02)
          ..quadraticBezierTo(-w * 0.14, -h * 0.12, 0, -h * 0.20),
        stitchPaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(w * 0.16, h * 0.02)
          ..quadraticBezierTo(w * 0.14, -h * 0.12, 0, -h * 0.20),
        stitchPaint,
      );

      // Kubbe konturu
      canvas.drawPath(
        domePath,
        Paint()
          ..color = const Color(0xFF0D47A1).withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.018,
      );

      // Üst düğme
      canvas.drawCircle(
        Offset(0, -h * 0.21),
        w * 0.038,
        Paint()..color = const Color(0xFF0D47A1),
      );

      // Ön beyaz rozet + yıldız
      canvas.drawCircle(
        Offset(-w * 0.02, -h * 0.09),
        w * 0.068,
        Paint()..color = Colors.white,
      );
      _drawFivePointStar(
        canvas,
        Offset(-w * 0.02, -h * 0.09),
        w * 0.044,
        Paint()..color = const Color(0xFFFFB300),
      );

      // Kavisli siperlik (daha tok ve fırça yıldızına çarpmayan oran)
      final visorPath = Path()
        ..moveTo(w * 0.04, -h * 0.01)
        ..quadraticBezierTo(w * 0.40, -h * 0.04, w * 0.45, h * 0.05)
        ..quadraticBezierTo(w * 0.24, h * 0.10, 0, h * 0.05)
        ..close();
      canvas.drawShadow(visorPath, Colors.black.withValues(alpha: 0.20), 3, true);
      canvas.drawPath(
        visorPath,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF1976D2), Color(0xFF0D47A1)],
          ).createShader(visorPath.getBounds()),
      );

      canvas.restore();
    } else if (hatId == 'hat_grad') {
      // Kavisli oturan, sol püsküllü ve koyu temada belirgin Mezuniyet Kepi
      final basePath = Path()
        ..moveTo(hatBase.dx - w * 0.26, hatBase.dy - h * 0.05)
        ..lineTo(hatBase.dx + w * 0.26, hatBase.dy - h * 0.05)
        ..lineTo(hatBase.dx + w * 0.24, hatBase.dy + h * 0.07)
        ..quadraticBezierTo(
          hatBase.dx,
          hatBase.dy + h * 0.13,
          hatBase.dx - w * 0.24,
          hatBase.dy + h * 0.07,
        )
        ..close();
      canvas.drawPath(basePath, Paint()..color = const Color(0xFF1E293B));
      canvas.drawPath(
        basePath,
        Paint()
          ..color = const Color(0xFF94A3B8).withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.014,
      );

      // Üst eşkenar dörtgen kep
      final board = Path()
        ..moveTo(hatBase.dx, hatBase.dy - h * 0.25)
        ..lineTo(hatBase.dx + w * 0.42, hatBase.dy - h * 0.11)
        ..lineTo(hatBase.dx, hatBase.dy + h * 0.03)
        ..lineTo(hatBase.dx - w * 0.42, hatBase.dy - h * 0.11)
        ..close();

      canvas.drawShadow(board, Colors.black.withValues(alpha: 0.25), 5, true);
      canvas.drawPath(
        board,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF475569), Color(0xFF1E293B)],
          ).createShader(board.getBounds()),
      );
      // Koyu temada ayrışan açık rim kontur
      canvas.drawPath(
        board,
        Paint()
          ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.018
          ..strokeJoin = StrokeJoin.round,
      );

      // Altın düğme & SOL tarafa sarkan püskül (sağdaki aletle çakışma sıfır!)
      final centerBtn = Offset(hatBase.dx, hatBase.dy - h * 0.11);
      final tasselCorner = Offset(hatBase.dx - w * 0.34, hatBase.dy - h * 0.05);
      final tasselTip = Offset(hatBase.dx - w * 0.35, hatBase.dy + h * 0.09);
      canvas.drawLine(
        centerBtn,
        tasselCorner,
        Paint()
          ..color = const Color(0xFFFFCA28)
          ..strokeWidth = w * 0.024
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        tasselCorner,
        tasselTip,
        Paint()
          ..color = const Color(0xFFFFB300)
          ..strokeWidth = w * 0.026
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(centerBtn, w * 0.032, Paint()..color = const Color(0xFFFFCA28));
      canvas.drawOval(
        Rect.fromCenter(center: tasselTip, width: w * 0.068, height: h * 0.09),
        Paint()..color = const Color(0xFFFFB300),
      );
    }
  }

  void _drawTool(
    Canvas canvas,
    Offset center,
    double w,
    double h,
    double wave,
  ) {
    final handPos =
        Offset(center.dx + w * 0.60, center.dy + h * 0.03 + wave * h * 0.021);

    if (toolId == 'tool_sparkle_brush') {
      canvas.save();
      canvas.translate(handPos.dx, handPos.dy);
      canvas.rotate(0.28 + wave * 0.045);

      // Ergonomik gradyan sap
      final handleRect = Rect.fromCenter(
        center: Offset(0, -h * 0.05),
        width: w * 0.09,
        height: h * 0.54,
      );
      final handleRRect =
          RRect.fromRectAndRadius(handleRect, Radius.circular(w * 0.045));
      canvas.drawRRect(
        handleRRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF40C4FF), Color(0xFF2979FF), Color(0xFF1565C0)],
          ).createShader(handleRect),
      );
      // Sap tutuş parıltısı
      canvas.drawLine(
        Offset(-w * 0.015, -h * 0.13),
        Offset(-w * 0.015, h * 0.13),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.45)
          ..strokeWidth = w * 0.020
          ..strokeCap = StrokeCap.round,
      );

      // Fırça kafası ve detaylı kıl çizgileri
      final bristleRect = Rect.fromLTWH(-w * 0.13, -h * 0.34, w * 0.17, h * 0.14);
      final bristleRRect =
          RRect.fromRectAndRadius(bristleRect, Radius.circular(w * 0.03));
      canvas.drawRRect(bristleRRect, Paint()..color = Colors.white);

      // 3 ince kıl bölme çizgisi
      final bristleLinePaint = Paint()
        ..color = const Color(0xFF90CAF9)
        ..strokeWidth = w * 0.012;
      for (final dy in [-h * 0.305, -h * 0.270, -h * 0.235]) {
        canvas.drawLine(
          Offset(-w * 0.12, dy),
          Offset(-w * 0.01, dy),
          bristleLinePaint,
        );
      }

      canvas.drawRRect(
        bristleRRect,
        Paint()
          ..color = const Color(0xFF64B5F6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.016,
      );

      // Kılların ucunda dalgalı parlak mint diş macunu
      final pastePath = Path()
        ..moveTo(-w * 0.12, -h * 0.335)
        ..cubicTo(
          -w * 0.21,
          -h * 0.31,
          -w * 0.15,
          -h * 0.26,
          -w * 0.19,
          -h * 0.23,
        )
        ..quadraticBezierTo(-w * 0.15, -h * 0.20, -w * 0.11, -h * 0.22);
      canvas.drawPath(
        pastePath,
        Paint()
          ..color = const Color(0xFF2DD4BF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.044
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        pastePath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.014
          ..strokeCap = StrokeCap.round,
      );

      // Fırça ucu ışıltısı
      _drawFourPointSparkle(
        canvas,
        Offset(-w * 0.14, -h * 0.39),
        w * 0.068,
        Paint()..color = const Color(0xFFFFD54F),
      );

      canvas.restore();
      _drawHandGrip(canvas, handPos, w);
    } else if (toolId == 'tool_magic_wand') {
      canvas.save();
      canvas.translate(handPos.dx, handPos.dy);
      canvas.rotate(0.28 + wave * 0.05);

      // Mor-altın sihirli asa sapı (dengeli boy — sıfır taşma)
      final wandRect = Rect.fromCenter(
        center: Offset(0, -h * 0.05),
        width: w * 0.066,
        height: h * 0.50,
      );
      final wandRRect =
          RRect.fromRectAndRadius(wandRect, Radius.circular(w * 0.034));
      canvas.drawRRect(
        wandRRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFA78BFA), Color(0xFF7C3AED), Color(0xFF4C1D95)],
          ).createShader(wandRect),
      );

      // Sap üzerinde altın spiral şeritler
      canvas.save();
      canvas.clipRRect(wandRRect);
      final ribbonPaint = Paint()
        ..color = const Color(0xFFFFD54F).withValues(alpha: 0.78)
        ..strokeWidth = w * 0.016
        ..strokeCap = StrokeCap.round;
      for (final yOff in [-h * 0.20, -h * 0.08, h * 0.04, h * 0.14]) {
        canvas.drawLine(
          Offset(-w * 0.04, yOff - h * 0.025),
          Offset(w * 0.04, yOff + h * 0.025),
          ribbonPaint,
        );
      }
      canvas.restore();

      // Yıldız altı altın halka
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(0, -h * 0.27),
            width: w * 0.095,
            height: h * 0.032,
          ),
          Radius.circular(w * 0.02),
        ),
        Paint()..color = const Color(0xFFFFB300),
      );

      // Yıldız etrafında sihirli hale
      final starPos = Offset(0, -h * 0.33);
      canvas.drawCircle(
        starPos,
        w * 0.16,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFD54F).withValues(alpha: 0.52),
              const Color(0xFFFFD54F).withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: starPos, radius: w * 0.16)),
      );

      // 5 köşeli parlayan altın yıldız
      _drawFivePointStar(
        canvas,
        starPos,
        w * 0.12,
        Paint()..color = const Color(0xFFFFCA28),
      );
      _drawFivePointStar(
        canvas,
        starPos,
        w * 0.064,
        Paint()..color = const Color(0xFFFFF8E1),
      );

      // Sihirli parıltı tanecikleri (sınır içinde)
      canvas.drawCircle(
        Offset(-w * 0.11, -h * 0.41),
        w * 0.020,
        Paint()..color = const Color(0xFF40C4FF),
      );
      canvas.drawCircle(
        Offset(w * 0.10, -h * 0.39),
        w * 0.017,
        Paint()..color = const Color(0xFFFF80AB),
      );

      canvas.restore();
      _drawHandGrip(canvas, handPos, w);
    }
  }

  /// Alet sapını ön katmandan kavrayan sevimli el/başparmak dokunuşu
  void _drawHandGrip(Canvas canvas, Offset handPos, double w) {
    final isDirty = mood == MascotMood.dirtyMicrobes;
    final fillColor = isDirty ? const Color(0xFFE5ECC8) : const Color(0xFFF3F9FF);
    final strokeColor =
        isDirty ? const Color(0xFF8EA16F) : const Color(0xFF84C1F5);

    final gripRect = Rect.fromCenter(
      center: Offset(handPos.dx - w * 0.01, handPos.dy + w * 0.005),
      width: w * 0.125,
      height: w * 0.095,
    );
    canvas.drawOval(gripRect, Paint()..color = fillColor);
    canvas.drawOval(
      gripRect,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022,
    );
  }

  void _drawFivePointStar(Canvas canvas, Offset center, double r, Paint paint) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final radius = i.isEven ? r : r * 0.44;
      final angle = (i * pi / 5) - pi / 2;
      final x = center.dx + radius * cos(angle);
      final y = center.dy + radius * sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawFourPointSparkle(Canvas canvas, Offset pos, double r, Paint paint) {
    final inner = r * 0.28;
    final path = Path()
      ..moveTo(pos.dx, pos.dy - r)
      ..lineTo(pos.dx + inner, pos.dy - inner)
      ..lineTo(pos.dx + r, pos.dy)
      ..lineTo(pos.dx + inner, pos.dy + inner)
      ..lineTo(pos.dx, pos.dy + r)
      ..lineTo(pos.dx - inner, pos.dy + inner)
      ..lineTo(pos.dx - r, pos.dy)
      ..lineTo(pos.dx - inner, pos.dy - inner)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant MascotPainter oldDelegate) {
    return oldDelegate.mood != mood ||
        oldDelegate.hatId != hatId ||
        oldDelegate.costumeId != costumeId ||
        oldDelegate.toolId != toolId ||
        oldDelegate.animationValue != animationValue;
  }
}
