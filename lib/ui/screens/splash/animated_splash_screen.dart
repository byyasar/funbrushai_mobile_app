import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/providers/mascot_provider.dart';
import '../../../data/models/mascot_model.dart';
import '../../widgets/mascot/mascot_painter.dart';
import '../home_screen.dart';
import 'splash_effects_painter.dart';
import 'splash_smart_toothbrush_painter.dart';

/// Hikâyeli 60 FPS açılış ekranı.
///
/// Uykulu maskot sahneye gelir, akıllı diş fırçası 2.5 tempolu süpürme ile
/// onu köpükler eşliğinde pırıl pırıl hale getirir ve arka plan başlatmaları
/// paralel tamamlanırken `HomeScreen`'e yumuşakça geçiş yapılır.
class AnimatedSplashScreen extends StatefulWidget {
  final Future<void> bootstrapFuture;
  final WidgetBuilder? nextScreenBuilder;
  final Duration totalDuration;
  final Duration reducedMotionDuration;
  final Duration maxWaitAfterAnimation;

  const AnimatedSplashScreen({
    super.key,
    required this.bootstrapFuture,
    this.nextScreenBuilder,
    this.totalDuration = const Duration(milliseconds: 2800),
    this.reducedMotionDuration = const Duration(milliseconds: 400),
    this.maxWaitAfterAnimation = const Duration(seconds: 8),
  });

  @override
  State<AnimatedSplashScreen> createState() => _AnimatedSplashScreenState();
}

