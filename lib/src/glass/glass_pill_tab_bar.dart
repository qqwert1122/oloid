import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../tokens/colors.dart';
import '../tokens/tokens.dart';
import 'glass_scope.dart';

/// [OloidGlassPillTabBar]의 탭 하나. [label]은 보이지 않고 스크린리더가 읽는다.
class OloidPillTab {
  const OloidPillTab({required this.icon, required this.label});

  final FaIconData icon;
  final String label;
}

/// memoaid의 하단 바. 배경 없이 아이콘만 가운데 모아 두고, 선택한 탭 뒤에만 회색
/// 알약을 둔다.
///
/// iOS 26 이상에서는 알약이 옮겨 갈 때 시스템 유리로 커졌다 작아진다. 그 밖에서는
/// 같은 모양의 알약이 미끄러져 간다. `Scaffold(extendBody: true)`의
/// `bottomNavigationBar`에 넣고, 본문 `Stack`의 맨 위에 [OloidBottomFade]를 깔아 바
/// 뒤의 본문을 흐려지게 한다.
class OloidGlassPillTabBar extends StatelessWidget {
  const OloidGlassPillTabBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onTabSelected,
    this.visible = true,
  });

  final List<OloidPillTab> items;
  final int selectedIndex;

  /// 이미 선택된 탭을 다시 눌러도 부른다. 맨 위로 스크롤할 때 쓴다.
  final ValueChanged<int> onTabSelected;

  /// 끄면 화면 아래로 내려간다. 아래로 스크롤하는 동안 숨길 때 쓴다.
  final bool visible;

  /// 기기 하단 안전 영역을 뺀 높이.
  static const double barHeight = 56;

  /// 탭 하나의 최대 폭. 좁은 화면에서는 폭을 똑같이 나눈다.
  static const double itemWidth = 82;
  static const Size pillSize = Size(64, 40);
  static const double iconSize = 20;
  static const String viewType = 'oloid/glass_pill_tab_bar';

  /// `Scaffold`가 본문에서 지우는 기기의 하단 안전 영역. 키보드가 가리면 0이다.
  static double _safeAreaBottom(BuildContext context) {
    final view = View.of(context);
    return view.padding.bottom / view.devicePixelRatio;
  }

  @override
  Widget build(BuildContext context) {
    final height = barHeight + MediaQuery.viewPaddingOf(context).bottom;
    return OloidGlassBuilder(
      builder: (context, useNative) => AnimatedContainer(
        duration: OloidMotion.fast,
        curve: OloidMotion.enter,
        height: visible ? height : 0,
        decoration: const BoxDecoration(),
        // 시스템 유리는 잘리거나 투명해지면 깨져 보인다. 위쪽에 맞춘 바가 통째로
        // 화면 아래로 내려가므로 자르거나 흐리게 하지 않아도 된다.
        clipBehavior: useNative ? Clip.none : Clip.hardEdge,
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: height,
          maxHeight: height,
          child: ExcludeSemantics(
            excluding: !visible,
            child: useNative
                ? _NativePillTabBar(bar: this)
                : _FlutterPillTabBar(bar: this),
          ),
        ),
      ),
    );
  }
}

class _NativePillTabBar extends StatefulWidget {
  const _NativePillTabBar({required this.bar});

  final OloidGlassPillTabBar bar;

  @override
  State<_NativePillTabBar> createState() => _NativePillTabBarState();
}

class _NativePillTabBarState extends State<_NativePillTabBar> {
  MethodChannel? _channel;
  Map<String, Object> _sent = const {};

  OloidGlassPillTabBar get _bar => widget.bar;

  Map<String, Object> _state(BuildContext context) {
    final c = OloidColors.of(context);
    return {
      'selectedIndex': _bar.selectedIndex,
      'labels': [for (final item in _bar.items) item.label],
      'isDark': Theme.of(context).brightness == Brightness.dark,
      'tint': c.textPrimary.toARGB32(),
      'pill': c.backgroundSecondary.toARGB32(),
    };
  }

  void _onCreated(int id) {
    _channel = MethodChannel('${OloidGlassPillTabBar.viewType}/$id')
      ..setMethodCallHandler((call) async {
        if (!mounted || call.method != 'select') return;
        final index = call.arguments as int;
        // 알약은 이미 이 탭으로 옮겨 갔다.
        _sent = {..._sent, 'selectedIndex': index};
        _bar.onTabSelected(index);
        _sync();
      });
    setState(() {});
  }

  /// 네이티브 쪽과 달라진 것이 있을 때만 보낸다. 탭을 누른 직후에는 부모가 다음
  /// 프레임에 선택을 바꾸므로 그 뒤에 맞춘다.
  void _sync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final channel = _channel;
      if (!mounted || channel == null) return;
      final state = _state(context);
      if (jsonEncode(state) == jsonEncode(_sent)) return;
      _sent = state;
      unawaited(channel.invokeMethod<void>('update', state));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  /// 네이티브가 앱 번들에서 읽을 글꼴 파일. 아이콘이 든 바로 그 파일이어야
  /// 릴리스 빌드에서 쓰는 글자만 남긴 뒤에도 아이콘이 보인다.
  static String _fontAsset(FaIconData icon) => switch (icon.fontFamily) {
    final f? when f.contains('Brands') =>
      'lib/fonts/Font-Awesome-7-Brands-Regular-400.otf',
    final f? when f.contains('Regular') =>
      'lib/fonts/Font-Awesome-7-Free-Regular-400.otf',
    _ => 'lib/fonts/Font-Awesome-7-Free-Solid-900.otf',
  };

