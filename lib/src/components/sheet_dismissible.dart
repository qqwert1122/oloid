import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../tokens/tokens.dart';
import 'pull_down_dismiss_indicator.dart';

/// Oloid 시트의 배경도 당기는 진행률에 맞춰 함께 밝아지는 모달 경로.
Future<T?> showOloidSheetRoute<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool isDismissible = true,
}) {
  final navigator = Navigator.of(context);
  final localizations = MaterialLocalizations.of(context);
  return navigator.push<T>(
    _OloidSheetRoute<T>(
      builder: builder,
      isScrollControlled: isScrollControlled,
      isDismissible: isDismissible,
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
      barrierLabel: localizations.scrimLabel,
      barrierOnTapHint: localizations.scrimOnTapHint(
        localizations.bottomSheetLabel,
      ),
      modalBarrierColor: Theme.of(context).bottomSheetTheme.modalBarrierColor,
    ),
  );
}

class _OloidSheetRoute<T> extends ModalBottomSheetRoute<T> {
  _OloidSheetRoute({
    required super.builder,
    required super.isScrollControlled,
    required super.isDismissible,
    super.capturedThemes,
    super.barrierLabel,
    super.barrierOnTapHint,
    super.modalBarrierColor,
  }) : super(
         backgroundColor: Colors.transparent,
         enableDrag: false,
         showDragHandle: false,
       );

  final dismissProgress = ValueNotifier<double>(0);

  @override
  Widget buildModalBarrier() => ValueListenableBuilder<double>(
    valueListenable: dismissProgress,
    child: super.buildModalBarrier(),
    builder: (_, progress, child) => Opacity(
      key: const ValueKey('oloid-sheet-barrier'),
      opacity: 1 - progress,
      child: child,
    ),
  );

  @override
  void dispose() {
    dismissProgress.dispose();
    super.dispose();
  }
}

/// 손잡이·상단 바에서 시작한 드래그를 본문 당기기와 구분한다.
class OloidSheetDragRegion extends StatelessWidget {
  const OloidSheetDragRegion({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (event) => context
        .getInheritedWidgetOfExactType<_SheetDragScope>()
        ?.onHandlePointerDown(event.pointer),
    child: child,
  );
}

class _SheetDragScope extends InheritedWidget {
  const _SheetDragScope({
    required this.onHandlePointerDown,
    required this.bodyShift,
    required super.child,
  });

  final ValueChanged<int> onHandlePointerDown;

  /// 스크롤이 없는 본문이 손가락을 따라 내려온 거리.
  final ValueListenable<double> bodyShift;

  @override
  bool updateShouldNotify(_SheetDragScope oldWidget) => false;
}

/// 스크롤이 없는 짧은 본문도 당기면 손가락을 따라 내려오게 한다.
///
/// 스크롤 본문은 스스로 바운스하므로 여기서는 움직이지 않는다.
class OloidSheetBodyFollower extends StatelessWidget {
  const OloidSheetBodyFollower({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shift = context
        .dependOnInheritedWidgetOfExactType<_SheetDragScope>()
        ?.bodyShift;
    if (shift == null) return child;
    return ValueListenableBuilder<double>(
      valueListenable: shift,
      child: child,
      builder: (_, value, child) => ClipRect(
        clipBehavior: value > 0 ? Clip.hardEdge : Clip.none,
        child: Transform.translate(offset: Offset(0, value), child: child),
      ),
    );
  }
}

/// 상단 영역 또는 본문의 스크롤 맨 위에서 아래로 당겨 닫는 공통 동작.
///
/// 본문을 당기면 memoaid처럼 본문이 손가락을 따라 내려오고 아래쪽에 원형
/// 진행률이 찬다. 임계값을 넘겨 놓아야 닫힌다. 손잡이·상단 바를 끌면 시트가
/// 바로 따라 내려온다. 시스템이 터치를 취소하면 닫지 않는다.
class OloidSheetDismissible extends StatefulWidget {
  const OloidSheetDismissible({
    super.key,
    required this.child,
    this.enabled = true,
    this.onDismiss,
    this.onProgressChanged,
    this.threshold = 120,
    this.indicatorInside = false,
    this.indicatorBottom,
    this.indicatorIcon = FontAwesomeIcons.chevronDown,
  }) : assert(threshold >= 0);

  final Widget child;
  final bool enabled;
  final FutureOr<void> Function()? onDismiss;
  final double threshold;
  final bool indicatorInside;

  /// 자체적으로 키보드를 피하는 페이지에서 하단 표시 위치를 지정한다.
  final double? indicatorBottom;
  final FaIconData indicatorIcon;

  /// 손잡이는 이동 비율, 본문은 닫기 임계값까지의 진행률을 전달한다.
  final ValueChanged<double>? onProgressChanged;