class _AnimatedSplashScreenState extends State<AnimatedSplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _idleController;

  Timer? _reducedMotionTimer;
  Timer? _maxWaitTimer;

  bool _bootstrapDone = false;
  bool _animationDone = false;
  bool _skipRequested = false;
  bool _navigated = false;
  bool _disableAnimations = false;
  bool _dependenciesInitialized = false;

  // Zaman çizelgesi oranları (2800 ms baz alınarak normalize edilmiştir)
  static const double _brushStart = 0.52 / 2.80; // ~0.1857
  static const double _brushEnd = 1.65 / 2.80; // ~0.5893
  static const double _sparkleStart = 1.55 / 2.80; // ~0.5536
  static const double _sparkleEnd = 2.45 / 2.80; // ~0.8750
  static const double _sheenStart = 1.62 / 2.80; // ~0.5786
  static const double _sheenEnd = 2.15 / 2.80; // ~0.7679
  static const double _titleStart = 1.62 / 2.80; // ~0.5786
  static const double _titleEnd = 2.06 / 2.80; // ~0.7357
  static const double _exitStart = 2.48 / 2.80; // ~0.8857
  static const double _zzzEnd = 0.85 / 2.80; // ~0.3036

  static const List<Color> _lightGradient = [
    Color(0xFF1E88E5),
    Color(0xFF2979FF),
    Color(0xFF40C4FF),
  ];

  static const List<Color> _darkGradient = [
    Color(0xFF0D2137),
    Color(0xFF102027),
    Color(0xFF1565C0),
  ];

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.totalDuration,
    )..addStatusListener(_onMainAnimationStatus);

    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    // Bootstrap hataya düşse dahi splash ekranı asla kilitlenmemeli.
    widget.bootstrapFuture.catchError((Object _) {}).whenComplete(() {
      if (!mounted) return;
      _bootstrapDone = true;
      if (_animationDone || _skipRequested) {
        _navigateNext();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (_dependenciesInitialized && disableAnimations == _disableAnimations) {
      return;
    }
    _dependenciesInitialized = true;
    _disableAnimations = disableAnimations;

    _reducedMotionTimer?.cancel();
    _maxWaitTimer?.cancel();

    if (_disableAnimations) {
      _controller.stop();
      _idleController.stop();
      _reducedMotionTimer = Timer(widget.reducedMotionDuration, () {
        if (!mounted) return;
        _animationDone = true;
        _tryNavigateOrWait();
      });
    } else {
      _controller.forward(from: 0.0);
    }
  }

  void _onMainAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _animationDone = true;
      _tryNavigateOrWait();
    }
  }

  void _tryNavigateOrWait() {
    if (!mounted || _navigated) return;
    if (_bootstrapDone) {
      _navigateNext();
      return;
    }

    // Bootstrap henüz tamamlanmadı: maskotu idle nefes/zıplama döngüsünde beklet.
    if (!_disableAnimations && !_idleController.isAnimating) {
      _idleController.repeat(reverse: true);
    }

    // Güvenli zaman aşımı: uzun gecikmede kilitlenmeden geçiş yap.
    _maxWaitTimer ??= Timer(widget.maxWaitAfterAnimation, () {
      if (!mounted) return;
      _navigateNext();
    });
  }

  void _handleTapToSkip() {
    if (!mounted || _navigated) return;
    _skipRequested = true;

    if (_bootstrapDone) {
      _navigateNext();
      return;
    }

    if (!_disableAnimations && _controller.value < _exitStart) {
      _controller.stop();
      _controller.value = _exitStart;
      _animationDone = true;
    }
    _tryNavigateOrWait();
  }

  void _navigateNext() {
    if (!mounted || _navigated) return;
    _navigated = true;

    _reducedMotionTimer?.cancel();
    _maxWaitTimer?.cancel();
    _idleController.stop();

    final builder = widget.nextScreenBuilder ?? (_) => const HomeScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration:
            _disableAnimations ? Duration.zero : const Duration(milliseconds: 320),
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (ctx, animation, secondaryAnimation) => builder(ctx),
        transitionsBuilder: (ctx, animation, secondaryAnimation, child) {
          if (_disableAnimations) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  MascotModel _readMascot(BuildContext context) {
    try {
      return context.watch<MascotProvider>().mascot;
    } on ProviderNotFoundException {
      return const MascotModel();
    }
  }

  @override
  void dispose() {
    _reducedMotionTimer?.cancel();
    _maxWaitTimer?.cancel();
    _controller.removeStatusListener(_onMainAnimationStatus);
    _controller.dispose();
    _idleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mascot = _readMascot(context);
    final gradientColors = isDark ? _darkGradient : _lightGradient;

    return Scaffold(
      backgroundColor: gradientColors.first,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTapToSkip,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: gradientColors,
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (_disableAnimations) {
                  return _buildReducedMotionScene(
                    context,
                    constraints,
                    mascot,
                    isDark,
                  );
                }
                return AnimatedBuilder(
                  animation: Listenable.merge([_controller, _idleController]),
                  builder: (context, _) {
                    return _buildAnimatedScene(
                      context,
                      constraints,
                      mascot,
                      isDark,
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Erişilebilirlik (`disableAnimations == true`) için statik, sade açılış.
  /// Bu ağaçta [SplashSmartToothbrushPainter] kesinlikle yer almaz.
  Widget _buildReducedMotionScene(
    BuildContext context,
    BoxConstraints constraints,
    MascotModel mascot,
    bool isDark,
  ) {
    final mascotSize = math
        .min(constraints.maxWidth * 0.60, constraints.maxHeight * 0.42)
        .clamp(120.0, 260.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        children: [
          const Spacer(flex: 2),
          SizedBox(
            width: mascotSize,
            height: mascotSize,
            child: CustomPaint(
              painter: MascotPainter(
                mood: MascotMood.sparkling,
                hatId: mascot.equippedHatId,
                costumeId: mascot.equippedCostumeId,
                toolId: mascot.equippedToolId,
                animationValue: 0.0,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildTitleBlock(context, opacity: 1.0, slideOffset: 0.0),
          const Spacer(flex: 3),
          _buildSkipHint(context, opacity: 0.72),
        ],
      ),
    );
  }

  /// Tam 60 FPS hikâyeli açılış sahnesi.
  Widget _buildAnimatedScene(
    BuildContext context,
    BoxConstraints constraints,
    MascotModel mascot,
    bool isDark,
  ) {
    final w = constraints.maxWidth;
    final h = constraints.maxHeight;
    final t = _controller.value;
    final totalSeconds = widget.totalDuration.inMilliseconds / 1000.0;
    final elapsedSeconds = t * totalSeconds;

    final mascotSize = math.min(w * 0.64, h * 0.44).clamp(128.0, 280.0);
    final isSparkling = t >= _sparkleStart;

    // 1. Maskot giriş, fırçalama sallanması ve elastic pop ölçeği
    final entryProgress = (t / (0.48 / 2.80)).clamp(0.0, 1.0);
    final entryScale = Curves.easeOutBack.transform(entryProgress);
    final popProgress = isSparkling
        ? ((t - _sparkleStart) / (0.42 / 2.80)).clamp(0.0, 1.0)
        : 0.0;
    final popScale = isSparkling
        ? 1.0 + math.sin(popProgress * math.pi) * 0.14
        : 1.0;

    final isScrubbing = t >= _brushStart && t <= _brushEnd;
    final scrubWiggle =
        isScrubbing ? math.sin(elapsedSeconds * 22.0) * 0.05 : 0.0;

    final exitProgress = ((t - _exitStart) / (1.0 - _exitStart)).clamp(0.0, 1.0);
    final exitScale = lerpDouble(1.0, 0.96, exitProgress)!;
    final sceneOpacity = _animationDone && !_bootstrapDone
        ? 1.0
        : (1.0 - Curves.easeInOutCubic.transform(exitProgress) * 0.15)
            .clamp(0.0, 1.0);

    final mascotAlpha = (t / (0.25 / 2.80)).clamp(0.0, 1.0);
    final mascotWave = _idleController.isAnimating
        ? _idleController.value
        : (isSparkling
            ? (math.sin((elapsedSeconds - 1.55) * 6.0) * 0.5 + 0.5)
            : (math.sin(elapsedSeconds * 2.0) * 0.15 + 0.15));

    // 2. Efekt ilerlemeleri
    final zzzProgress = (t / _zzzEnd).clamp(0.0, 1.0);
    final sweepT =
        ((t - _brushStart) / (_brushEnd - _brushStart)).clamp(0.0, 1.0);
    final foamProgress = isScrubbing ? sweepT : 0.0;
    final sparkleProgress = isSparkling
        ? ((t - _sparkleStart) / (_sparkleEnd - _sparkleStart)).clamp(0.0, 1.0)
        : 0.0;
    final sheenProgress = (t >= _sheenStart && t <= _sheenEnd)
        ? ((t - _sheenStart) / (_sheenEnd - _sheenStart)).clamp(0.0, 1.0)
        : 0.0;

    // 3. Başlık yükseliş ve görünürlük hesabı
    final titleRaw =
        ((t - _titleStart) / (_titleEnd - _titleStart)).clamp(0.0, 1.0);
    final titleCurve = Curves.easeOutBack.transform(titleRaw);
    final titleOpacity = ((t - _titleStart) / (0.25 / 2.80)).clamp(0.0, 1.0);
    final titleOffset = (1.0 - titleCurve) * 16.0;

    // 4. Fırça hareket parametreleri (2.5 tempolu gidiş-geliş)
    Widget? brushWidget;
    if (isScrubbing) {
      final brushEnter =
          Curves.easeOutCubic.transform((sweepT / 0.16).clamp(0.0, 1.0));
      final brushExit = 1.0 -
          Curves.easeInOutCubic
              .transform(((sweepT - 0.82) / 0.18).clamp(0.0, 1.0));
      final phaseAngle = sweepT * math.pi * 5.0; // 2.5 döngü
      final velocity = math.cos(phaseAngle);
      final scrubX = math.sin(phaseAngle) * w * 0.18;
      final scrubY = math.cos(phaseAngle * 0.5) * h * 0.032;

      final brushWidth = (w * 0.72).clamp(210.0, 320.0);
      final brushHeight = brushWidth * 0.40;
      final centerX = w * 0.58 +
          scrubX +
          (1.0 - brushEnter) * w * 0.52 +
          (1.0 - brushExit) * w * 0.55;
      final centerY = h * 0.42 + scrubY;

      brushWidget = Positioned(
        left: centerX - brushWidth * 0.5,
        top: centerY - brushHeight * 0.5,
        width: brushWidth,
        height: brushHeight,
        child: Opacity(
          opacity: (brushEnter * brushExit).clamp(0.0, 1.0),
          child: Transform.rotate(
            angle: -0.26 + math.sin(phaseAngle) * 0.12,
            child: CustomPaint(
              painter: SplashSmartToothbrushPainter(
                bristleBend: (-velocity * 0.95).clamp(-1.0, 1.0),
                pasteAmount: lerpDouble(1.0, 0.15, sweepT)!,
                pulsePhase: (elapsedSeconds * 1.4) % 1.0,
                motionDirection: velocity,
                showMotionArcs: true,
              ),
            ),
          ),
        ),
      );
    }

    return Opacity(
      opacity: sceneOpacity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Arka plan parlama halkası + köpük + yıldız + z Z + sheen
          IgnorePointer(
            child: CustomPaint(
              painter: SplashEffectsPainter(
                elapsedSeconds: elapsedSeconds,
                zzzProgress: zzzProgress,
                foamProgress: foamProgress,
                sparkleProgress: sparkleProgress,
                sheenProgress: sheenProgress,
                isDark: isDark,
              ),
            ),
          ),

          // Ana içerik sütunu (küçük ekran / büyük yazı uyumlu)
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              children: [
                const Spacer(flex: 2),
                Opacity(
                  opacity: mascotAlpha,
                  child: Transform.rotate(
                    angle: scrubWiggle,
                    child: Transform.scale(
                      scale: entryScale * popScale * exitScale,
                      child: SizedBox(
                        width: mascotSize,
                        height: mascotSize,
                        child: CustomPaint(
                          painter: MascotPainter(
                            mood: isSparkling
                                ? MascotMood.sparkling
                                : MascotMood.sleepy,
                            hatId: mascot.equippedHatId,
                            costumeId: mascot.equippedCostumeId,
                            toolId: isSparkling
                                ? mascot.equippedToolId
                                : 'tool_none',
                            animationValue: mascotWave,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  flex: 2,
                  child: _buildTitleBlock(
                    context,
                    opacity: titleOpacity,
                    slideOffset: titleOffset,
                  ),
                ),
                const Spacer(flex: 1),
                _buildSkipHint(
                  context,
                  opacity: titleOpacity > 0.1 ? 0.72 : 0.56,
                ),
              ],
            ),
          ),

          // Akıllı diş fırçası süpürme katmanı
          if (brushWidget != null) brushWidget,
        ],
      ),
    );
  }

  Widget _buildTitleBlock(
    BuildContext context, {
    required double opacity,
    required double slideOffset,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, slideOffset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'BrushAI',
                textAlign: TextAlign.center,
                style: (textTheme.headlineLarge ?? const TextStyle()).copyWith(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                  height: 1.15,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Flexible(
              child: Text(
                'splash.tagline'.tr(),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: (textTheme.titleMedium ?? const TextStyle()).copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkipHint(BuildContext context, {required double opacity}) {
    final textTheme = Theme.of(context).textTheme;

    return Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4.0),
        child: Text(
          'splash.tap_to_skip'.tr(),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: (textTheme.bodySmall ?? const TextStyle()).copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }
}
