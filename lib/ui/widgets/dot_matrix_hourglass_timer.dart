import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// 45° döndürülmüş, sıfır boşluklu 2 adet 8×8 Dot-Matrix LED Kum Saati.
///
/// Donanım kodundaki (`LedDisplayIslemleri.h`) 60 tanelik hücresel kum
/// fiziğini birebir uygular:
/// - Başlangıçta üst 8×8 matris 60 kum tanesiyle doludur (`fill(60)`).
/// - 2 dakika boyunca her 2 saniyede (`particleDelayMs = 2000 ms`) yalnızca
///   1 kum tanesi üst elmasın alt ucundan alt elmasın üst ucuna düşer.
/// - Her 80 ms'de (`DELAY_FRAME = 80`) hücresel yerçekimi adımıyla taneler
///   aşağı veya sağa/sola yuvarlanıp yerleşir ve sonraki 2 saniyelik taneyi
///   sakin biçimde bekler.
/// - Her 30 saniyelik çeyrek (0–29, 30–59, 60–89, 90–119 sn) farklı canlı
///   LED rengiyle parlar; 2 dakika tamamlandığında alt matris yeşile döner.
/// 45° döndürülmüş 2 adet 8×8 Dot-Matrix LED Kum Saati'nin hücresel kum fiziği
/// durumunu yöneten ve birden fazla [DotMatrixHourglassTimer] (ör. normal + tam
/// ekran görünüm) arasında birebir aynı kum dizilimini paylaşan kontrolcü.
class DotMatrixHourglassController extends ChangeNotifier {
  static const int _totalGrains = 60;
  static const Duration _frameDelay = Duration(milliseconds: 80);

  final math.Random _random = math.Random();
  Timer? _physicsTimer;

  late List<List<int?>> _topMatrix;
  late List<List<int?>> _bottomMatrix;

  int _droppedCount = 0;
  int _simVersion = 0;

  bool _initialized = false;
  int _elapsedSeconds = 0;
  int _targetSeconds = 120;
  bool _isRunning = false;
  bool _isCompleted = false;

  // Callback for when a sand grain drops (for tick sound)
  VoidCallback? onGrainDrop;

  DotMatrixHourglassController() {
    _resetSand();
  }

  List<List<int?>> get topMatrix => _topMatrix;
  List<List<int?>> get bottomMatrix => _bottomMatrix;
  int get simVersion => _simVersion;

  int get _activeQuarterIndex {
    if (_targetSeconds <= 0) return 3;
    final safeElapsed = _elapsedSeconds.clamp(0, _targetSeconds);
    return ((safeElapsed * 4) ~/ _targetSeconds).clamp(0, 3);
  }

  int get _targetDroppedCount {
    if (_isCompleted) return _totalGrains;
    if (_targetSeconds <= 0) return _totalGrains;
    if (_elapsedSeconds <= 0) return 0;
    final progress = (_elapsedSeconds / _targetSeconds).clamp(0.0, 1.0);
    return (progress * _totalGrains).floor().clamp(0, _totalGrains);
  }

  /// Widget parametrelerini simülasyon durumuyla senkronize eder.
  /// Aynı parametrelerle tekrar çağrıldığında mevcut kum dizilimini korur.
  void sync({
    required int elapsedSeconds,
    required int targetSeconds,
    required bool isRunning,
    required bool isCompleted,
  }) {
    if (!_initialized) {
      _initialized = true;
      _elapsedSeconds = elapsedSeconds;
      _targetSeconds = targetSeconds;
      _isRunning = isRunning;
      _isCompleted = isCompleted;
      _resetSand();
      _fastForwardToElapsed();
      _syncTimer();
      return;
    }

    if (_elapsedSeconds == elapsedSeconds &&
        _targetSeconds == targetSeconds &&
        _isRunning == isRunning &&
        _isCompleted == isCompleted) {
      return;
    }

    final prevElapsed = _elapsedSeconds;
    final prevCompleted = _isCompleted;

    _elapsedSeconds = elapsedSeconds;
    _targetSeconds = targetSeconds;
    _isRunning = isRunning;
    _isCompleted = isCompleted;

    if (elapsedSeconds == 0 &&
        !isCompleted &&
        (prevElapsed > 0 || prevCompleted)) {
      _resetSand();
    } else if (elapsedSeconds < prevElapsed) {
      _resetSand();
      _fastForwardToElapsed();
    } else if (isCompleted && !prevCompleted) {
      _settleRemainingForCompletion();
    }

    _syncTimer();
  }

