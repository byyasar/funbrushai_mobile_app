import 'package:flutter/material.dart';
import '../../../data/models/mascot_item.dart';
import '../../../data/models/mascot_model.dart';
import 'mascot_painter.dart';

/// Gardırop kartlarında emoji yerine ilgili aksesuarın gerçek maskot çizimi
/// önizlemesini gösteren küçük vektör ikon bileşeni.
class MascotAccessoryIcon extends StatelessWidget {
  final MascotItem item;
  final double size;
  final Color? emptyIconColor;

  const MascotAccessoryIcon({
    super.key,
    required this.item,
    this.size = 44,
    this.emptyIconColor,
  });

  @override
  Widget build(BuildContext context) {
    if (item.id.endsWith('_none')) {
      return Icon(
        Icons.block_rounded,
        size: size * 0.52,
        color: emptyIconColor ?? Colors.grey.shade500,
      );
    }

    final hatId =
        item.category == MascotItemCategory.hat ? item.id : 'hat_none';
    final costumeId =
        item.category == MascotItemCategory.costume ? item.id : 'costume_none';
    final toolId =
        item.category == MascotItemCategory.tool ? item.id : 'tool_none';

    // İlgili aksesuarı daha belirgin göstermek için hafif odaklama
    Alignment focusAlignment = Alignment.center;
    double scale = 1.12;
    switch (item.category) {
      case MascotItemCategory.hat:
        focusAlignment = const Alignment(0.0, -0.55);
        scale = 1.32;
        break;
      case MascotItemCategory.costume:
        focusAlignment = const Alignment(0.0, 0.25);
        scale = 1.18;
        break;
      case MascotItemCategory.tool:
        focusAlignment = const Alignment(0.55, -0.10);
        scale = 1.30;
        break;
    }

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: Transform.scale(
          scale: scale,
          alignment: focusAlignment,
          child: CustomPaint(
            size: Size(size, size),
            painter: MascotPainter(
              mood: MascotMood.happy,
              hatId: hatId,
              costumeId: costumeId,
              toolId: toolId,
              animationValue: 0.0,
            ),
          ),
        ),
      ),
    );
  }
}