  @override
  State<OloidSheetDismissible> createState() => _OloidSheetDismissibleState();
}

class _OloidSheetDismissibleState extends State<OloidSheetDismissible>
    with SingleTickerProviderStateMixin {
  late final AnimationController _offset = AnimationController.unbounded(
    vsync: this,
  )..addListener(_publishProgress);
  final _bodyShift = ValueNotifier<double>(0);

  /// 스크롤 알림이 아니라 수직 드래그로 본문을 당기는 중인지.
  bool _plainBodyDrag = false;
  VelocityTracker? _velocity;
  int? _pointer;
  int? _handlePointer;
  bool _fromHandle = false;
  bool _scrollDrag = false;
  bool _hasLiveExtent = false;
  bool _dismissing = false;
  bool _ready = false;
  bool _pointerCancelled = false;
  _OloidSheetRoute<dynamic>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    _route = route is _OloidSheetRoute ? route : null;
  }

  void _publishProgress() {
    _bodyShift.value = _plainBodyDrag ? _offset.value : 0;
    final height = MediaQuery.sizeOf(context).height;
    final progress = _fromHandle
        ? (_offset.value / (height * 0.5)).clamp(0.0, 1.0)
        : 0.0;
    _route?.dismissProgress.value = progress;
    final bodyProgress = widget.threshold == 0
        ? (_offset.value > 0 ? 1.0 : 0.0)
        : (_offset.value / widget.threshold).clamp(0.0, 1.0);
    widget.onProgressChanged?.call(_fromHandle ? progress : bodyProgress);
  }

  @override
  void didUpdateWidget(OloidSheetDismissible oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _reset();
  }

  @override
  void dispose() {
    _offset.dispose();
    _bodyShift.dispose();
    super.dispose();
  }

  void _update(double delta) {
    _setDistance(_offset.value + delta);
  }

  void _dragBy(double delta) {
    _plainBodyDrag = !_fromHandle;
    // 짧은 본문도 바운스 스크롤과 같은 저항으로 당겨지게 한다.
    _update(_plainBodyDrag ? delta * 0.52 : delta);
  }

  void _setDistance(double distance) {
    if (!widget.enabled || _dismissing) return;
    if (ModalRoute.of(context)?.popDisposition ==
        RoutePopDisposition.doNotPop) {
      return;
    }
    _offset.stop();
    _offset.value = distance.clamp(0, double.infinity);
    final ready = _offset.value > 0 && _offset.value >= widget.threshold;
    if (!_fromHandle && ready && !_ready) HapticFeedback.mediumImpact();
    _ready = ready;
  }

  void _reset() {
    _scrollDrag = false;
    _ready = false;
    _offset.animateTo(0, duration: OloidMotion.fast, curve: OloidMotion.enter);
  }

  Future<void> _finish(double velocity) async {
    _scrollDrag = false;
    if (_pointerCancelled) {
      _reset();
      return;
    }
    if (_dismissing) return;
    if (widget.enabled &&
        (_offset.value > 0 &&
            (_offset.value >= widget.threshold ||
                (_fromHandle && velocity > 700)))) {
      if (ModalRoute.of(context)?.popDisposition ==
          RoutePopDisposition.doNotPop) {
        _reset();
        return;
      }
      _dismissing = true;
      if (_fromHandle) {
        _offset.animateTo(
          MediaQuery.sizeOf(context).height,
          duration: OloidMotion.fast,
          curve: Curves.easeInCubic,
        );
      } else {
        // 본문 당기기는 시트를 고정한다. 놓은 뒤에는 경로의 닫기 전환만 쓴다.
        // 짧은 본문은 제자리로 부드럽게 돌아간다.
        if (_plainBodyDrag) {
          _offset.animateTo(
            0,
            duration: OloidMotion.fast,
            curve: OloidMotion.enter,
          );
        } else {
          _offset.value = 0;
        }
      }
      if (widget.onDismiss case final onDismiss?) {
        await onDismiss();
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        _dismissing = false;
        _reset();
      } else {
        final handled = await Navigator.of(context).maybePop();
        if (!mounted || handled) return;
        _dismissing = false;
        _reset();
      }
      return;
    }
    _reset();
  }