  @override
  Widget build(BuildContext context) {
    // 만들 때 넘긴 값은 다시 반영되지 않으므로 바뀐 값은 채널로 보낸다.
    if (_channel != null) _sync();
    return OloidGlassHandover(
      created: _channel != null,
      placeholder: _FlutterPillTabBar(bar: _bar),
      child: UiKitView(
        key: ValueKey([for (final i in _bar.items) i.icon.codePoint].join(',')),
        viewType: OloidGlassPillTabBar.viewType,
        gestureRecognizers: const {
          Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
        },
        creationParams: {
          ..._state(context),
          'icons': [
            for (final item in _bar.items)
              {
                'codePoint': item.icon.codePoint,
                'fontAsset': _fontAsset(item.icon),
                'fontPackage': 'font_awesome_flutter',
              },
          ],
          'iconSize': OloidGlassPillTabBar.iconSize,
          'barHeight': OloidGlassPillTabBar.barHeight,
          'itemWidth': OloidGlassPillTabBar.itemWidth,
        },
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: _onCreated,
      ),
    );
  }
}

class _FlutterPillTabBar extends StatelessWidget {
  const _FlutterPillTabBar({required this.bar});

  final OloidGlassPillTabBar bar;

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    final count = bar.items.length;
    const pill = OloidGlassPillTabBar.pillSize;
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: OloidGlassPillTabBar.itemWidth * count,
        height: OloidGlassPillTabBar.barHeight,
        child: Stack(
          children: [
            AnimatedAlign(
              duration: OloidMotion.fast,
              curve: OloidMotion.enter,
              alignment: Alignment(
                count < 2 ? 0 : 2 * bar.selectedIndex / (count - 1) - 1,
                0,
              ),
              child: FractionallySizedBox(
                widthFactor: 1 / count,
                child: Center(
                  child: Container(
                    width: pill.width,
                    height: pill.height,
                    decoration: BoxDecoration(
                      color: c.backgroundSecondary,
                      borderRadius: BorderRadius.circular(pill.height / 2),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final (index, item) in bar.items.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: index == bar.selectedIndex,
                      label: item.label,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => bar.onTabSelected(index),
                        child: SizedBox(
                          height: OloidGlassPillTabBar.barHeight,
                          child: Center(
                            child: FaIcon(
                              item.icon,
                              size: OloidGlassPillTabBar.iconSize,
                              color: c.textPrimary.withValues(
                                alpha: index == bar.selectedIndex ? 1 : 0.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 하단 바 위에 떠 있는 입력창의 자리. 본문 `Stack`에서 아래쪽에 맞춰 둔다.
///
/// 바가 숨으면 홈 인디케이터 위에서, 키보드가 올라오면 키보드 바로 위에서 멈춘다.
class OloidAboveBottomBar extends StatefulWidget {
  const OloidAboveBottomBar({super.key, this.gap = 8, required this.child});

  /// 바·홈 인디케이터·키보드와 띄울 거리.
  final double gap;
  final Widget child;

  @override
  State<OloidAboveBottomBar> createState() => _OloidAboveBottomBarState();
}

class _OloidAboveBottomBarState extends State<OloidAboveBottomBar>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  // 바가 숨은 동안에는 본문의 MediaQuery가 0에서 바뀌지 않아, 키보드가 올라온
  // 것을 직접 들어야 한다.
  @override
  void didChangeMetrics() => setState(() {});

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      bottom:
          widget.gap +
          math.max(
            MediaQuery.paddingOf(context).bottom,
            OloidGlassPillTabBar._safeAreaBottom(context),
          ),
    ),
    child: widget.child,
  );
}

/// 하단 바 뒤에서 본문이 스며들듯 사라지게 하는 그라데이션.
///
/// 바보다 [reach] 위에서 투명하게 시작해 아이콘이 시작되기 전에 불투명해진다. 떠
/// 있는 입력창까지 흐려지지 않게, 바가 아니라 본문 `Stack`에서 본문 위·입력창 아래에
/// 둔다. 바가 숨으면 함께 사라진다.
class OloidBottomFade extends StatelessWidget {
  const OloidBottomFade({super.key, this.color});

  /// 비우면 화면 배경색. 배경을 따로 칠한 화면은 그 색을 준다.
  final Color? color;

  static const double reach = 120;

  /// 바 위 끝에서 잰 거리. 여기서부터 완전히 불투명하다.
  static const double solidAt = 12;
  static const int _steps = 10;

  @override
  Widget build(BuildContext context) {
    // `extendBody: true`라 하단 여백에 지금 보이는 바의 높이가 들어 있다.
    final inset = MediaQuery.paddingOf(context).bottom;
    final safeArea = OloidGlassPillTabBar._safeAreaBottom(context);
    final visible = ((inset - safeArea) / OloidGlassPillTabBar.barHeight).clamp(
      0.0,
      1.0,
    );
    if (visible == 0) return const SizedBox.shrink();
    final height = reach + inset;
    final base = color ?? OloidColors.of(context).background;
    return Align(
      alignment: Alignment.bottomCenter,
      child: IgnorePointer(
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              // 직선으로 짙어지면 시작과 끝에 띠가 보여 완만한 곡선을 따른다.
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  for (var i = 0; i <= _steps; i++)
                    base.withValues(
                      alpha: visible * Curves.easeInOut.transform(i / _steps),
                    ),
                ],
                stops: [
                  for (var i = 0; i <= _steps; i++)
                    i / _steps * (reach + solidAt) / height,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
