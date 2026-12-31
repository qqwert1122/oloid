import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/services.dart';

import '../tokens/colors.dart';
import '../tokens/typography.dart';
import 'glass_scope.dart';

/// 하단 탭 바의 탭 하나.
///
/// iOS에서는 [sfSymbol]/[sfSymbolSelected]로 네이티브 아이콘을 그리고,
/// 다른 플랫폼에서는 [icon]/[selectedIcon]을 쓴다.
class OloidGlassTab {
  const OloidGlassTab({
    required this.label,
    required this.sfSymbol,
    required this.sfSymbolSelected,
    this.sfSymbolFallback = 'circle',
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final String sfSymbol;
  final String sfSymbolSelected;

  /// 구버전 iOS에 [sfSymbol]이 없을 때 쓰는 심볼.
  final String sfSymbolFallback;
  final FaIconData icon;
  final FaIconData selectedIcon;
}

/// 탭 묶음 캡슐과 따로 떨어진 (+) 버튼으로 된 플로팅 하단 바.
///
/// iOS에서는 네이티브 SwiftUI Liquid Glass를
/// 플랫폼 뷰로 띄운다. 본문이 바 뒤로 비치도록 `Scaffold(extendBody: true)`의
/// `bottomNavigationBar`에 넣어 쓴다.
class OloidGlassTabBar extends StatefulWidget {
  const OloidGlassTabBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onTabSelected,
    this.onAddPressed,
    this.tint,
    this.addLabel = '기록 추가',
  });

  final List<OloidGlassTab> items;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  /// 주면 오른쪽에 원형 추가 버튼을 따로 띄운다.
  final VoidCallback? onAddPressed;

  /// 선택한 탭과 추가 버튼의 색. 기본값은 [OloidColors.primary].
  final Color? tint;
  final String addLabel;

  // ios/oloid/Sources/oloid/OloidGlassTabBar.swift 의 치수와 맞춘다.
  static const double barHeight = 62;
  static const double glassMargin = 10;
  static const double horizontalInset = 20;
  static const String viewType = 'oloid/glass_tab_bar';

  @override
  State<OloidGlassTabBar> createState() => _OloidGlassTabBarState();
}

class _OloidGlassTabBarState extends State<OloidGlassTabBar> {
  MethodChannel? _channel;

  /// 네이티브 뷰가 만들어졌는지. 그 전에는 같은 자리에 Flutter 탭 바를 보인다.
  bool _created = false;

  Color get _tint => widget.tint ?? OloidColors.of(context).primary;

  @override
  void didUpdateWidget(OloidGlassTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _channel?.invokeMethod<void>('setSelectedIndex', widget.selectedIndex);
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  void _onPlatformViewCreated(int id) {
    _channel = MethodChannel('${OloidGlassTabBar.viewType}/$id')
      ..setMethodCallHandler(_handleNativeCall);
    if (mounted) setState(() => _created = true);
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'onTabSelected':
        widget.onTabSelected(call.arguments as int);
      case 'onAddPressed':
        widget.onAddPressed?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    const margin = OloidGlassTabBar.glassMargin;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    // iOS 탭 바처럼 홈 인디케이터 영역 안쪽까지 내려 띄운다.
    final bottomGap = bottomInset > 0 ? math.max(bottomInset - 14, 8.0) : 12.0;

    final bar = SizedBox(
      height: OloidGlassTabBar.barHeight + margin * 2,
      child: OloidGlassBuilder(
        builder: (context, useNative) {
          if (useNative) {
            return OloidGlassHandover(
              created: _created,
              placeholder: _buildFallback(),
              child: _buildNative(),
            );
          }
          // 네이티브 뷰가 사라지면 그 채널로 더 보내지 않는다.
          _channel = null;
          _created = false;
          return _buildFallback();
        },
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        OloidGlassTabBar.horizontalInset - margin,
        0,
        OloidGlassTabBar.horizontalInset - margin,
        bottomGap - margin,
      ),
      child: bar,
    );
  }

  Widget _buildNative() {
    return UiKitView(
      key: ValueKey((
        Theme.of(context).brightness,
        _tint,
        [for (final t in widget.items) t.label].join('\n'),
      )),
      viewType: OloidGlassTabBar.viewType,
      creationParams: {
        'items': [
          for (final item in widget.items)
            {
              'label': item.label,
              'symbol': item.sfSymbol,
              'selectedSymbol': item.sfSymbolSelected,
              'fallbackSymbol': item.sfSymbolFallback,
            },
        ],
        'selectedIndex': widget.selectedIndex,
        'tint': _tint.toARGB32(),
        if (widget.onAddPressed != null) 'addLabel': widget.addLabel,
        'dark': Theme.of(context).brightness == Brightness.dark,
      },
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: _onPlatformViewCreated,
    );
  }

  /// iOS가 아닌 플랫폼용. 같은 배치를 불투명 표면으로 그린다.
  Widget _buildFallback() {
    const height = OloidGlassTabBar.barHeight;

    return Padding(
      padding: const EdgeInsets.all(OloidGlassTabBar.glassMargin),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: OloidColors.of(context).background,
              shape: const StadiumBorder(),
              elevation: 6,
              shadowColor: Colors.black26,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    for (var i = 0; i < widget.items.length; i++)
                      Expanded(child: _buildFallbackItem(i)),
                  ],
                ),
              ),
            ),
          ),
          if (widget.onAddPressed != null) ...[
            const SizedBox(width: 12),
            Semantics(
              button: true,
              label: widget.addLabel,
              child: Material(
                color: _tint,
                shape: const CircleBorder(),
                elevation: 6,
                shadowColor: Colors.black26,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: widget.onAddPressed,
                  child: SizedBox(
                    width: height,
                    height: height,
                    // FaIcon은 스스로 가운데에 놓이지 않는다.
                    child: const Center(
                      child: FaIcon(
                        FontAwesomeIcons.plus,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFallbackItem(int index) {
    final item = widget.items[index];
    final selected = index == widget.selectedIndex;
    final color = selected ? _tint : Theme.of(context).colorScheme.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onTabSelected(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: selected
                ? Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.08)
                : Colors.transparent,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FaIcon(
                selected ? item.selectedIcon : item.icon,
                size: 22,
                color: color,
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                style: // 탭 바 라벨만 Oloid caption보다 작게 쓴다(iOS 탭 바 10pt).
                OloidTypography.captionStrong.copyWith(
                  fontSize: 10,
                  height: 1,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
