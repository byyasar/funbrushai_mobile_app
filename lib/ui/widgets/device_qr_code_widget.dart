import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

/// Renders a high-contrast QR code on a mandatory pure white rounded card
/// (including in Dark Mode) with a minimum 16dp quiet zone for reliable scanning.
class DeviceQrCodeWidget extends StatelessWidget {
  final String data;
  final double size;
  final EdgeInsets padding;

  const DeviceQrCodeWidget({
    super.key,
    required this.data,
    this.size = 240,
    this.padding = const EdgeInsets.all(16),
  });

  static const double _minQuietZone = 16.0;

  @override
  Widget build(BuildContext context) {
    final qrCode = QrCode.fromData(
      data: data,
      errorCorrectLevel: QrErrorCorrectLevel.M,
    );
    final qrImage = QrImage(qrCode);

    final effectivePadding = EdgeInsets.fromLTRB(
      math.max(_minQuietZone, padding.left),
      math.max(_minQuietZone, padding.top),
      math.max(_minQuietZone, padding.right),
      math.max(_minQuietZone, padding.bottom),
    );

    return Container(
      padding: effectivePadding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _DeviceQrPainter(
            data: data,
            qrImage: qrImage,
          ),
        ),
      ),
    );
  }
}

class _DeviceQrPainter extends CustomPainter {
  final String data;
  final QrImage qrImage;

  const _DeviceQrPainter({
    required this.data,
    required this.qrImage,
  });

  static const double _moduleOverlap = 0.3;

  @override
  void paint(Canvas canvas, Size size) {
    final moduleCount = qrImage.moduleCount;
    if (moduleCount <= 0) return;

    final double shortestSide = math.min(size.width, size.height);
    final double moduleSize = shortestSide / moduleCount;
    final double totalSize = moduleSize * moduleCount;
    final double offsetX = (size.width - totalSize) / 2;
    final double offsetY = (size.height - totalSize) / 2;

    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (int row = 0; row < moduleCount; row++) {
      for (int col = 0; col < moduleCount; col++) {
        if (!qrImage.isDark(row, col)) continue;

        final double left = offsetX + col * moduleSize;
        final double top = offsetY + row * moduleSize;
        final double width =
            col == moduleCount - 1 ? moduleSize : moduleSize + _moduleOverlap;
        final double height =
            row == moduleCount - 1 ? moduleSize : moduleSize + _moduleOverlap;

        canvas.drawRect(
          Rect.fromLTWH(left, top, width, height),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DeviceQrPainter oldDelegate) {
    return oldDelegate.data != data;
  }
}
