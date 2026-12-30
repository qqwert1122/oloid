import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../tokens/colors.dart';
import '../tokens/typography.dart';
import 'glass_scope.dart';

/// 세그먼트 하나. iOS에서는 [sfSymbol]을, 다른 플랫폼에서는 [icon]을 그린다.
class OloidGlassSegment {
  const OloidGlassSegment({required this.label, this.sfSymbol, this.icon});

  final String label;
  final String? sfSymbol;
  final FaIconData? icon;
}

/// 캡슐 모양 세그먼트 컨트롤.
///
/// iOS에서는 네이티브 Liquid Glass를
/// 플랫폼 뷰로 띄우고, 다른 플랫폼에서는 같은 배치를 불투명 표면으로 그린다.
class OloidGlassSegmentedControl extends StatefulWidget {
  const OloidGlassSegmentedControl({
    super.key,
    required this.segments,
    required this.selectedIndex,
    required this.onChanged,
    this.tint,
    this.background,
    this.selectedLabelColor,
    this.height = 44,
    this.fontSize = 15,
  });

  final List<OloidGlassSegment> segments;

  /// null이면 아무것도 선택하지 않은 상태로, 선택 표시를 숨긴다.
  final int? selectedIndex;
  final ValueChanged<int> onChanged;

  /// 선택 표시 색. 기본값은 [OloidColors.primary].
  final Color? tint;

  /// 선택한 칸의 글자색. 기본값은 흰색. [tint]가 밝을 때 어두운 색을 준다.
  final Color? selectedLabelColor;

  /// 유리 바탕에 얹는 색. null이면 맑은 유리 그대로 둔다.
  final Color? background;
  final double height;
  final double fontSize;

  // 누를 때 유리가 살짝 커지는 만큼 플랫폼 뷰를 컨트롤보다 크게 띄운다.
  static const double _glassMargin = 4;
  static const String viewType = 'oloid/glass_segmented';

  @override
  State<OloidGlassSegmentedControl> createState() =>
      _OloidGlassSegmentedControlState();
}

class _OloidGlassSegmentedControlState
    extends State<OloidGlassSegmentedControl> {
  MethodChannel? _channel;

  /// 네이티브 뷰가 만들어졌는지. 그 전에는 같은 자리에 Flutter 유리를 보인다.
  bool _created = false;

  Color get _tint => widget.tint ?? OloidColors.of(context).primary;

  @override
  void didUpdateWidget(OloidGlassSegmentedControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _channel?.invokeMethod<void>(
        'setSelectedIndex',
        widget.selectedIndex ?? -1,
      );
    }
    if (oldWidget.tint != widget.tint) {
      _channel?.invokeMethod<void>('setTint', _tint.toARGB32());
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  void _select(int index) {
    if (index == widget.selectedIndex) return;
    HapticFeedback.lightImpact();
    widget.onChanged(index);
  }

  void _onPlatformViewCreated(int id) {
    _channel = MethodChannel('${OloidGlassSegmentedControl.viewType}/$id')
      ..setMethodCallHandler((call) async {
        if (call.method == 'onSelected') _select(call.arguments as int);
      });
    if (mounted) setState(() => _created = true);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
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
  }

  Widget _buildNative() {
    const margin = OloidGlassSegmentedControl._glassMargin;
    return LayoutBuilder(
      builder: (context, constraints) {
        return OverflowBox(
          minWidth: constraints.maxWidth + margin * 2,
          maxWidth: constraints.maxWidth + margin * 2,
          minHeight: widget.height + margin * 2,
          maxHeight: widget.height + margin * 2,
          child: UiKitView(
            key: ValueKey((
              Theme.of(context).brightness,
              [for (final s in widget.segments) s.label].join('\n'),
            )),
            viewType: OloidGlassSegmentedControl.viewType,
            creationParams: {
              'dark': Theme.of(context).brightness == Brightness.dark,
              'items': [
                for (final segment in widget.segments)
                  {'label': segment.label, 'symbol': segment.sfSymbol},
              ],
              'selectedIndex': widget.selectedIndex ?? -1,
              'tint': _tint.toARGB32(),
              if (widget.background != null)
                'background': widget.background!.toARGB32(),
              if (widget.selectedLabelColor != null)
                'selectedLabelColor': widget.selectedLabelColor!.toARGB32(),
              'height': widget.height,
              'margin': margin,
              'fontSize': widget.fontSize,
            },
            creationParamsCodec: const StandardMessageCodec(),
            onPlatformViewCreated: _onPlatformViewCreated,
          ),
        );
      },
    );
  }

  Widget _buildFallback() {
    final c = OloidColors.of(context);
    final count = widget.segments.length;
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: widget.background ?? c.backgroundSecondary,
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slot = constraints.maxWidth / count;
            return Stack(
              children: [
                if (widget.selectedIndex != null)
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    left: slot * widget.selectedIndex!,
                    top: 0,
                    bottom: 0,
                    width: slot,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: const StadiumBorder(),
                        color: _tint,
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < count; i++)
                        Expanded(child: _buildFallbackSegment(i)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFallbackSegment(int index) {
    final c = OloidColors.of(context);
    final segment = widget.segments[index];
    final selected = index == widget.selectedIndex;
    final color = selected
        ? widget.selectedLabelColor ?? c.onPrimary
        : widget.selectedIndex == null
        ? c.textPrimary
        : c.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: segment.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(index),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 5,
          children: [
            if (segment.icon != null)
              FaIcon(segment.icon, size: 14, color: color),
            Text(
              segment.label,
              style: OloidTypography.button.copyWith(
                fontSize: widget.fontSize,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
