import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../tokens/colors.dart';
import '../tokens/typography.dart';
import 'glass_scope.dart';

/// 원형 아이콘 버튼. iOS에서는 네이티브 Liquid Glass로,
/// 다른 플랫폼에서는 같은 크기의 원형 표면으로 그린다.
///
/// 상단 헤더 아이콘과 바텀시트 버튼에 쓴다.
class OloidGlassButton extends StatefulWidget {
  const OloidGlassButton({
    super.key,
    required this.sfSymbol,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.sfSymbolFallback = 'circle',
    this.size = 44,
    this.iconSize = 17,
    this.prominent = false,
    this.tint,
    this.iconColor,
    this.glassTint,
    this.haptic = true,
    this.title,
    this.fontSize = 15,
    this.showIcon = true,
  });

  /// 있으면 원 대신 [icon]과 글자를 함께 담은, 폭을 채우는 캡슐로 그린다.
  /// 이때 [size]는 높이다.
  final String? title;
  final double fontSize;

  /// [title]이 있을 때 글자 앞 아이콘을 보일지.
  final bool showIcon;

  /// iOS에서 쓰는 SF Symbol 이름.
  final String sfSymbol;

  /// 구버전 iOS에 [sfSymbol]이 없을 때 쓰는 심볼.
  final String sfSymbolFallback;

  /// iOS가 아닌 플랫폼에서 쓰는 아이콘.
  final FaIconData icon;

  /// null이면 비활성으로 그린다.
  final VoidCallback? onPressed;
  final String semanticLabel;
  final double size;
  final double iconSize;

  /// 주요 동작(확인 등)은 메인 색이 섞인 유리로 강조한다.
  final bool prominent;

  /// [prominent]일 때의 색. 기본값은 [OloidColors.primary].
  final Color? tint;

  /// 아이콘 색. 기본값은 시스템 라벨 색(다크 모드 자동 대응).
  final Color? iconColor;

  /// [prominent]가 아닐 때 유리에 옅게 섞는 색. 뒤가 비치도록 알파를 낮춰 준다.
  final Color? glassTint;
  final bool haptic;

  // ios/oloid/Sources/oloid/OloidGlassButton.swift 의 기본 여백과 맞춘다.
  // 누를 때 유리가 살짝 커지는 만큼 플랫폼 뷰를 버튼보다 크게 띄운다.
  static const double _glassMargin = 4;
  static const String viewType = 'oloid/glass_button';

  @override
  State<OloidGlassButton> createState() => _OloidGlassButtonState();
}

class _OloidGlassButtonState extends State<OloidGlassButton> {
  MethodChannel? _channel;

  /// 네이티브 뷰가 만들어졌는지. 그 전에는 같은 자리에 Flutter 유리를 보인다.
  bool _created = false;

  Map<String, Object?> get _params {
    final c = OloidColors.of(context);
    return {
      'dark': Theme.of(context).brightness == Brightness.dark,
      'symbol': widget.sfSymbol,
      'fallbackSymbol': widget.sfSymbolFallback,
      'label': widget.semanticLabel,
      'diameter': widget.size,
      'iconSize': widget.iconSize,
      'margin': OloidGlassButton._glassMargin,
      'prominent': widget.prominent,
      'enabled': widget.onPressed != null,
      'tint': (widget.tint ?? c.primary).toARGB32(),
      'onTint': c.onPrimary.toARGB32(),
      'iconColor': widget.iconColor?.toARGB32(),
      'glassTint': widget.glassTint?.toARGB32(),
      'title': widget.title,
      'fontSize': widget.fontSize,
      'showIcon': widget.showIcon,
    };
  }