  void _resetSand() {
    _topMatrix = List.generate(8, (_) => List<int?>.filled(8, null));
    _bottomMatrix = List.generate(8, (_) => List<int?>.filled(8, null));
    _droppedCount = 0;

    // LedDisplayIslemleri.h -> fill(getTopMatrix(), 60):
    // En alt köşeden (7,7) yukarı dilimler halinde 60 taneyi doldur (en üst 4 hücre boş).
    int count = 0;
    for (int slice = 14; slice >= 0; slice--) {
      final int rMin = math.max(0, slice - 7);
      final int rMax = math.min(7, slice);
      for (int r = rMin; r <= rMax; r++) {
        final int c = slice - r;
        if (count < _totalGrains) {
          _topMatrix[r][c] = 0;
          count++;
        }
      }
    }
    _simVersion++;
  }

  void _fastForwardToElapsed() {
    final target = _targetDroppedCount;
    if (target <= 0) return;

    int guard = 0;
    while (_droppedCount < target && guard < 2000) {
      guard++;
      final int grainQuarter =
          ((_droppedCount * 4) ~/ _totalGrains).clamp(0, 3);
      if (_topMatrix[7][7] != null && _bottomMatrix[0][0] == null) {
        _topMatrix[7][7] = null;
        _bottomMatrix[0][0] = grainQuarter;
        _droppedCount++;
      }
      _stepPhysicsMatrices();
    }
    for (int i = 0; i < 20; i++) {
      if (!_stepPhysicsMatrices()) break;
    }
    _simVersion++;
  }

  void _settleRemainingForCompletion() {
    int guard = 0;
    while (_droppedCount < _totalGrains && guard < 600) {
      guard++;
      final int grainQuarter =
          ((_droppedCount * 4) ~/ _totalGrains).clamp(0, 3);
      if (_topMatrix[7][7] != null && _bottomMatrix[0][0] == null) {
        _topMatrix[7][7] = null;
        _bottomMatrix[0][0] = grainQuarter;
        _droppedCount++;
      }
      _stepPhysicsMatrices();
    }
    for (int i = 0; i < 24; i++) {
      if (!_stepPhysicsMatrices()) break;
    }
    _simVersion++;
  }

  void _syncTimer() {
    if (_isCompleted || !_isRunning) {
      _physicsTimer?.cancel();
      _physicsTimer = null;
    } else {
      _physicsTimer ??= Timer.periodic(_frameDelay, (_) => _onPhysicsTick());
    }
  }

  void _onPhysicsTick() {
    bool changed = false;

    // 1. Mevcut hareketli taneleri 1 hücresel adım hareket ettir (DELAY_FRAME = 80ms)
    if (_stepPhysicsMatrices()) {
      changed = true;
    }

    // 2. Hedef düşen tane sayısına ulaşılmadıysa (her 2 sn'de 1 kez) tek bir kum tanesi düşür
    final target = _targetDroppedCount;
    if (_droppedCount < target &&
        _topMatrix[7][7] != null &&
        _bottomMatrix[0][0] == null) {
      _topMatrix[7][7] = null;
      _bottomMatrix[0][0] = _activeQuarterIndex;
      _droppedCount++;
      changed = true;
      // Trigger callback for tick sound
      onGrainDrop?.call();
    }

    if (changed) {
      _simVersion++;
      notifyListeners();
    }
  }

  // --- LedDisplayIslemleri.h ile birebir 45° elmas hücresel kum fiziği ---

  bool _canGoLeft(List<List<int?>> grid, int r, int c) {
    if (r >= 7) return false;
    return grid[r + 1][c] == null;
  }

  bool _canGoRight(List<List<int?>> grid, int r, int c) {
    if (c >= 7) return false;
    return grid[r][c + 1] == null;
  }

  bool _canGoDown(List<List<int?>> grid, int r, int c) {
    if (r >= 7 || c >= 7) return false;
    if (!_canGoLeft(grid, r, c)) return false;
    if (!_canGoRight(grid, r, c)) return false;
    return grid[r + 1][c + 1] == null;
  }