  bool _onScroll(ScrollNotification notification) {
    if (!widget.enabled ||
        notification.depth != 0 ||
        notification.metrics.axisDirection != AxisDirection.down ||
        _pointer == null) {
      return false;
    }
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _scrollDrag = true;
      _hasLiveExtent = false;
      _setDistance(0);
    }
    final metrics = notification.metrics;
    final atTop = metrics.extentBefore <= 0;
    if (notification is OverscrollNotification &&
        notification.dragDetails != null &&
        (notification.overscroll < 0 || _scrollDrag)) {
      _scrollDrag = true;
      _fromHandle = false;
      if (_hasLiveExtent) return false;
      if (!atTop) {
        _setDistance(0);
      } else {
        // Clamping에서는 위치가 고정되므로 남은 거리만 누적·차감한다.
        _update(-notification.overscroll);
      }
    } else if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null) {
      _scrollDrag = true;
      _fromHandle = false;
      final pullExtent = metrics.minScrollExtent - metrics.pixels;
      if (!atTop) {
        _hasLiveExtent = false;
        _setDistance(0);
      } else if (pullExtent > 0) {
        // Oloid 0.6.0: Bouncing에서는 실제 최상단 밖 스크롤 거리를 쓴다.
        _hasLiveExtent = true;
        _setDistance(pullExtent);
      } else if (_hasLiveExtent) {
        _setDistance(0);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) {
        if (_pointer != null) return;
        _pointerCancelled = false;
        _plainBodyDrag = false;
        _hasLiveExtent = false;
        _fromHandle = _handlePointer == event.pointer;
        _handlePointer = null;
        _pointer = event.pointer;
        _velocity = VelocityTracker.withKind(event.kind)
          ..addPosition(event.timeStamp, event.position);
      },
      onPointerMove: (event) {
        if (event.pointer == _pointer) {
          _velocity?.addPosition(event.timeStamp, event.position);
        }
      },
      onPointerUp: (event) {
        if (event.pointer != _pointer) return;
        if (_scrollDrag) {
          _finish(_velocity?.getVelocity().pixelsPerSecond.dy ?? 0);
        }
        _pointer = null;
        _velocity = null;
      },
      onPointerCancel: (event) {
        if (event.pointer != _pointer) return;
        _pointerCancelled = true;
        _reset();
        _pointer = null;
        _velocity = null;
      },
      child: _SheetDragScope(
        onHandlePointerDown: (pointer) => _handlePointer = pointer,
        bodyShift: _bodyShift,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          // 당겨 닫기는 화면 읽기 동작이 아니다(닫기 버튼이 따로 있다). semantics에
          // 넣으면 스크롤 액션이 붙은 노드 하나로 본문의 글과 입력창이 합쳐진다.
          excludeFromSemantics: true,
          onVerticalDragUpdate: widget.enabled
              ? (d) => _dragBy(d.delta.dy)
              : null,
          onVerticalDragEnd: widget.enabled
              ? (d) => _finish(d.primaryVelocity ?? 0)
              : null,
          onVerticalDragCancel: widget.enabled ? _reset : null,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: ScrollConfiguration(
              behavior: widget.enabled
                  ? ScrollConfiguration.of(context).copyWith(
                      // memoaid처럼 본문이 손가락을 따라 내려온다.
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      overscroll: false,
                    )
                  : ScrollConfiguration.of(context),
              child: AnimatedBuilder(
                animation: _offset,
                builder: (context, child) {
                  final distance = _offset.value;
                  final threshold = widget.threshold;
                  final progress = threshold == 0
                      ? (distance > 0 ? 1.0 : 0.0)
                      : (distance / threshold).clamp(0.0, 1.0);
                  final translation = !_fromHandle
                      ? 0.0
                      : _dismissing || distance <= threshold
                      ? distance
                      : threshold + (distance - threshold) * 0.4;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Transform.translate(
                        offset: Offset(0, translation),
                        child: child!,
                      ),
                      if (!_fromHandle && !_dismissing && distance > 0)
                        Positioned(
                          top: widget.indicatorInside ? null : translation - 58,
                          bottom: widget.indicatorInside
                              ? widget.indicatorBottom ??
                                    24 +
                                        MediaQuery.viewInsetsOf(
                                          context,
                                        ).bottom +
                                        MediaQuery.viewPaddingOf(context).bottom
                              : null,
                          left: 0,
                          right: 0,
                          child: IgnorePointer(
                            child: Center(
                              child: OloidSheetPullIndicator(
                                progress: progress,
                                icon: widget.indicatorIcon,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 드래그 거리에 따라 원호가 차오르고, 놓으면 닫힐 때 원이 채워진다.
class OloidSheetPullIndicator extends StatelessWidget {
  const OloidSheetPullIndicator({
    super.key,
    required this.progress,
    this.icon = FontAwesomeIcons.chevronDown,
  });

  final double progress;
  final FaIconData icon;

  @override
  Widget build(BuildContext context) {
    final ready = progress >= 1;
    return Semantics(
      label: ready ? '놓아서 닫기' : '당겨서 닫기',
      child: OloidPullDownDismissIndicator(progress: progress, icon: icon),
    );
  }
}
