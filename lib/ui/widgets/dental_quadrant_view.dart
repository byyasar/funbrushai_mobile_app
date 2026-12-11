import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Üst ve alt çene dişlerini 4 bölge (Üst Sağ, Üst Sol, Alt Sol, Alt Sağ)
/// halinde gösteren, aktif bölgeyi canlı parlama ile vurgulayan widget.
class DentalQuadrantView extends StatefulWidget {
  final int elapsedSeconds;
  final int targetSeconds;
  final int activeQuarterIndex;
  final bool isRunning;
  final bool isCompleted;
  final List<String> quarterLabels;

  const DentalQuadrantView({
    super.key,
    required this.elapsedSeconds,
    this.targetSeconds = 120,
    required this.activeQuarterIndex,
    required this.isRunning,
    required this.isCompleted,
    this.quarterLabels = const [
      'Üst Sağ',
      'Üst Sol',
      'Alt Sol',
      'Alt Sağ',
    ],
  });

  @override
  State<DentalQuadrantView> createState() => _DentalQuadrantViewState();
}

class _DentalQuadrantViewState extends State<DentalQuadrantView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant DentalQuadrantView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isRunning != widget.isRunning ||
        oldWidget.isCompleted != widget.isCompleted) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    if (widget.isRunning && !widget.isCompleted) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
      _pulseController.value = 0.0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  int get _quarterRemainingSeconds {
    if (widget.isCompleted) return 0;
    final quarterSize = widget.targetSeconds ~/ 4;
    final currentQuarterEnd = (widget.activeQuarterIndex + 1) * quarterSize;
    return (currentQuarterEnd - widget.elapsedSeconds).clamp(0, quarterSize);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quarterSize = widget.targetSeconds ~/ 4;
    final activeLabel = widget.activeQuarterIndex >= 0 &&
            widget.activeQuarterIndex < widget.quarterLabels.length
        ? widget.quarterLabels[widget.activeQuarterIndex]
        : '';

    final completedFlags = List<bool>.generate(
      4,
      (i) => widget.elapsedSeconds >= (i + 1) * quarterSize,
    );

    final badgeColor = widget.isCompleted
        ? AppColors.greenSuccess
        : (widget.isRunning
            ? AppColors.primary
            : (isDark
                ? AppColors.secondaryTextDark
                : AppColors.secondaryTextLight));

    final badgeText = widget.isCompleted
        ? 'Tüm Bölgeler Tamam!'
        : (widget.isRunning
            ? '$activeLabel • ${_quarterRemainingSeconds}s'
            : (widget.elapsedSeconds > 0
                ? '$activeLabel • ${_quarterRemainingSeconds}s'
                : '1. $activeLabel'));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 176,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              return CustomPaint(
                painter: _DentalQuadrantPainter(
                  activeQuarterIndex: widget.activeQuarterIndex,
                  completedFlags: completedFlags,
                  isRunning: widget.isRunning,
                  isCompleted: widget.isCompleted,
                  pulseValue: _pulseController.value,
                  isDark: isDark,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: isDark ? 0.2 : 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: badgeColor.withValues(alpha: 0.45),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.isCompleted
                    ? Icons.check_circle_rounded
                    : Icons.my_location_rounded,
                size: 13,
                color: badgeColor,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  badgeText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DentalQuadrantPainter extends CustomPainter {
  final int activeQuarterIndex;
  final List<bool> completedFlags;
  final bool isRunning;
  final bool isCompleted;
  final double pulseValue;
  final bool isDark;

  const _DentalQuadrantPainter({
    required this.activeQuarterIndex,
    required this.completedFlags,
    required this.isRunning,
    required this.isCompleted,
    required this.pulseValue,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    final archRy = h * 0.42;
    final archRx = math.min(w * 0.36, archRy * 0.72);
    final jawGap = h * 0.032;

    // 1. Arka plan yumuşak ağız / diş eti çerçevesi
    final mouthBgPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.04)
          : const Color(0xFFFFF1F2).withValues(alpha: 0.75)
      ..style = PaintingStyle.fill;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: archRx * 2.18,
        height: archRy * 2.18,
      ),
      mouthBgPaint,
    );

    // 2. 4 çeyrek arka plan vurguları (aktif = mavi nabız, tamamlanan = yeşil)
    // Bölge indeksleri:
    // 0: Üst Sağ (sağ üst)
    // 1: Üst Sol (sol üst)
    // 2: Alt Sol (sol alt)
    // 3: Alt Sağ (sağ alt)
    final quadrantRects = [
      Rect.fromLTWH(cx + 2, 4, archRx + 10, cy - 6), // 0: Üst Sağ
      Rect.fromLTWH(cx - archRx - 12, 4, archRx + 10, cy - 6), // 1: Üst Sol
      Rect.fromLTWH(cx - archRx - 12, cy + 2, archRx + 10, cy - 6), // 2: Alt Sol
      Rect.fromLTWH(cx + 2, cy + 2, archRx + 10, cy - 6), // 3: Alt Sağ
    ];

    for (int q = 0; q < 4; q++) {
      final isDone = isCompleted || completedFlags[q];
      final isActive = !isCompleted && (isRunning || activeQuarterIndex == q) && activeQuarterIndex == q;

      if (isDone) {
        final fill = Paint()
          ..color = AppColors.greenSuccess.withValues(alpha: isDark ? 0.16 : 0.12)
          ..style = PaintingStyle.fill;
        canvas.drawRRect(
          RRect.fromRectAndRadius(quadrantRects[q], const Radius.circular(14)),
          fill,
        );
      } else if (isActive) {
        final alpha = isRunning
            ? (0.14 + pulseValue * 0.16)
            : (isDark ? 0.16 : 0.10);
        final fill = Paint()
          ..color = AppColors.primary.withValues(alpha: alpha)
          ..style = PaintingStyle.fill;
        final border = Paint()
          ..color = AppColors.primary.withValues(
            alpha: isRunning ? (0.45 + pulseValue * 0.45) : 0.35,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        final rrect = RRect.fromRectAndRadius(
          quadrantRects[q],
          const Radius.circular(14),
        );
        canvas.drawRRect(rrect, fill);
        canvas.drawRRect(rrect, border);
      }
    }

    // 3. İnce 4 bölge ayırıcı kılavuz çizgileri
    final dividerPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.14)
          : Colors.grey.withValues(alpha: 0.28)
      ..strokeWidth = 1.0;

    canvas.drawLine(
      Offset(cx, 6),
      Offset(cx, h - 6),
      dividerPaint,
    );
    canvas.drawLine(
      Offset(cx - archRx - 10, cy),
      Offset(cx + archRx + 10, cy),
      dividerPaint,
    );

    // 4. Her çeyrekte 5 adet diş çizimi
    // Açılar (radyan): Üst yay (-pi .. 0), Alt yay (0 .. pi)
    // 0: Üst Sağ  -> -pi/2 .. 0  (merkezden sağa)
    // 1: Üst Sol  -> -pi/2 .. -pi (merkezden sola)
    // 2: Alt Sol  ->  pi/2 .. pi  (merkezden sola)
    // 3: Alt Sağ  ->  pi/2 .. 0   (merkezden sağa)
    _drawQuadrantTeeth(
      canvas: canvas,
      quadrantIndex: 0,
      center: Offset(cx, cy - jawGap),
      rx: archRx,
      ry: archRy,
      startAngle: -math.pi * 0.44,
      endAngle: -math.pi * 0.06,
      isUpper: true,
    );
    _drawQuadrantTeeth(
      canvas: canvas,
      quadrantIndex: 1,
      center: Offset(cx, cy - jawGap),
      rx: archRx,
      ry: archRy,
      startAngle: -math.pi * 0.56,
      endAngle: -math.pi * 0.94,
      isUpper: true,
    );
    _drawQuadrantTeeth(
      canvas: canvas,
      quadrantIndex: 2,
      center: Offset(cx, cy + jawGap),
      rx: archRx,
      ry: archRy,
      startAngle: math.pi * 0.56,
      endAngle: math.pi * 0.94,
      isUpper: false,
    );
    _drawQuadrantTeeth(
      canvas: canvas,
      quadrantIndex: 3,
      center: Offset(cx, cy + jawGap),
      rx: archRx,
      ry: archRy,
      startAngle: math.pi * 0.44,
      endAngle: math.pi * 0.06,
      isUpper: false,
    );

    // 5. Köşelere küçük 1-4 bölge numaraları
    final numPositions = [
      Offset(cx + archRx + 3, 14), // 1: Üst Sağ
      Offset(cx - archRx - 3, 14), // 2: Üst Sol
      Offset(cx - archRx - 3, h - 14), // 3: Alt Sol
      Offset(cx + archRx + 3, h - 14), // 4: Alt Sağ
    ];

    for (int q = 0; q < 4; q++) {
      final isDone = isCompleted || completedFlags[q];
      final isActive = !isCompleted && activeQuarterIndex == q;
      final labelColor = isDone
          ? AppColors.greenSuccess
          : (isActive
              ? AppColors.primary
              : (isDark ? Colors.white54 : Colors.grey.shade500));

      final tp = TextPainter(
        text: TextSpan(
          text: '${q + 1}',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: labelColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          numPositions[q].dx - tp.width / 2,
          numPositions[q].dy - tp.height / 2,
        ),
      );
    }
  }

  void _drawQuadrantTeeth({
    required Canvas canvas,
    required int quadrantIndex,
    required Offset center,
    required double rx,
    required double ry,
    required double startAngle,
    required double endAngle,
    required bool isUpper,
  }) {
    final isDone = isCompleted || completedFlags[quadrantIndex];
    final isActive = !isCompleted && activeQuarterIndex == quadrantIndex;

    final Color toothFill;
    final Color toothStroke;
    final double strokeWidth;

    if (isDone) {
      toothFill = isDark
          ? const Color(0xFFDCFCE7)
          : const Color(0xFFECFDF5);
      toothStroke = AppColors.greenSuccess;
      strokeWidth = 1.6;
    } else if (isActive) {
      toothFill = isRunning
          ? Color.lerp(
              Colors.white,
              AppColors.primary.withValues(alpha: 0.35),
              pulseValue,
            )!
          : (isDark ? const Color(0xFFDBEAFE) : const Color(0xFFEFF6FF));
      toothStroke = AppColors.primary;
      strokeWidth = isRunning ? (1.8 + pulseValue * 0.7) : 1.7;
    } else {
      toothFill = isDark ? const Color(0xFF334155) : Colors.white;
      toothStroke = isDark
          ? Colors.white.withValues(alpha: 0.25)
          : const Color(0xFFCBD5E1);
      strokeWidth = 1.2;
    }

    final fillPaint = Paint()
      ..color = toothFill
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final strokePaint = Paint()
      ..color = toothStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..isAntiAlias = true;

    const toothCount = 5;
    for (int i = 0; i < toothCount; i++) {
      final t = i / (toothCount - 1);
      final angle = startAngle + (endAngle - startAngle) * t;
      final x = center.dx + rx * math.cos(angle);
      final y = center.dy + ry * math.sin(angle);

      // Ön dişler hafif daha uzun, arka azı dişleri biraz daha geniş
      final toothW = (rx * 0.22) * (1.0 + t * 0.14);
      final toothH = (ry * 0.30) * (1.0 - t * 0.12);

      // Dişi çene yayına dik açıyla hizala
      final tangentAngle = math.atan2(
        ry * math.cos(angle),
        -rx * math.sin(angle),
      );

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(tangentAngle + (isUpper ? 0 : math.pi));

      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: toothW,
        height: toothH,
      );
      final rrect = RRect.fromRectAndCorners(
        rect,
        topLeft: Radius.circular(toothW * 0.42),
        topRight: Radius.circular(toothW * 0.42),
        bottomLeft: Radius.circular(toothW * 0.28),
        bottomRight: Radius.circular(toothW * 0.28),
      );

      // Aktif bölgede yumuşak dış parıltı
      if (isActive && isRunning) {
        final glowPaint = Paint()
          ..color = AppColors.primary.withValues(alpha: 0.22 + pulseValue * 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        canvas.drawRRect(rrect, glowPaint);
      }

      canvas.drawRRect(rrect, fillPaint);
      canvas.drawRRect(rrect, strokePaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _DentalQuadrantPainter oldDelegate) =>
      oldDelegate.activeQuarterIndex != activeQuarterIndex ||
      oldDelegate.isRunning != isRunning ||
      oldDelegate.isCompleted != isCompleted ||
      oldDelegate.pulseValue != pulseValue ||
      oldDelegate.isDark != isDark ||
      !_listEquals(oldDelegate.completedFlags, completedFlags);

  bool _listEquals(List<bool> a, List<bool> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