  @override
  void didUpdateWidget(OloidGlassButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.sfSymbol != widget.sfSymbol ||
        oldWidget.prominent != widget.prominent ||
        (oldWidget.onPressed == null) != (widget.onPressed == null) ||
        oldWidget.tint != widget.tint ||
        oldWidget.iconColor != widget.iconColor ||
        oldWidget.glassTint != widget.glassTint ||
        oldWidget.semanticLabel != widget.semanticLabel ||
        oldWidget.title != widget.title ||
        oldWidget.showIcon != widget.showIcon;
    if (changed) _channel?.invokeMethod<void>('update', _params);
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  void _handlePressed() {
    final onPressed = widget.onPressed;
    if (onPressed == null) return;
    if (widget.haptic) HapticFeedback.lightImpact();
    onPressed();
  }

  void _onPlatformViewCreated(int id) {
    _channel = MethodChannel('${OloidGlassButton.viewType}/$id')
      ..setMethodCallHandler((call) async {
        if (call.method == 'onPressed') _handlePressed();
      });
    if (mounted) setState(() => _created = true);
  }

  @override
  Widget build(BuildContext context) {
    final glass = OloidGlassBuilder(
      builder: (context, useNative) {
        if (!useNative) {
          // 네이티브 뷰가 사라지면 그 채널로 더 보내지 않는다.
          _channel = null;
          _created = false;
          return _buildFallback();
        }
        return OloidGlassHandover(
          created: _created,
          placeholder: _buildFallback(),
          child: widget.title == null
              ? _buildNative()
              : LayoutBuilder(
                  builder: (context, constraints) => _buildNative(
                    width:
                        constraints.maxWidth +
                        OloidGlassButton._glassMargin * 2,
                  ),
                ),
        );
      },
    );
    if (widget.title != null) {
      return SizedBox(
        height: widget.size,
        width: double.infinity,
        child: glass,
      );
    }
    return SizedBox.square(dimension: widget.size, child: glass);
  }

  Widget _buildNative({double? width}) {
    final extent = widget.size + OloidGlassButton._glassMargin * 2;
    return OverflowBox(
      minWidth: width ?? extent,
      maxWidth: width ?? extent,
      minHeight: extent,
      maxHeight: extent,
      child: UiKitView(
        key: ValueKey(Theme.of(context).brightness),
        viewType: OloidGlassButton.viewType,
        creationParams: _params,
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: _onPlatformViewCreated,
      ),
    );
  }

  Widget _buildFallback() {
    final c = OloidColors.of(context);
    final enabled = widget.onPressed != null;
    final prominent = widget.prominent && enabled;
    final background = prominent
        ? (widget.tint ?? c.primary)
        : widget.glassTint != null
        ? Color.alphaBlend(widget.glassTint!, c.backgroundSecondary)
        : c.backgroundSecondary;
    final foreground = prominent
        ? c.onPrimary
        : enabled
        ? (widget.iconColor ?? c.textPrimary)
        : c.textSecondary;

    final title = widget.title;
    final ShapeBorder shape = title != null
        ? const StadiumBorder()
        : const CircleBorder();
    return Tooltip(
      message: widget.semanticLabel,
      child: Material(
        color: background,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: enabled ? _handlePressed : null,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                if (title == null || widget.showIcon)
                  FaIcon(
                    widget.icon,
                    size: widget.iconSize + 3,
                    color: foreground,
                  ),
                if (title != null)
                  Text(
                    title,
                    style: OloidTypography.button.copyWith(
                      fontSize: widget.fontSize,
                      color: foreground,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 푸시된 화면의 뒤로 가기 버튼.
class OloidGlassBackButton extends StatelessWidget {
  const OloidGlassBackButton({
    super.key,
    this.onPressed,
    this.iconColor,
    this.semanticLabel,
  });

  /// 기본값은 현재 화면 닫기.
  final VoidCallback? onPressed;
  final Color? iconColor;

  /// 기본값은 Material 로케일의 뒤로 문구.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: OloidGlassButton(
        sfSymbol: 'chevron.left',
        icon: FontAwesomeIcons.chevronLeft,
        semanticLabel:
            semanticLabel ??
            MaterialLocalizations.of(context).backButtonTooltip,
        iconColor: iconColor,
        onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
      ),
    );
  }
}
