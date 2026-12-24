import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/colors.dart';
import '../tokens/tokens.dart';

typedef OloidPullDownDismissCallback = FutureOr<void> Function();

/// 아래로 당길 때 진행 표시를 그리고, 임계값을 넘겨 놓으면 시트를 닫는다.
///
/// MemoAid처럼 최상단을 넘어간 스크롤 거리로 진행률을 계산한다. 스크롤은
/// `BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics())`를 권장한다.
/// 본문 이동은 자식의 scroll physics에 맡기며 별도 이동 효과를 주지 않는다.
/// 스크롤이 없는 본문에서는 수직 드래그로 진행률을 계산한다.
class OloidPullDownDismissSheetBody extends StatefulWidget {
  const OloidPullDownDismissSheetBody({
    super.key,
    required this.child,
    this.onDismiss,
    this.threshold = 72,
  });

  final Widget child;
  final OloidPullDownDismissCallback? onDismiss;
  final double threshold;

  @override
  State<OloidPullDownDismissSheetBody> createState() =>
      _OloidPullDownDismissSheetBodyState();
}

class _OloidPullDownDismissSheetBodyState
    extends State<OloidPullDownDismissSheetBody> {
  late final ValueNotifier<double> _progress = ValueNotifier(0);
  int? _activePointer;
  double _distance = 0;
  bool _hasLiveExtent = false;
  bool _scrollGesture = false;
  bool _isSettling = false;
  bool _isDismissing = false;
  bool _hasArmedHaptic = false;

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  void _setDistance(double distance) {
    _distance = math.max(0, distance).toDouble();
    final threshold = widget.threshold;
    final progress = threshold <= 0
        ? (_distance > 0 ? 1.0 : 0.0)
        : (_distance / threshold).clamp(0.0, 1.0).toDouble();

    if (progress >= 1 && !_hasArmedHaptic) {
      _hasArmedHaptic = true;
      HapticFeedback.mediumImpact();
    } else if (progress < 1) {
      _hasArmedHaptic = false;
    }

    _isSettling = false;
    _progress.value = progress;
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0 ||
        notification.metrics.axis != Axis.vertical ||
        _activePointer == null) {
      return false;
    }

    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _scrollGesture = true;
      _hasLiveExtent = false;
      _setDistance(0);
    }

    final metrics = notification.metrics;
    final atTop = metrics.extentBefore <= 0;
    if (notification is OverscrollNotification &&
        notification.dragDetails != null) {
      _scrollGesture = true;
      // Bouncing scroll은 실제 넘어간 거리를 우선한다. Clamping scroll은
      // 위치가 바뀌지 않으므로 최상단 overscroll 델타를 누적한다.
      if (_hasLiveExtent) return false;
      if (!atTop || notification.overscroll >= 0) {
        _hasLiveExtent = false;
        _setDistance(0);
      } else {
        _setDistance(_distance - notification.overscroll);
      }
    } else if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null) {
      _scrollGesture = true;
      final pullExtent = metrics.minScrollExtent - metrics.pixels;
      if (!atTop) {
        _hasLiveExtent = false;
        _setDistance(0);
      } else if (pullExtent > 0) {
        _hasLiveExtent = true;
        _setDistance(pullExtent);
      } else if (_hasLiveExtent) {
        _setDistance(0);
      }
    }
    // 손을 놓은 뒤의 bounce 복귀는 진행률에 반영하지 않는다.
    return false;
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    _distance = 0;
    _hasLiveExtent = false;
    _scrollGesture = false;
    _hasArmedHaptic = false;
    _isSettling = false;
    _progress.value = 0;
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    // 자식 스크롤이 드래그를 처리하면 스크롤 알림만 사용한다.
    if (_activePointer == null || _scrollGesture) return;
    _setDistance(_distance + (details.primaryDelta ?? 0));
  }

  void _handlePointerUp(PointerEvent event) {
    if (_activePointer != event.pointer) return;
    _activePointer = null;
    _hasArmedHaptic = false;

    final isArmed =
        widget.threshold <= 0 ? _distance > 0 : _distance >= widget.threshold;
    if (isArmed) {
      _distance = 0;
      _progress.value = 0;
      unawaited(_dismiss());
      return;
    }

    if (_distance > 0) {
      _isSettling = true;
      _progress.value = 0;
    }
    _distance = 0;
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (_activePointer != event.pointer) return;
    _activePointer = null;
    _distance = 0;
    _hasArmedHaptic = false;
    _isSettling = true;
    _progress.value = 0;
  }

  Future<void> _dismiss() async {
    if (!mounted || _isDismissing) return;
    _isDismissing = true;
    try {
      final callback = widget.onDismiss;
      if (callback != null) {
        await callback();
      } else {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        _isDismissing = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _handleScrollNotification,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _handlePointerDown,
        onPointerUp: _handlePointerUp,
        onPointerCancel: _handlePointerCancel,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          // 당겨 닫기는 화면 읽기 동작이 아니다(닫기 버튼이 따로 있다). semantics에
          // 넣으면 스크롤 액션이 붙은 노드 하나로 본문의 글과 입력창이 합쳐진다.
          excludeFromSemantics: true,
          onVerticalDragUpdate: _handleVerticalDragUpdate,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              widget.child,
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: IgnorePointer(child: _buildIndicator()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIndicator() {
    return ValueListenableBuilder<double>(
      valueListenable: _progress,
      builder: (context, progress, _) {
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(end: progress),
          duration:
              _isSettling ? const Duration(milliseconds: 200) : Duration.zero,
          curve: Curves.easeOut,
          builder: (context, value, __) {
            if (value <= 0) return const SizedBox.shrink();
            return Padding(
              padding: EdgeInsets.only(bottom: 24 + 12 * value.clamp(0.0, 1.0)),
              child: Center(
                child: _OloidPullDownDismissIndicator(progress: value),
              ),
            );
          },
        );
      },
    );
  }
}

class _OloidPullDownDismissIndicator extends StatelessWidget {
  const _OloidPullDownDismissIndicator({required this.progress});

  final double progress;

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
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 22,
                    color: iconColor,
                  ),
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