  bool _moveParticle(List<List<int?>> grid, int r, int c) {
    final int? grain = grid[r][c];
    if (grain == null) return false;

    final bool canLeft = _canGoLeft(grid, r, c);
    final bool canRight = _canGoRight(grid, r, c);
    if (!canLeft && !canRight) return false;

    if (_canGoDown(grid, r, c)) {
      grid[r][c] = null;
      grid[r + 1][c + 1] = grain;
    } else if (canLeft && !canRight) {
      grid[r][c] = null;
      grid[r + 1][c] = grain;
    } else if (canRight && !canLeft) {
      grid[r][c] = null;
      grid[r][c + 1] = grain;
    } else if (_random.nextBool()) {
      grid[r][c] = null;
      grid[r + 1][c] = grain;
    } else {
      grid[r][c] = null;
      grid[r][c + 1] = grain;
    }
    return true;
  }

  bool _stepPhysicsMatrices() {
    bool somethingMoved = false;
    for (int slice = 14; slice >= 0; slice--) {
      final bool direction = _random.nextBool();
      final int rMin = math.max(0, slice - 7);
      final int rMax = math.min(7, slice);
      final int count = rMax - rMin + 1;
      for (int idx = 0; idx < count; idx++) {
        final int r = direction ? (rMin + idx) : (rMax - idx);
        final int c = slice - r;
        if (_moveParticle(_bottomMatrix, r, c)) {
          somethingMoved = true;
        }
        if (_moveParticle(_topMatrix, r, c)) {
          somethingMoved = true;
        }
      }
    }
    return somethingMoved;
  }

  @override
  void dispose() {
    _physicsTimer?.cancel();
    _physicsTimer = null;
    super.dispose();
  }
}

class DotMatrixHourglassTimer extends StatefulWidget {
  final int elapsedSeconds;
  final int targetSeconds;
  final bool isRunning;
  final bool isCompleted;
  final double width;
  final VoidCallback? onTap;
  final DotMatrixHourglassController? controller;

  const DotMatrixHourglassTimer({
    super.key,
    required this.elapsedSeconds,
    this.targetSeconds = 120,
    required this.isRunning,
    required this.isCompleted,
    this.width = 146,
    this.onTap,
    this.controller,
  });

  @override
  State<DotMatrixHourglassTimer> createState() =>
      _DotMatrixHourglassTimerState();
}

