import 'dart:math' as math;
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Üst ve alt çene 28 anatomik dişi 4 bölge (Üst Sağ, Üst Sol, Alt Sol, Alt Sağ)
/// halinde at nalı (U) kemerleri üzerinde gösteren, aktif bölgeyi canlı mavi
/// nabız parıltısıyla, tamamlanan bölgeleri ise mint yeşil glow ve tik rozetiyle
/// vurgulayan widget.
class DentalQuadrantView extends StatefulWidget {
  final int elapsedSeconds;
  final int targetSeconds;
  final int activeQuarterIndex;
  final bool isRunning;
  final bool isCompleted;
  final List<String>? quarterLabels;

  const DentalQuadrantView({
    super.key,
    required this.elapsedSeconds,
    this.targetSeconds = 120,
    required this.activeQuarterIndex,
    required this.isRunning,
    required this.isCompleted,
    this.quarterLabels,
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
      duration: const Duration(milliseconds: 1050),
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
    final labels = widget.quarterLabels ??
        [
          'brushing.quarter_upper_right'.tr(),
          'brushing.quarter_upper_left'.tr(),
          'brushing.quarter_lower_left'.tr(),
          'brushing.quarter_lower_right'.tr(),
        ];
    final activeLabel = widget.activeQuarterIndex >= 0 &&
            widget.activeQuarterIndex < labels.length
        ? labels[widget.activeQuarterIndex]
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
        ? 'brushing.all_quarters_done'.tr()
        : (widget.isRunning
            ? '$activeLabel • $_quarterRemainingSeconds ${'common.seconds'.tr()}'
            : (widget.elapsedSeconds > 0
                ? '$activeLabel • $_quarterRemainingSeconds ${'common.seconds'.tr()}'
                : '1. $activeLabel'));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 192,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              final curvedPulse =
                  Curves.easeInOutSine.transform(_pulseController.value);
              return CustomPaint(
                painter: _DentalArchPainter(
                  activeQuarterIndex: widget.activeQuarterIndex,
                  completedFlags: completedFlags,
                  isRunning: widget.isRunning,
                  isCompleted: widget.isCompleted,
                  pulseValue: curvedPulse,
                  isDark: isDark,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: isDark ? 0.18 : 0.10),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: badgeColor.withValues(alpha: isDark ? 0.45 : 0.35),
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
                size: 12.5,
                color: badgeColor,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  badgeText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.05,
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

enum _ToothKind {
  centralIncisor,
  lateralIncisor,
  canine,
  firstPremolar,
  secondPremolar,
  firstMolar,
  secondMolar,
}

class _ToothSpec {
  final _ToothKind kind;
  final double widthWeight;
  final double depthFactor;

  const _ToothSpec(this.kind, this.widthWeight, this.depthFactor);
}

class _BezierSample {
  final Offset point;
  final Offset tangent;
  final double distance;

  const _BezierSample(this.point, this.tangent, this.distance);
}

class _CubicBezier {
  final Offset p0;
  final Offset p1;
  final Offset p2;
  final Offset p3;

  const _CubicBezier(this.p0, this.p1, this.p2, this.p3);

  Offset pointAt(double t) {
    final mt = 1.0 - t;
    final mt2 = mt * mt;
    final t2 = t * t;
    return Offset(
      mt2 * mt * p0.dx +
          3 * mt2 * t * p1.dx +
          3 * mt * t2 * p2.dx +
          t2 * t * p3.dx,
      mt2 * mt * p0.dy +
          3 * mt2 * t * p1.dy +
          3 * mt * t2 * p2.dy +
          t2 * t * p3.dy,
    );
  }

  Offset derivativeAt(double t) {
    final mt = 1.0 - t;
    return Offset(
      3 * mt * mt * (p1.dx - p0.dx) +
          6 * mt * t * (p2.dx - p1.dx) +
          3 * t * t * (p3.dx - p2.dx),
      3 * mt * mt * (p1.dy - p0.dy) +
          6 * mt * t * (p2.dy - p1.dy) +
          3 * t * t * (p3.dy - p2.dy),
    );
  }

  List<_BezierSample> buildArcLengthTable({int steps = 100}) {
    final samples = <_BezierSample>[];
    var total = 0.0;
    var prev = p0;
    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final pt = pointAt(t);
      if (i > 0) {
        total += (pt - prev).distance;
      }
      final deriv = derivativeAt(t);
      final len = deriv.distance;
      final unitTangent = len > 0.0001
          ? Offset(deriv.dx / len, deriv.dy / len)
          : const Offset(1, 0);
      samples.add(_BezierSample(pt, unitTangent, total));
      prev = pt;
    }
    return samples;
  }
}

class _DentalArchPainter extends CustomPainter {
  final int activeQuarterIndex;
  final List<bool> completedFlags;
  final bool isRunning;
  final bool isCompleted;
  final double pulseValue;
  final bool isDark;

  const _DentalArchPainter({
    required this.activeQuarterIndex,
    required this.completedFlags,
    required this.isRunning,
    required this.isCompleted,
    required this.pulseValue,
    required this.isDark,
  });

  // Her çeyrekte orta hattan arkaya doğru 7 anatomik diş
  static const List<_ToothSpec> _upperTeethSpecs = [
    _ToothSpec(_ToothKind.centralIncisor, 0.98, 0.84),
    _ToothSpec(_ToothKind.lateralIncisor, 0.84, 0.80),
    _ToothSpec(_ToothKind.canine, 0.88, 0.86),
    _ToothSpec(_ToothKind.firstPremolar, 0.92, 0.90),
    _ToothSpec(_ToothKind.secondPremolar, 0.96, 0.94),
    _ToothSpec(_ToothKind.firstMolar, 1.24, 1.02),
    _ToothSpec(_ToothKind.secondMolar, 1.16, 0.98),
  ];

  static const List<_ToothSpec> _lowerTeethSpecs = [
    _ToothSpec(_ToothKind.centralIncisor, 0.78, 0.78),
    _ToothSpec(_ToothKind.lateralIncisor, 0.80, 0.80),
    _ToothSpec(_ToothKind.canine, 0.88, 0.85),
    _ToothSpec(_ToothKind.firstPremolar, 0.94, 0.90),
    _ToothSpec(_ToothKind.secondPremolar, 1.00, 0.94),
    _ToothSpec(_ToothKind.firstMolar, 1.26, 1.02),
    _ToothSpec(_ToothKind.secondMolar, 1.18, 0.98),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // Dikey at nalı (U) kemer boyutları - dar ve geniş ekranlarda taşma yapmaz
    final topPad = h * 0.085;
    final bottomPad = h * 0.085;
    final centerGap = h * 0.075;

    final upperApexY = topPad;
    final upperEndY = cy - centerGap;
    final upperHeight = upperEndY - upperApexY;

    final lowerApexY = h - bottomPad;
    final lowerEndY = cy + centerGap;

    final maxArchRx = math.min(w * 0.34, upperHeight * 0.72);
    final upperRx = maxArchRx;
    final lowerRx = maxArchRx * 0.96;

    // 4 çeyrek için kübik Bezier merkez eğrileri
    // 0: Üst Sağ (sağ üst)   -> dir = +1, isUpper = true
    // 1: Üst Sol (sol üst)   -> dir = -1, isUpper = true
    // 2: Alt Sol (sol alt)   -> dir = -1, isUpper = false
    // 3: Alt Sağ (sağ alt)   -> dir = +1, isUpper = false
    final curves = [
      _buildQuadrantCurve(
        cx: cx,
        apexY: upperApexY,
        endY: upperEndY,
        rx: upperRx,
        dir: 1.0,
      ),
      _buildQuadrantCurve(
        cx: cx,
        apexY: upperApexY,
        endY: upperEndY,
        rx: upperRx,
        dir: -1.0,
      ),
      _buildQuadrantCurve(
        cx: cx,
        apexY: lowerApexY,
        endY: lowerEndY,
        rx: lowerRx,
        dir: -1.0,
      ),
      _buildQuadrantCurve(
        cx: cx,
        apexY: lowerApexY,
        endY: lowerEndY,
        rx: lowerRx,
        dir: 1.0,
      ),
    ];

    final tables = curves.map((c) => c.buildArcLengthTable(steps: 96)).toList();
    final avgArcLen = (tables[0].last.distance + tables[2].last.distance) * 0.5;
    final gumBandWidth = (avgArcLen / 5.7).clamp(14.0, 22.0);

    // 1. İnce 4 bölge ayırıcı kılavuz çizgileri (+)
    _drawCenterGuides(
      canvas: canvas,
      cx: cx,
      cy: cy,
      w: w,
      h: h,
      archRx: upperRx,
    );

    // 2. Üst ve alt pembe diş eti kemerleri (temel katman)
    _drawJawGumArch(
      canvas: canvas,
      rightCurve: curves[0],
      leftCurve: curves[1],
      gumBandWidth: gumBandWidth,
    );
    // Üst çene sert damak (hard palate) dolgusu - üst diş eti kemeriyle pürüzsüz bütünleşir
    _drawUpperPalate(
      canvas: canvas,
      cx: cx,
      upperApexY: upperApexY,
      upperEndY: upperEndY,
      rightCurve: curves[0],
      leftCurve: curves[1],
    );
    _drawJawGumArch(
      canvas: canvas,
      rightCurve: curves[3],
      leftCurve: curves[2],
      gumBandWidth: gumBandWidth,
    );

    // 3. Aktif (mavi nabız glow + kontur) ve tamamlanan (yeşil glow) çeyrek vurguları
    for (int q = 0; q < 4; q++) {
      final isDone = isCompleted || completedFlags[q];
      final isActive = !isCompleted && activeQuarterIndex == q;
      if (!isDone && !isActive) continue;

      final isRight = (q == 0 || q == 3);
      final isUpper = (q == 0 || q == 1);
      final clipRect = Rect.fromLTRB(
        isRight ? cx : 0,
        isUpper ? 0 : cy,
        isRight ? w : cx,
        isUpper ? cy : h,
      );

      _drawQuadrantGumHighlight(
        canvas: canvas,
        curve: curves[q],
        clipRect: clipRect,
        gumBandWidth: gumBandWidth,
        isRight: isRight,
        isDone: isDone,
        isActive: isActive,
      );
    }

    // 4. 28 Anatomik oklüzal (üstten görünüm) diş
    for (int q = 0; q < 4; q++) {
      final isUpper = (q == 0 || q == 1);
      final isRight = (q == 0 || q == 3);
      final isDone = isCompleted || completedFlags[q];
      final isActive = !isCompleted && activeQuarterIndex == q;

      _drawQuadrantTeeth(
        canvas: canvas,
        table: tables[q],
        specs: isUpper ? _upperTeethSpecs : _lowerTeethSpecs,
        gumBandWidth: gumBandWidth,
        isUpper: isUpper,
        isRight: isRight,
        isDone: isDone,
        isActive: isActive,
      );
    }

    // 5. Köşe bölge numaraları (1-4) ve tamamlanan bölgeler için yeşil tik (✓) rozeti
    _drawCornerBadges(
      canvas: canvas,
      cx: cx,
      w: w,
      h: h,
      upperRx: upperRx,
      upperApexY: upperApexY,
      lowerApexY: lowerApexY,
    );
  }

  _CubicBezier _buildQuadrantCurve({
    required double cx,
    required double apexY,
    required double endY,
    required double rx,
    required double dir,
  }) {
    final dy = endY - apexY; // Üst çenede pozitif, alt çenede negatif
    return _CubicBezier(
      Offset(cx, apexY),
      Offset(cx + dir * rx * 0.60, apexY),
      Offset(cx + dir * rx * 1.03, apexY + dy * 0.36),
      Offset(cx + dir * rx * 0.90, endY),
    );
  }

  Path _buildCurvePath(_CubicBezier c) {
    return Path()
      ..moveTo(c.p0.dx, c.p0.dy)
      ..cubicTo(c.p1.dx, c.p1.dy, c.p2.dx, c.p2.dy, c.p3.dx, c.p3.dy);
  }

  Path _buildFullArchPath(_CubicBezier leftCurve, _CubicBezier rightCurve) {
    return Path()
      ..moveTo(leftCurve.p3.dx, leftCurve.p3.dy)
      ..cubicTo(
        leftCurve.p2.dx,
        leftCurve.p2.dy,
        leftCurve.p1.dx,
        leftCurve.p1.dy,
        leftCurve.p0.dx,
        leftCurve.p0.dy,
      )
      ..cubicTo(
        rightCurve.p1.dx,
        rightCurve.p1.dy,
        rightCurve.p2.dx,
        rightCurve.p2.dy,
        rightCurve.p3.dx,
        rightCurve.p3.dy,
      );
  }

  void _drawCenterGuides({
    required Canvas canvas,
    required double cx,
    required double cy,
    required double w,
    required double h,
    required double archRx,
  }) {
    final guideColor = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : const Color(0xFFCBD5E1);
    final guidePaint = Paint()
      ..color = guideColor
      ..strokeWidth = 1.05
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final halfHoriz = math.min(w * 0.46, archRx + 24);

    // Dikey orta eksen
    canvas.drawLine(
      Offset(cx, 6),
      Offset(cx, h - 6),
      guidePaint,
    );

    // Yatay orta eksen
    canvas.drawLine(
      Offset(cx - halfHoriz, cy),
      Offset(cx + halfHoriz, cy),
      guidePaint,
    );

    // Yatay çizginin iki ucunda çok zarif küçük ok uçları
    const arrowLen = 3.6;
    const arrowHalfH = 2.4;
    final leftTip = cx - halfHoriz;
    final rightTip = cx + halfHoriz;

    final leftArrow = Path()
      ..moveTo(leftTip + arrowLen, cy - arrowHalfH)
      ..lineTo(leftTip, cy)
      ..lineTo(leftTip + arrowLen, cy + arrowHalfH);
    final rightArrow = Path()
      ..moveTo(rightTip - arrowLen, cy - arrowHalfH)
      ..lineTo(rightTip, cy)
      ..lineTo(rightTip - arrowLen, cy + arrowHalfH);

    final arrowPaint = Paint()
      ..color = guideColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.05
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    canvas.drawPath(leftArrow, arrowPaint);
    canvas.drawPath(rightArrow, arrowPaint);
  }

  void _drawJawGumArch({
    required Canvas canvas,
    required _CubicBezier rightCurve,
    required _CubicBezier leftCurve,
    required double gumBandWidth,
  }) {
    final archPath = _buildFullArchPath(leftCurve, rightCurve);

    // Koyu temada göz yormayan, açık temada canlı yumuşak pembe tonu
    final gumFillColor =
        isDark ? const Color(0xFFE68BB1) : const Color(0xFFF9A8C9);
    final gumOuterEdgeColor =
        isDark ? const Color(0xFFC2648D) : const Color(0xFFE582AC);
    final gumInnerHighlightColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.white.withValues(alpha: 0.28);

    // Yumuşak gölge
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: isDark ? 0.24 : 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = gumBandWidth + 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
    canvas.drawPath(archPath, shadowPaint);

    // Dış kontur katmanı (pembe bandın kenarında ince derinlik)
    final edgePaint = Paint()
      ..color = gumOuterEdgeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = gumBandWidth + 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawPath(archPath, edgePaint);

    // Ana pembe diş eti dolgusu
    final fillPaint = Paint()
      ..color = gumFillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = gumBandWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawPath(archPath, fillPaint);

    // Merkezde hafif yumuşak hacim parıltısı
    final highlightPaint = Paint()
      ..color = gumInnerHighlightColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = gumBandWidth * 0.48
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawPath(archPath, highlightPaint);
  }

  /// Üst çene sert damak (hard palate) dolgusu.
  /// Üst diş kemerinin içini doldurur ve alt kenarı yumuşak ters-U kemerle açılır.
  void _drawUpperPalate({
    required Canvas canvas,
    required double cx,
    required double upperApexY,
    required double upperEndY,
    required _CubicBezier rightCurve,
    required _CubicBezier leftCurve,
  }) {
    final leftEnd = leftCurve.p3;
    final rightEnd = rightCurve.p3;
    final upperH = upperEndY - upperApexY;

    // Alt damak kemerinin tepe yüksekliği (üst çenenin ~%56 aşağısında yumuşak ters-U)
    final archPeakY = upperApexY + upperH * 0.56;
    final ctrlRightX = cx + (rightEnd.dx - cx) * 0.44;
    final ctrlLeftX = cx + (leftEnd.dx - cx) * 0.44;

    final palatePath = Path()
      ..moveTo(leftEnd.dx, leftEnd.dy)
      ..cubicTo(
        leftCurve.p2.dx,
        leftCurve.p2.dy,
        leftCurve.p1.dx,
        leftCurve.p1.dy,
        leftCurve.p0.dx,
        leftCurve.p0.dy,
      )
      ..cubicTo(
        rightCurve.p1.dx,
        rightCurve.p1.dy,
        rightCurve.p2.dx,
        rightCurve.p2.dy,
        rightEnd.dx,
        rightEnd.dy,
      )
      ..cubicTo(
        ctrlRightX,
        archPeakY,
        ctrlLeftX,
        archPeakY,
        leftEnd.dx,
        leftEnd.dy,
      )
      ..close();

    final palateBounds = Rect.fromLTRB(
      leftEnd.dx,
      upperApexY,
      rightEnd.dx,
      upperEndY,
    );

    // Üst diş eti bandıyla pürüzsüz bütünleşen sıcak pembe damak gradyanı
    final palateColors = isDark
        ? const [Color(0xFFE68BB1), Color(0xFFD9789E), Color(0xFFCC6B91)]
        : const [Color(0xFFF9A8C9), Color(0xFFF68E9E), Color(0xFFF38396)];

    final palateFillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: palateColors,
        stops: const [0.0, 0.58, 1.0],
      ).createShader(palateBounds)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(palatePath, palateFillPaint);

    // Damak merkezinde çok hafif doğal derinlik vurgusu
    final softHighlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.06 : 0.14)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, upperApexY + upperH * 0.34),
        width: (rightEnd.dx - leftEnd.dx) * 0.42,
        height: upperH * 0.24,
      ),
      softHighlightPaint,
    );

    // Alt ters-U damak sınırında temiz ince kontur çizgisi
    final lowerArchEdge = Path()
      ..moveTo(rightEnd.dx, rightEnd.dy)
      ..cubicTo(
        ctrlRightX,
        archPeakY,
        ctrlLeftX,
        archPeakY,
        leftEnd.dx,
        leftEnd.dy,
      );
    final edgePaint = Paint()
      ..color = isDark ? const Color(0xFFC2648D) : const Color(0xFFE582AC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawPath(lowerArchEdge, edgePaint);

    // Üst 1. ve 2. bölge ayrımını okunaklı tutan çok ince orta hat çizgisi
    final midArchBottomY = upperEndY * 0.25 + archPeakY * 0.75;
    final midLinePaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.14)
          : Colors.white.withValues(alpha: 0.32)
      ..strokeWidth = 0.9
      ..isAntiAlias = true;
    canvas.drawLine(
      Offset(cx, upperApexY + 6),
      Offset(cx, midArchBottomY - 1.0),
      midLinePaint,
    );
  }

  void _drawQuadrantGumHighlight({
    required Canvas canvas,
    required _CubicBezier curve,
    required Rect clipRect,
    required double gumBandWidth,
    required bool isRight,
    required bool isDone,
    required bool isActive,
  }) {
    final path = _buildCurvePath(curve);
    final gumFillColor =
        isDark ? const Color(0xFFE68BB1) : const Color(0xFFF9A8C9);

    canvas.save();
    canvas.clipRect(clipRect);

    if (isDone) {
      // Tamamlanan çeyrek: yumuşak mint yeşil dış parıltı + ince yeşil kenar
      final glowPaint = Paint()
        ..color = AppColors.greenSuccess.withValues(alpha: isDark ? 0.42 : 0.34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = gumBandWidth + 7.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5);
      canvas.drawPath(path, glowPaint);

      final rimPaint = Paint()
        ..color = AppColors.greenSuccess.withValues(alpha: isDark ? 0.78 : 0.62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = gumBandWidth + 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;
      canvas.drawPath(path, rimPaint);

      // İçteki pembe diş etini koruyarak temiz yeşil halka etkisi ver
      final innerGumPaint = Paint()
        ..color = Color.lerp(gumFillColor, AppColors.greenSuccess, 0.08)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = gumBandWidth - 0.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;
      canvas.drawPath(path, innerGumPaint);
    } else if (isActive) {
      // Aktif çeyrek: canlı mavi nabız glow + parlak mavi dış kontur
      final glowAlpha = isRunning ? (0.36 + pulseValue * 0.34) : 0.26;
      final glowBlur = isRunning ? (5.0 + pulseValue * 3.5) : 4.0;
      final glowPaint = Paint()
        ..color = AppColors.primary.withValues(alpha: glowAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = gumBandWidth + (isRunning ? 8.5 + pulseValue * 3.0 : 6.5)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur);
      canvas.drawPath(path, glowPaint);

      final rimAlpha = isRunning ? (0.80 + pulseValue * 0.20) : 0.72;
      final rimPaint = Paint()
        ..color = AppColors.primary.withValues(alpha: rimAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = gumBandWidth + 3.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;
      canvas.drawPath(path, rimPaint);

      // Pembe diş eti iç dolgusu (aktif bölgede hafif canlı mavi-pembe ışıltı)
      final innerGumPaint = Paint()
        ..color = Color.lerp(
          gumFillColor,
          AppColors.primaryLight,
          isRunning ? (0.10 + pulseValue * 0.08) : 0.08,
        )!
        ..style = PaintingStyle.stroke
        ..strokeWidth = gumBandWidth - 0.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;
      canvas.drawPath(path, innerGumPaint);

      // Orta hatta çeyreği zarifçe kapatan dikey mavi kenar çizgisi
      final halfBand = (gumBandWidth + 2.4) * 0.5;
      final midX = curve.p0.dx + (isRight ? 0.8 : -0.8);
      final midCapPaint = Paint()
        ..color = AppColors.primary.withValues(alpha: rimAlpha)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      canvas.drawLine(
        Offset(midX, curve.p0.dy - halfBand),
        Offset(midX, curve.p0.dy + halfBand),
        midCapPaint,
      );
    }

    canvas.restore();
  }

  void _drawQuadrantTeeth({
    required Canvas canvas,
    required List<_BezierSample> table,
    required List<_ToothSpec> specs,
    required double gumBandWidth,
    required bool isUpper,
    required bool isRight,
    required bool isDone,
    required bool isActive,
  }) {
    final totalLen = table.last.distance;
    // Sıfır aralık: orta hattaki kesiciler dahil tüm komşu dişler kenar kenara sıkıca temas eder
    const startMarginWeight = 0.0;
    const endMarginWeight = 0.14;
    const gapWeight = 0.0;

    var sumWidths = 0.0;
    for (final s in specs) {
      sumWidths += s.widthWeight;
    }
    final totalUnits = startMarginWeight +
        endMarginWeight +
        sumWidths +
        gapWeight * (specs.length - 1);
    final unitLen = totalLen / totalUnits;

    // Diş derinliği (labial-lingual kalınlık) pembe diş eti bandının içine dolgun biçimde oturur
    final baseDepth = gumBandWidth * 0.78;

    var cursorDist = startMarginWeight * unitLen;

    for (int i = 0; i < specs.length; i++) {
      final spec = specs[i];
      final toothWidth = spec.widthWeight * unitLen;
      final toothDepth = baseDepth * spec.depthFactor;
      final centerDist = cursorDist + toothWidth * 0.5;

      // Kontur kalınlığının yarısı kadar (~0.55px) kenar paylaşımı:
      // komşu dişlerin konturları tek çizgi gibi birleşir, arada pembe boşluk kalmaz
      final drawWidth = toothWidth + 0.55;

      final sample = _sampleAtDistance(table, centerDist);
      final tangentAngle = math.atan2(sample.tangent.dy, sample.tangent.dx);

      // Dışa bakan (labial/buccal) yön her zaman yerel -Y ekseni olacak şekilde döndür
      // Sağ üst (dir=+1, üst): teğet sağ-aşağı -> dışa bakan normal (ty, -tx), yerel -Y = normal için rot = tangentAngle
      // Sol üst (dir=-1, üst): teğet sol-aşağı -> yerel -Y dışa baksın diye rot = tangentAngle + pi
      // Alt sol (dir=-1, alt): teğet sol-yukarı -> yerel -Y dışa baksın diye rot = tangentAngle
      // Alt sağ (dir=+1, alt): teğet sağ-yukarı -> yerel -Y dışa baksın diye rot = tangentAngle + pi
      final needsFlip = (isUpper && !isRight) || (!isUpper && isRight);
      final rotation = tangentAngle + (needsFlip ? math.pi : 0.0);

      canvas.save();
      canvas.translate(sample.point.dx, sample.point.dy);
      canvas.rotate(rotation);

      _drawSingleTooth(
        canvas: canvas,
        kind: spec.kind,
        width: drawWidth,
        depth: toothDepth,
        isDone: isDone,
        isActive: isActive,
      );

      canvas.restore();
      cursorDist += toothWidth + gapWeight * unitLen;
    }
  }

  _BezierSample _sampleAtDistance(List<_BezierSample> table, double targetDist) {
    if (targetDist <= 0) return table.first;
    if (targetDist >= table.last.distance) return table.last;

    int low = 0;
    int high = table.length - 1;
    while (low < high - 1) {
      final mid = (low + high) >> 1;
      if (table[mid].distance < targetDist) {
        low = mid;
      } else {
        high = mid;
      }
    }

    final a = table[low];
    final b = table[high];
    final span = b.distance - a.distance;
    final t = span > 0.0001 ? (targetDist - a.distance) / span : 0.0;

    final pt = Offset.lerp(a.point, b.point, t)!;
    final tx = a.tangent.dx + (b.tangent.dx - a.tangent.dx) * t;
    final ty = a.tangent.dy + (b.tangent.dy - a.tangent.dy) * t;
    final tLen = math.sqrt(tx * tx + ty * ty);
    final unitT = tLen > 0.0001 ? Offset(tx / tLen, ty / tLen) : a.tangent;
    return _BezierSample(pt, unitT, targetDist);
  }

  void _drawSingleTooth({
    required Canvas canvas,
    required _ToothKind kind,
    required double width,
    required double depth,
    required bool isDone,
    required bool isActive,
  }) {
    final path = _buildToothPath(kind, width, depth);

    // Diş dolgu renkleri: parlak beyaz / hafif gradyanlı anatomik mine görünümü
    final Color topFill;
    final Color bottomFill;
    final Color strokeColor;

    if (isActive) {
      final tint = isRunning ? (0.10 + pulseValue * 0.14) : 0.08;
      topFill = Colors.white;
      bottomFill = Color.lerp(const Color(0xFFEFF6FF), AppColors.primaryLight, tint)!;
      strokeColor = Color.lerp(
        const Color(0xFF334155),
        AppColors.primaryDark,
        isRunning ? (0.45 + pulseValue * 0.35) : 0.35,
      )!;
    } else if (isDone) {
      topFill = Colors.white;
      bottomFill = const Color(0xFFECFDF5);
      strokeColor = const Color(0xFF1E3A34);
    } else {
      topFill = isDark ? const Color(0xFFF8FAFC) : Colors.white;
      bottomFill = isDark ? const Color(0xFFE2E8F0) : const Color(0xFFF1F5F9);
      strokeColor = const Color(0xFF334155);
    }

    final bounds = Rect.fromCenter(
      center: Offset.zero,
      width: width,
      height: depth,
    );

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topFill, bottomFill],
      ).createShader(bounds)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isActive ? 1.15 : 1.0
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    // Aktif bölgede dişlerin etrafında çok ince parlak hale
    if (isActive && isRunning) {
      final toothGlow = Paint()
        ..color = Colors.white.withValues(alpha: 0.35 + pulseValue * 0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0);
      canvas.drawPath(path, toothGlow);
    }

    canvas.drawPath(path, fillPaint);

    // Oklüzal çiğneme olukları (fissürler)
    _drawToothFissures(
      canvas: canvas,
      kind: kind,
      width: width,
      depth: depth,
      isActive: isActive,
      isDone: isDone,
    );

    canvas.drawPath(path, strokePaint);
  }

  Path _buildToothPath(_ToothKind kind, double w, double d) {
    final hw = w * 0.5;
    final hd = d * 0.5;

    switch (kind) {
      case _ToothKind.centralIncisor:
      case _ToothKind.lateralIncisor:
        // Yan kenarları komşu dişle sıkıca temas eden, dış yüzeyi hafif kavisli kesici diş
        final innerHw = hw * 0.90;
        return Path()
          ..moveTo(-hw * 0.96, -hd * 0.64)
          ..quadraticBezierTo(0, -hd * 1.06, hw * 0.96, -hd * 0.64)
          ..cubicTo(hw * 1.02, -hd * 0.16, hw * 1.00, hd * 0.28, innerHw, hd * 0.72)
          ..quadraticBezierTo(0, hd * 1.04, -innerHw, hd * 0.72)
          ..cubicTo(-hw * 1.00, hd * 0.28, -hw * 1.02, -hd * 0.16, -hw * 0.96, -hd * 0.64)
          ..close();

      case _ToothKind.canine:
        // Yanlardan komşu dişlere sıkı yaslanan, dış ucu hafif sivri yuvarlatılmış köpek dişi
        return Path()
          ..moveTo(0, -hd * 1.08)
          ..cubicTo(hw * 0.94, -hd * 0.92, hw * 1.04, -hd * 0.18, hw * 0.90, hd * 0.72)
          ..quadraticBezierTo(0, hd * 1.08, -hw * 0.90, hd * 0.72)
          ..cubicTo(-hw * 1.04, -hd * 0.18, -hw * 0.94, -hd * 0.92, 0, -hd * 1.08)
          ..close();

      case _ToothKind.firstPremolar:
      case _ToothKind.secondPremolar:
        // Dolgun, yan temas yüzeyi geniş yuvarlatılmış oval premolar formu
        final rect = Rect.fromCenter(
          center: Offset.zero,
          width: w,
          height: d,
        );
        return Path()
          ..addRRect(
            RRect.fromRectAndCorners(
              rect,
              topLeft: Radius.circular(w * 0.30),
              topRight: Radius.circular(w * 0.30),
              bottomLeft: Radius.circular(w * 0.34),
              bottomRight: Radius.circular(w * 0.34),
            ),
          );

      case _ToothKind.firstMolar:
      case _ToothKind.secondMolar:
        // Dolgun, kenar kenara oturan yuvarlatılmış kare/dikdörtgen azı dişi formu
        final rect = Rect.fromCenter(
          center: Offset.zero,
          width: w,
          height: d,
        );
        return Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              rect,
              Radius.circular(math.min(w, d) * 0.24),
            ),
          );
    }
  }

  void _drawToothFissures({
    required Canvas canvas,
    required _ToothKind kind,
    required double width,
    required double depth,
    required bool isActive,
    required bool isDone,
  }) {
    final fissureColor = isActive
        ? AppColors.primary.withValues(alpha: 0.35)
        : (isDone
            ? AppColors.greenSuccess.withValues(alpha: 0.35)
            : const Color(0xFF94A3B8).withValues(alpha: 0.75));

    final fissurePaint = Paint()
      ..color = fissureColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final hw = width * 0.5;
    final hd = depth * 0.5;

    switch (kind) {
      case _ToothKind.centralIncisor:
      case _ToothKind.lateralIncisor:
        // Kesici kenarda çok ince mine parıltı çizgisi
        final line = Path()
          ..moveTo(-hw * 0.42, -hd * 0.32)
          ..quadraticBezierTo(0, -hd * 0.46, hw * 0.42, -hd * 0.32);
        canvas.drawPath(line, fissurePaint..strokeWidth = 0.6);
        break;

      case _ToothKind.canine:
        // Kanin tepesinde hafif sırt çizgisi
        canvas.drawLine(
          Offset(0, -hd * 0.36),
          Offset(0, hd * 0.24),
          fissurePaint..strokeWidth = 0.65,
        );
        break;

      case _ToothKind.firstPremolar:
      case _ToothKind.secondPremolar:
        // Premolar merkezinde kısa yatay fissür + minik yan çentikler
        canvas.drawLine(
          Offset(-hw * 0.38, 0),
          Offset(hw * 0.38, 0),
          fissurePaint,
        );
        canvas.drawLine(
          Offset(-hw * 0.30, -hd * 0.18),
          Offset(-hw * 0.38, 0),
          fissurePaint,
        );
        canvas.drawLine(
          Offset(hw * 0.30, -hd * 0.18),
          Offset(hw * 0.38, 0),
          fissurePaint,
        );
        break;

      case _ToothKind.firstMolar:
      case _ToothKind.secondMolar:
        // Molar çiğneme yüzeyinde anatomik X / Y fissür olukları
        final fissure = Path()
          // Ana merkez oluk
          ..moveTo(-hw * 0.48, 0)
          ..lineTo(hw * 0.48, 0)
          // Dikey kesişen oluk
          ..moveTo(0, -hd * 0.46)
          ..lineTo(0, hd * 0.46)
          // Sol Y çatalları
          ..moveTo(-hw * 0.48, 0)
          ..lineTo(-hw * 0.60, -hd * 0.26)
          ..moveTo(-hw * 0.48, 0)
          ..lineTo(-hw * 0.60, hd * 0.26)
          // Sağ Y çatalları
          ..moveTo(hw * 0.48, 0)
          ..lineTo(hw * 0.60, -hd * 0.26)
          ..moveTo(hw * 0.48, 0)
          ..lineTo(hw * 0.60, hd * 0.26);
        canvas.drawPath(fissure, fissurePaint);
        break;
    }
  }

  void _drawCornerBadges({
    required Canvas canvas,
    required double cx,
    required double w,
    required double h,
    required double upperRx,
    required double upperApexY,
    required double lowerApexY,
  }) {
    // Köşe koordinatları dar ekranlarda kenardan taşmayacak şekilde sınırlandırılır
    final desiredSideX = upperRx + 16.0;
    final maxSideX = (w * 0.5) - 11.0;
    final sideOffset = math.min(desiredSideX, math.max(upperRx + 6.0, maxSideX));

    // Bölge indeksleriyle %100 uyumlu köşe yerleşimi:
    // 0: Üst Sağ (sağ üst) -> 1
    // 1: Üst Sol (sol üst) -> 2
    // 2: Alt Sol (sol alt) -> 3
    // 3: Alt Sağ (sağ alt) -> 4
    final positions = [
      Offset(cx + sideOffset, upperApexY + 2), // 1: Üst Sağ
      Offset(cx - sideOffset, upperApexY + 2), // 2: Üst Sol
      Offset(cx - sideOffset, lowerApexY - 2), // 3: Alt Sol
      Offset(cx + sideOffset, lowerApexY - 2), // 4: Alt Sağ
    ];

    for (int q = 0; q < 4; q++) {
      final isDone = isCompleted || completedFlags[q];
      final isActive = !isCompleted && activeQuarterIndex == q;
      final isUpper = (q == 0 || q == 1);
      final pos = positions[q];

      final labelColor = isDone
          ? AppColors.greenSuccess
          : (isActive
              ? AppColors.primary
              : (isDark
                  ? Colors.white.withValues(alpha: 0.72)
                  : const Color(0xFF334155)));

      final tp = TextPainter(
        text: TextSpan(
          text: '${q + 1}',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: labelColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(
        canvas,
        Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2),
      );

      // Tamamlanan çeyrekler için köşe numarasının yanında küçük yeşil tik (✓) rozeti
      if (isDone) {
        final checkCenter = Offset(
          pos.dx,
          isUpper ? (pos.dy + 15.5) : (pos.dy - 15.5),
        );
        const radius = 6.8;

        final circlePaint = Paint()
          ..color = AppColors.greenSuccess
          ..style = PaintingStyle.fill
          ..isAntiAlias = true;
        canvas.drawCircle(checkCenter, radius, circlePaint);

        final checkPath = Path()
          ..moveTo(checkCenter.dx - 3.0, checkCenter.dy + 0.1)
          ..lineTo(checkCenter.dx - 0.8, checkCenter.dy + 2.4)
          ..lineTo(checkCenter.dx + 3.2, checkCenter.dy - 2.2);

        final checkPaint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.65
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..isAntiAlias = true;
        canvas.drawPath(checkPath, checkPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DentalArchPainter oldDelegate) =>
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
