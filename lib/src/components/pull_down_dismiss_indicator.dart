import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../tokens/colors.dart';
import '../tokens/tokens.dart';

/// 당기는 동안 테두리 호가 차고, 다 차면 채운 원으로 바뀌는 닫기 진행 표시.
class OloidPullDownDismissIndicator extends StatelessWidget {
  const OloidPullDownDismissIndicator({
    super.key,
    required this.progress,
    this.icon = FontAwesomeIcons.chevronDown,
  });

  final double progress;
  final FaIconData icon;

  static const Duration _armedColorDuration = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final colors = OloidColors.of(context);
    final clamped = progress.clamp(0.0, 1.0).toDouble();
    final isArmed = clamped >= 1;
    final opacity = (clamped * 1.6).clamp(0.0, 1.0).toDouble();
    final scale = 0.6 + 0.4 * clamped;
    final arcColor = colors.textPrimary.withValues(alpha: 0.65);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: isArmed ? 1 : 0),
      duration: _armedColorDuration,
      curve: Curves.easeOut,
      builder: (context, armed, _) {
        final fillColor = Color.lerp(
          Colors.transparent,
          colors.textPrimary,
          armed,
        )!;
        final iconColor = Color.lerp(
          colors.textPrimary.withValues(alpha: 0.8),
          colors.background,
          armed,
        )!;

        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: scale,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: colors.background,
                shape: BoxShape.circle,
                boxShadow: OloidShadows.floating(colors),
              ),
              child: CustomPaint(
                painter: _OloidPullDownDismissPainter(
                  progress: clamped,
                  trackColor: colors.backgroundSecondary,
                  arcColor: Color.lerp(arcColor, fillColor, armed)!,
                  fillColor: fillColor,
                ),
                child: Center(
                  child: FaIcon(icon, size: 20.8, color: iconColor),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OloidPullDownDismissPainter extends CustomPainter {
  const _OloidPullDownDismissPainter({
    required this.progress,
    required this.trackColor,
    required this.arcColor,
    required this.fillColor,
  });

  final double progress;
  final Color trackColor;
  final Color arcColor;
  final Color fillColor;

  static const double _strokeWidth = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - _strokeWidth) / 2;

    if (fillColor.a > 0) {
      canvas.drawCircle(center, radius, Paint()..color = fillColor);
    }

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final arcPaint = Paint()
      ..color = arcColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = _strokeWidth;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(_OloidPullDownDismissPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.arcColor != arcColor ||
        oldDelegate.fillColor != fillColor;
  }
}