class _DotMatrixHourglassTimerState extends State<DotMatrixHourglassTimer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _celebrationController;
  late DotMatrixHourglassController _effectiveController;
  late bool _ownsController;

  /// 4 çeyrek (her 30 sn = 16 LED) için canlı LED renk paletleri.
  static const List<_LedPalette> _quarterPalettes = [
    // 0–29 sn (1. Bölge): Canlı Kırmızı
    _LedPalette(
      bright: Color(0xFFFF7A73),
      base: Color(0xFFFF3B30),
      deep: Color(0xFFC41914),
      coreTint: Color(0xFFFFD4D1),
      rim: Color(0xFFFF9E99),
      glow: Color(0xFFFF3B30),
    ),
    // 30–59 sn (2. Bölge): Parlak Turuncu / Amber
    _LedPalette(
      bright: Color(0xFFFFBE55),
      base: Color(0xFFFF9500),
      deep: Color(0xFFC76300),
      coreTint: Color(0xFFFFE8C4),
      rim: Color(0xFFFFCF86),
      glow: Color(0xFFFF9500),
    ),
    // 60–89 sn (3. Bölge): Canlı Mavi / Turkuaz
    _LedPalette(
      bright: Color(0xFF66DAFF),
      base: Color(0xFF00B8FF),
      deep: Color(0xFF0077B6),
      coreTint: Color(0xFFD6F5FF),
      rim: Color(0xFF94E5FF),
      glow: Color(0xFF00B8FF),
    ),
    // 90–119 sn (4. Bölge): Parlak Mor / Eflatun
    _LedPalette(
      bright: Color(0xFFC78DFF),
      base: Color(0xFFA855F7),
      deep: Color(0xFF6D28D9),
      coreTint: Color(0xFFF1DEFF),
      rim: Color(0xFFDAB6FF),
      glow: Color(0xFFA855F7),
    ),
  ];

  /// Tamamlanma (2 dk bitti) için canlı Yeşil LED paleti.
  static const _LedPalette _completedGreenPalette = _LedPalette(
    bright: Color(0xFF4ADE80),
    base: Color(0xFF22C55E),
    deep: Color(0xFF15803D),
    coreTint: Color(0xFFD1FAE5),
    rim: Color(0xFF86EFAC),
    glow: Color(0xFF10B981),
  );

  @override
  void initState() {
    super.initState();
    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _ownsController = widget.controller == null;
    _effectiveController = widget.controller ?? DotMatrixHourglassController();
    _syncController();
    _syncCelebration();
  }

  @override
  void didUpdateWidget(covariant DotMatrixHourglassTimer oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      if (_ownsController) {
        _effectiveController.dispose();
      }
      _ownsController = widget.controller == null;
      _effectiveController = widget.controller ?? DotMatrixHourglassController();
    }

    _syncController();

    if (oldWidget.isCompleted != widget.isCompleted) {
      _syncCelebration();
    }
  }

  void _syncController() {
    _effectiveController.sync(
      elapsedSeconds: widget.elapsedSeconds,
      targetSeconds: widget.targetSeconds,
      isRunning: widget.isRunning,
      isCompleted: widget.isCompleted,
    );
  }

  void _syncCelebration() {
    if (widget.isCompleted) {
      if (!_celebrationController.isAnimating) {
        _celebrationController.repeat(reverse: true);
      }
    } else {
      _celebrationController.stop();
      _celebrationController.value = 0.0;
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _effectiveController.dispose();
    }
    _celebrationController.dispose();
    super.dispose();
  }

  int get _activeQuarterIndex {
    if (widget.targetSeconds <= 0) return 3;
    final safeElapsed = widget.elapsedSeconds.clamp(0, widget.targetSeconds);
    return ((safeElapsed * 4) ~/ widget.targetSeconds).clamp(0, 3);
  }

  String _formatDuration(int totalSeconds) {
    final safe = totalSeconds.clamp(0, 3599);
    final minutes = (safe ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeQuarter = _activeQuarterIndex;
    final remainingSeconds =
        (widget.targetSeconds - widget.elapsedSeconds).clamp(
      0,
      widget.targetSeconds,
    );

    // Yuvarlatılmış 45° elmasların uç uca sıfır boşlukla tam bitişik hesabı:
    // Köşe yarıçapı r = squareSide * 0.088 olduğunda her uç r * (sqrt2 - 1)
    // kadar içeri çekilir. Bunu telafi edip 1 px mikro örtüşme ekleyerek
    // kesintisiz temas sağlıyoruz.
    const double horizontalPadding = 5.0;
    const double outerRadiusRatio = 0.088;
    const double verticalShadowPad = 6.0;
    const double kissOverlap = 1.2;

    final double diamondExtent =
        (widget.width - horizontalPadding * 2).clamp(64.0, 400.0);
    final double squareSide = diamondExtent / math.sqrt2;
    final double cornerRadius = squareSide * outerRadiusRatio;
    final double cornerInset = cornerRadius * (math.sqrt2 - 1.0);
    final double effectiveExtent = diamondExtent - 2.0 * cornerInset;
    final double centerDistance = effectiveExtent - kissOverlap;
    final double canvasHeight =
        effectiveExtent + centerDistance + verticalShadowPad * 2;

    final _LedPalette activePalette = widget.isCompleted
        ? _completedGreenPalette
        : _quarterPalettes[activeQuarter];

    final Widget content = SizedBox(
      width: widget.width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: Listenable.merge([
              _celebrationController,
              _effectiveController,
            ]),
            builder: (context, _) {
              return CustomPaint(
                size: Size(widget.width, canvasHeight),
                painter: _DotMatrixHourglassPainter(
                  topMatrix: _effectiveController.topMatrix,
                  bottomMatrix: _effectiveController.bottomMatrix,
                  simVersion: _effectiveController.simVersion,
                  activeQuarterIndex: activeQuarter,
                  isCompleted: widget.isCompleted,
                  celebrationValue: _celebrationController.value,
                  quarterPalettes: _quarterPalettes,
                  completedPalette: _completedGreenPalette,
                  squareSide: squareSide,
                  outerRadius: cornerRadius,
                  effectiveExtent: effectiveExtent,
                  centerDistance: centerDistance,
                  verticalPadding: verticalShadowPad,
                  isDark: isDark,
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          _buildTimeBadge(
            isDark: isDark,
            remainingSeconds: remainingSeconds,
            activePalette: activePalette,
          ),
        ],
      ),
    );

    if (widget.onTap == null) return content;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: content,
    );
  }

  Widget _buildTimeBadge({
    required bool isDark,
    required int remainingSeconds,
    required _LedPalette activePalette,
  }) {
    final bool completed = widget.isCompleted;
    final String label = completed
        ? '${_formatDuration(widget.targetSeconds)} • Tebrikler!'
        : _formatDuration(remainingSeconds);

    final Color bgColor = completed
        ? _completedGreenPalette.base.withValues(alpha: isDark ? 0.22 : 0.13)
        : (isDark
            ? const Color(0xFF141B26).withValues(alpha: 0.92)
            : const Color(0xFF0F141D).withValues(alpha: 0.06));

    final Color borderColor = completed
        ? _completedGreenPalette.bright.withValues(alpha: isDark ? 0.55 : 0.45)
        : (isDark
            ? Colors.white.withValues(alpha: 0.10)
            : const Color(0xFF0D1117).withValues(alpha: 0.12));

    final Color dotColor = completed
        ? _completedGreenPalette.base
        : (widget.isRunning
            ? activePalette.base
            : (isDark
                ? AppColors.secondaryTextDark
                : AppColors.secondaryTextLight));

    final Color textColor = completed
        ? (isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D))
        : (isDark ? AppColors.textDark : AppColors.textLight);

    return Container(
      constraints: BoxConstraints(maxWidth: widget.width),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor,
                boxShadow: (widget.isRunning || completed)
                    ? [
                        BoxShadow(
                          color: dotColor.withValues(alpha: 0.70),
                          blurRadius: 5,
                          spreadRadius: 0.5,
                        ),
                      ]
                    : null,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: completed ? 11.5 : 13.5,
                fontWeight: FontWeight.w800,
                letterSpacing: completed ? 0.1 : 0.8,
                color: textColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LedPalette {
  final Color bright;
  final Color base;
  final Color deep;
  final Color coreTint;
  final Color rim;
  final Color glow;

  const _LedPalette({
    required this.bright,
    required this.base,
    required this.deep,
    required this.coreTint,
    required this.rim,
    required this.glow,
  });
}

class _LedState {
  final double intensity;
  final _LedPalette? palette;

  const _LedState({
    this.intensity = 0.0,
    this.palette,
  });
}

class _DotMatrixHourglassPainter extends CustomPainter {
  final List<List<int?>> topMatrix;
  final List<List<int?>> bottomMatrix;
  final int simVersion;
  final int activeQuarterIndex;
  final bool isCompleted;
  final double celebrationValue;
  final List<_LedPalette> quarterPalettes;
  final _LedPalette completedPalette;
  final double squareSide;
  final double outerRadius;
  final double effectiveExtent;
  final double centerDistance;
  final double verticalPadding;
  final bool isDark;

  _DotMatrixHourglassPainter({
    required this.topMatrix,
    required this.bottomMatrix,
    required this.simVersion,
    required this.activeQuarterIndex,
    required this.isCompleted,
    required this.celebrationValue,
    required this.quarterPalettes,
    required this.completedPalette,
    required this.squareSide,
    required this.outerRadius,
    required this.effectiveExtent,
    required this.centerDistance,
    required this.verticalPadding,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double centerX = size.width / 2;
    final double halfEffective = effectiveExtent / 2;

    final Offset topCenter = Offset(centerX, verticalPadding + halfEffective);
    final Offset bottomCenter =
        Offset(centerX, verticalPadding + halfEffective + centerDistance);

    final _LedPalette activePalette =
        quarterPalettes[activeQuarterIndex.clamp(0, 3)];

    final List<List<_LedState>> topGrid = List.generate(8, (r) {
      return List.generate(8, (c) {
        final grain = topMatrix[r][c];
        if (grain == null) return const _LedState();
        return _LedState(intensity: 1.0, palette: activePalette);
      });
    });

    final List<List<_LedState>> bottomGrid = List.generate(8, (r) {
      return List.generate(8, (c) {
        final grain = bottomMatrix[r][c];
        if (grain == null) return const _LedState();
        final _LedPalette palette = isCompleted
            ? completedPalette
            : quarterPalettes[grain.clamp(0, 3)];
        return _LedState(intensity: 1.0, palette: palette);
      });
    });

    // Tamamlandığında yumuşak nefes alan yeşil kutlama parıltısı çarpanı
    final double celebrationBoost = isCompleted
        ? (0.14 + 0.20 * Curves.easeInOut.transform(celebrationValue))
        : 0.0;

    // Üst ve alt elmas modüllerini çiz (tam bitişik öpüşme)
    _drawDiamondModule(
      canvas: canvas,
      center: topCenter,
      side: squareSide,
      grid: topGrid,
      celebrationBoost: 0.0,
      celebrationGlowColor: completedPalette.glow,
    );

    _drawDiamondModule(
      canvas: canvas,
      center: bottomCenter,
      side: squareSide,
      grid: bottomGrid,
      celebrationBoost: celebrationBoost,
      celebrationGlowColor: completedPalette.glow,
    );
  }

  void _drawDiamondModule({
    required Canvas canvas,
    required Offset center,
    required double side,
    required List<List<_LedState>> grid,
    required double celebrationBoost,
    required Color celebrationGlowColor,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(math.pi / 4); // 45° döndürme

    final double half = side / 2;
    final Rect outerRect = Rect.fromCenter(
      center: Offset.zero,
      width: side,
      height: side,
    );
    final RRect outerRRect =
        RRect.fromRectAndRadius(outerRect, Radius.circular(outerRadius));

    // 1. Dış yumuşak drop shadow
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: isDark ? 0.55 : 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7.5);
    canvas.save();
    canvas.translate(1.5, 2.5);
    canvas.drawRRect(outerRRect, shadowPaint);
    canvas.restore();

    // Tamamlandığında alt modül çevresinde canlı yeşil kutlama halesi
    if (celebrationBoost > 0) {
      final Paint celebrationGlow = Paint()
        ..color = celebrationGlowColor
            .withValues(alpha: 0.20 + celebrationBoost * 0.65)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13.0);
      canvas.drawRRect(outerRRect, celebrationGlow);
    }

    // 2. Koyu antrasit-siyah mat kasa gövdesi (#0D1117 -> #141923)
    final Paint bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF171D28),
          Color(0xFF0E131B),
          Color(0xFF0A0D13),
        ],
        stops: [0.0, 0.5, 1.0],
      ).createShader(outerRect);
    canvas.drawRRect(outerRRect, bodyPaint);

    // 3. Dış ince bevel kenar çizgisi
    final Paint outerBevelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.18),
          const Color(0xFF283244).withValues(alpha: 0.55),
          Colors.black.withValues(alpha: 0.65),
        ],
      ).createShader(outerRect);
    canvas.drawRRect(outerRRect.deflate(0.55), outerBevelPaint);

    // 4. İç çökük LED matris yuvası (inner bevel çerçeve)
    final double bezelInset = side * 0.048;
    final Rect innerRect = outerRect.deflate(bezelInset);
    final RRect innerRRect = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(math.max(2.0, outerRadius - bezelInset * 0.65)),
    );

    final Paint innerBgPaint = Paint()..color = const Color(0xFF080B10);
    canvas.drawRRect(innerRRect, innerBgPaint);

    final Paint innerBevelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.black.withValues(alpha: 0.8),
          const Color(0xFF222B3A).withValues(alpha: 0.55),
        ],
      ).createShader(innerRect);
    canvas.drawRRect(innerRRect, innerBevelPaint);

    // 5. 8×8 LED ızgarası koordinatları
    final double gridPad = side * 0.082;
    final double gridSize = side - gridPad * 2;
    final double cellSize = gridSize / 8.0;
    final double ledRadius = cellSize * 0.405;
    final double startOffset = -half + gridPad + cellSize / 2;

    // İlk geçiş: Sönük LED kubbelerini çiz
    for (int r = 0; r < 8; r++) {
      for (int c = 0; c < 8; c++) {
        final Offset ledCenter = Offset(
          startOffset + c * cellSize,
          startOffset + r * cellSize,
        );
        _drawOffLed(canvas, ledCenter, ledRadius);
      }
    }

    // İkinci geçiş: Yanan LED'lerin dış radyal glow halelerini çiz
    for (int r = 0; r < 8; r++) {
      for (int c = 0; c < 8; c++) {
        final _LedState cell = grid[r][c];
        if (cell.intensity <= 0.02 || cell.palette == null) continue;
        final Offset ledCenter = Offset(
          startOffset + c * cellSize,
          startOffset + r * cellSize,
        );
        _drawLedGlow(
          canvas,
          ledCenter,
          ledRadius,
          cell.intensity,
          cell.palette!,
          celebrationBoost,
        );
      }
    }

    // Üçüncü geçiş: Yanan LED 3B kubbelerini + parlak çekirdek highlight'ı çiz
    for (int r = 0; r < 8; r++) {
      for (int c = 0; c < 8; c++) {
        final _LedState cell = grid[r][c];
        if (cell.intensity <= 0.02 || cell.palette == null) continue;
        final Offset ledCenter = Offset(
          startOffset + c * cellSize,
          startOffset + r * cellSize,
        );
        _drawOnLed(
          canvas,
          ledCenter,
          ledRadius,
          cell.intensity,
          cell.palette!,
          celebrationBoost,
        );
      }
    }

    canvas.restore();
  }

  void _drawOffLed(Canvas canvas, Offset center, double radius) {
    final Paint socketPaint = Paint()..color = const Color(0xFF05070B);
    canvas.drawCircle(center, radius * 1.06, socketPaint);

    final Rect rect = Rect.fromCircle(center: center, radius: radius);
    final Paint domePaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.28, -0.32),
        radius: 0.95,
        colors: [
          Color(0xFF283144),
          Color(0xFF1B2230),
          Color(0xFF10151F),
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawCircle(center, radius, domePaint);

    final Offset specCenter = Offset(
      center.dx - radius * 0.24,
      center.dy - radius * 0.24,
    );
    final Paint specPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.075);
    canvas.drawCircle(specCenter, radius * 0.28, specPaint);
  }

  void _drawLedGlow(
    Canvas canvas,
    Offset center,
    double radius,
    double intensity,
    _LedPalette palette,
    double celebrationBoost,
  ) {
    final double glowRadius = radius * (2.25 + celebrationBoost * 0.75);
    final Rect glowRect = Rect.fromCircle(center: center, radius: glowRadius);
    final double alpha =
        ((0.46 + celebrationBoost * 0.35) * intensity).clamp(0.0, 0.85);

    final Paint glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.glow.withValues(alpha: alpha),
          palette.glow.withValues(alpha: alpha * 0.35),
          palette.glow.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(glowRect);

    canvas.drawCircle(center, glowRadius, glowPaint);
  }

  void _drawOnLed(
    Canvas canvas,
    Offset center,
    double radius,
    double intensity,
    _LedPalette palette,
    double celebrationBoost,
  ) {
    final Rect rect = Rect.fromCircle(center: center, radius: radius);
    final double clampedIntensity = intensity.clamp(0.0, 1.0);

    // Ana parlak 3B LED kubbesi
    final Paint domePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.18, -0.22),
        radius: 0.95,
        colors: [
          Color.lerp(
            palette.bright,
            palette.coreTint,
            celebrationBoost * 0.75,
          )!
              .withValues(alpha: clampedIntensity),
          palette.bright.withValues(alpha: clampedIntensity),
          palette.base.withValues(alpha: clampedIntensity),
          palette.deep.withValues(alpha: clampedIntensity),
        ],
        stops: const [0.0, 0.30, 0.72, 1.0],
      ).createShader(rect);
    canvas.drawCircle(center, radius, domePaint);

    // Ortada parlak açık çekirdek highlight
    final Offset highlightCenter = Offset(
      center.dx - radius * 0.14,
      center.dy - radius * 0.16,
    );
    final double highlightRadius = radius * (0.48 + celebrationBoost * 0.15);
    final Rect highlightRect =
        Rect.fromCircle(center: highlightCenter, radius: highlightRadius);

    final Paint highlightPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(
            alpha: (0.88 + celebrationBoost * 0.12).clamp(0.0, 1.0) *
                clampedIntensity,
          ),
          palette.coreTint.withValues(alpha: 0.58 * clampedIntensity),
          palette.bright.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(highlightRect);
    canvas.drawCircle(highlightCenter, highlightRadius, highlightPaint);

    // İnce dış kenar parıltısı
    final Paint rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = palette.rim.withValues(alpha: 0.44 * clampedIntensity);
    canvas.drawCircle(center, radius - 0.3, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _DotMatrixHourglassPainter oldDelegate) {
    return oldDelegate.simVersion != simVersion ||
        oldDelegate.activeQuarterIndex != activeQuarterIndex ||
        oldDelegate.isCompleted != isCompleted ||
        oldDelegate.celebrationValue != celebrationValue ||
        oldDelegate.squareSide != squareSide ||
        oldDelegate.isDark != isDark;
  }
}
