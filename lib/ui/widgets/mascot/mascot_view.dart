import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/mascot_model.dart';
import 'mascot_painter.dart';

class MascotView extends StatefulWidget {
  final MascotModel mascot;
  final double size;
  final bool showSpeechBubble;
  final VoidCallback? onTap;

  const MascotView({
    super.key,
    required this.mascot,
    this.size = 140,
    this.showSpeechBubble = false,
    this.onTap,
  });

  @override
  State<MascotView> createState() => _MascotViewState();
}

class _MascotViewState extends State<MascotView>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _equipPopController;
  late Animation<double> _equipScale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _equipPopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _equipScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.08)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 42,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.08, end: 0.97)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 28,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.97, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 30,
      ),
    ]).animate(_equipPopController);
  }

  @override
  void didUpdateWidget(covariant MascotView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changedAccessory =
        oldWidget.mascot.equippedHatId != widget.mascot.equippedHatId ||
            oldWidget.mascot.equippedCostumeId !=
                widget.mascot.equippedCostumeId ||
            oldWidget.mascot.equippedToolId != widget.mascot.equippedToolId;
    if (changedAccessory) {
      _equipPopController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _equipPopController.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    _equipPopController.forward(from: 0.0);
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showSpeechBubble) ...[
            _buildSpeechBubble(context),
            const SizedBox(height: 6),
          ],
          AnimatedBuilder(
            animation: Listenable.merge([_controller, _equipPopController]),
            builder: (context, child) {
              return Transform.scale(
                scale: _equipScale.value,
                child: CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: MascotPainter(
                    mood: widget.mascot.mood,
                    hatId: widget.mascot.equippedHatId,
                    costumeId: widget.mascot.equippedCostumeId,
                    toolId: widget.mascot.equippedToolId,
                    animationValue: _controller.value,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSpeechBubble(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDirty = widget.mascot.mood == MascotMood.dirtyMicrobes;
    final accentColor = isDirty ? AppColors.redMissed : AppColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? AppColors.inputFillDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: isDark ? 0.22 : 0.14),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: accentColor.withValues(alpha: isDirty ? 0.55 : 0.26),
          width: 1.4,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isDirty
                ? '🦠'
                : (widget.mascot.mood == MascotMood.sleepy ? '💤' : '✨'),
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              widget.mascot.moodMessage,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.textDark : AppColors.textLight,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
