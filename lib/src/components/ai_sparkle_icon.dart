import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';

/// memoaid의 AI 네 꼭짓점 별 아이콘.
///
/// 기본은 파란색 그라데이션이며, [color]를 지정하면 단색으로 그린다.
/// [animated]를 켜면 은은하게 커졌다 작아지고 빛이 움직인다. 시스템의
/// 동작 줄이기 설정이 켜져 있으면 애니메이션을 멈춘다.
class OloidAiSparkleIcon extends StatefulWidget {
  const OloidAiSparkleIcon({
    super.key,
    this.size = 16,
    this.color,
    this.animated = false,
    this.glowOpacity = 1,
  });

  final double size;
  final Color? color;
  final bool animated;
  final double glowOpacity;

  @override
  State<OloidAiSparkleIcon> createState() => _OloidAiSparkleIconState();
}

class _OloidAiSparkleIconState extends State<OloidAiSparkleIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mediaQuery = MediaQuery.maybeOf(context);
    _reduceMotion =
        (mediaQuery?.disableAnimations ?? false) ||
        (mediaQuery?.accessibleNavigation ?? false);
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant OloidAiSparkleIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final shouldAnimate = widget.animated && !_reduceMotion;
    if (shouldAnimate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!shouldAnimate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.animated || _reduceMotion) {
      return _buildIcon(progress: 0);
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final progress = _controller.value;
        final pulse = (math.sin(progress * math.pi * 2) + 1) / 2;
        return Transform.scale(
          scale: 1 + pulse * 0.07,
          child: _buildIcon(progress: progress),
        );
      },
    );
  }

  Widget _buildIcon({required double progress}) {
    final colors = OloidColors.of(context);
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: CustomPaint(
        painter: _OloidAiSparklePainter(
          color: widget.color,
          start: colors.aiIconStart,
          end: colors.aiIconEnd,
          progress: progress,
          animated: widget.animated,
          glowOpacity: widget.glowOpacity,
        ),
      ),
    );
  }
}

class _OloidAiSparklePainter extends CustomPainter {
  const _OloidAiSparklePainter({
    required this.color,
    required this.start,
    required this.end,
    required this.progress,
    required this.animated,
    required this.glowOpacity,
  });

  final Color? color;
  final Color start;
  final Color end;
  final double progress;
  final bool animated;
  final double glowOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final path = Path()
      ..moveTo(11.017, 2.814)
      ..cubicTo(11.213, 1.777, 12.787, 1.777, 12.983, 2.814)
      ..lineTo(14.034, 8.372)
      ..cubicTo(14.189, 9.189, 14.811, 9.811, 15.628, 9.966)
      ..lineTo(21.186, 11.017)
      ..cubicTo(22.223, 11.213, 22.223, 12.787, 21.186, 12.983)
      ..lineTo(15.628, 14.034)
      ..cubicTo(14.811, 14.189, 14.189, 14.811, 14.034, 15.628)
      ..lineTo(12.983, 21.186)
      ..cubicTo(12.787, 22.223, 11.213, 22.223, 11.017, 21.186)
      ..lineTo(9.966, 15.628)
      ..cubicTo(9.811, 14.811, 9.189, 14.189, 8.372, 14.034)
      ..lineTo(2.814, 12.983)
      ..cubicTo(1.777, 12.787, 1.777, 11.213, 2.814, 11.017)
      ..lineTo(8.372, 9.966)
      ..cubicTo(9.189, 9.811, 9.811, 9.189, 9.966, 8.372)
      ..close();

    canvas
      ..save()
      ..scale(scale);
    final paint = Paint()..style = PaintingStyle.fill;

    if (animated) {
      final glow = (math.sin(progress * math.pi * 2 - math.pi / 4) + 1) / 2;
      final haloColor = color ?? start;
      final pathGlowColor = color ?? end;
      final haloPaint = Paint()
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.5)
        ..color = haloColor.withValues(
          alpha: (0.04 + glow * 0.06) * glowOpacity,
        );
      final pathGlowPaint = Paint()
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
        ..color = pathGlowColor.withValues(
          alpha: (0.05 + glow * 0.08) * glowOpacity,
        );

      canvas.drawCircle(Offset(12, 12), 9.5 + glow * 4.5, haloPaint);
      canvas.drawPath(path, pathGlowPaint);
    }

    if (color != null) {
      paint.color = color!;
    } else {
      final shimmer = animated ? math.sin(progress * math.pi * 2) * 0.42 : 0.0;
      paint.shader = LinearGradient(
        begin: Alignment(-1 + shimmer, -1),
        end: Alignment(1 + shimmer, 1),
        colors: [start, Color.lerp(start, end, 0.5)!, end],
      ).createShader(const Rect.fromLTWH(0, 0, 24, 24));
    }

    canvas
      ..drawPath(path, paint)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _OloidAiSparklePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.start != start ||
        oldDelegate.end != end ||
        oldDelegate.progress != progress ||
        oldDelegate.animated != animated ||
        oldDelegate.glowOpacity != glowOpacity;
  }
}
