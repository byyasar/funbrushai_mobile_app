import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Diş fırçası şeklinde özel vektör ikonu.
class ToothbrushIcon extends StatelessWidget {
  final double size;
  final Color color;
  final Color? pasteColor;

  const ToothbrushIcon({
    super.key,
    this.size = 24,
    required this.color,
    this.pasteColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ToothbrushIconPainter(
          color: color,
          pasteColor: pasteColor ?? color.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}

class _ToothbrushIconPainter extends CustomPainter {
  final Color color;
  final Color pasteColor;

  const _ToothbrushIconPainter({
    required this.color,
    required this.pasteColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    // Çapraz diş fırçası duruşu (sol alttan sağ üste)
    canvas.rotate(-math.pi / 4.5);

    // Hafif aşağı kaydır ki kıllar + macun tam ortalansın
    canvas.translate(0, s * 0.06);

    final bodyPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // 1. Ergonomik sap + boyun + kafa tabanı
    final handlePath = Path()
      ..moveTo(-s * 0.45, -s * 0.06)
      ..quadraticBezierTo(-s * 0.49, 0, -s * 0.45, s * 0.065)
      ..lineTo(-s * 0.02, s * 0.055)
      ..quadraticBezierTo(s * 0.08, s * 0.05, s * 0.16, s * 0.055)
      ..lineTo(s * 0.42, s * 0.055)
      ..quadraticBezierTo(s * 0.47, s * 0.055, s * 0.47, 0)
      ..quadraticBezierTo(s * 0.47, -s * 0.055, s * 0.42, -s * 0.055)
      ..lineTo(s * 0.15, -s * 0.055)
      ..quadraticBezierTo(s * 0.07, -s * 0.055, -s * 0.02, -s * 0.07)
      ..close();

    canvas.drawPath(handlePath, bodyPaint);

    // Sap üzerinde hafif tutuş detayı
    final gripPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.032
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    canvas.drawLine(
      Offset(-s * 0.36, 0),
      Offset(-s * 0.14, 0),
      gripPaint,
    );

    // 2. Fırça kılları (5 adet belirgin kıl)
    final bristlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.044
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    const bristleCount = 5;
    final startX = s * 0.175;
    final endX = s * 0.415;
    final step = (endX - startX) / (bristleCount - 1);

    for (int i = 0; i < bristleCount; i++) {
      final x = startX + i * step;
      canvas.drawLine(
        Offset(x, -s * 0.06),
        Offset(x, -s * 0.21),
        bristlePaint,
      );
    }

    // 3. Kılların üzerinde hafif diş macunu dalgası
    final pastePaint = Paint()
      ..color = pasteColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.058
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final pastePath = Path()
      ..moveTo(s * 0.17, -s * 0.245)
      ..quadraticBezierTo(s * 0.24, -s * 0.32, s * 0.30, -s * 0.255)
      ..quadraticBezierTo(s * 0.36, -s * 0.195, s * 0.425, -s * 0.265);

    canvas.drawPath(pastePath, pastePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ToothbrushIconPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.pasteColor != pasteColor;
}
