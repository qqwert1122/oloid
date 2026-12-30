import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show PlatformViewHitTestBehavior;
import 'package:flutter/services.dart';

import '../tokens/colors.dart';
import '../tokens/tokens.dart';
import 'glass_scope.dart';

/// 화면 위에 떠 있는 도구의 바탕이 되는 유리 면.
///
/// 시스템의 `UIGlassEffect`를 쓰는 네이티브 뷰를 [child] 아래에 깔고 굴절·빛·그림자를
/// 모두 시스템에 맡긴다. 유리를 쓸 수 없는 곳(iOS 25 이하, 다른 플랫폼, 시트에 덮인
/// 화면)에서는 흐림으로 흉내 내지 않고 비치지 않는 면을 쓴다.
class OloidGlassSurface extends StatefulWidget {
  const OloidGlassSurface({
    super.key,
    required this.radius,
    required this.child,
    this.onPressed,
    this.semanticLabel,
    this.tint,
  });

  static const String viewType = 'oloid/glass_surface';

  /// 그림자와, 누를 때 부풀어 오르는 유리가 잘리지 않게 둘레에 더 두는 폭.
  static const double outset = 16;

  final double radius;
  final Widget child;

  /// 주면 유리 전체가 버튼이 되고, 누르는 동안 유리가 손가락에 반응한다.
  /// 주지 않으면 바탕으로만 쓰이고 터치는 [child]가 받는다.
  final VoidCallback? onPressed;

  /// 버튼일 때 화면 읽기에 쓸 이름.
  final String? semanticLabel;

  /// 유리에 섞는 색. 비우면 맑은 유리.
  final Color? tint;

  @override
  State<OloidGlassSurface> createState() => _OloidGlassSurfaceState();
}

class _OloidGlassSurfaceState extends State<OloidGlassSurface> {
  MethodChannel? _channel;
  bool _created = false;

  bool get _isButton => widget.onPressed != null;

  void _onCreated(int id) {
    _channel = MethodChannel('${OloidGlassSurface.viewType}/$id')
      ..setMethodCallHandler((call) async {
        if (mounted && call.method == 'tap') widget.onPressed?.call();
      });
    if (mounted) setState(() => _created = true);
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => OloidGlassBuilder(
    builder: (context, useNative) {
      if (useNative) return _buildGlass(context);
      _created = false;
      return _buildSolid(context);
    },
  );

  Widget _buildGlass(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final glass = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          left: -OloidGlassSurface.outset,
          top: -OloidGlassSurface.outset,
          right: -OloidGlassSurface.outset,
          bottom: -OloidGlassSurface.outset,
          child: ExcludeSemantics(
            child: OloidGlassHandover(
              created: _created,
              placeholder: Padding(
                padding: const EdgeInsets.all(OloidGlassSurface.outset),
                child: _solidFace(context),
              ),
              child: UiKitView(
                // 버튼인지와 모서리는 뷰를 만들 때 정해진다.
                key: ValueKey((_isButton, widget.radius, dark, widget.tint)),
                viewType: OloidGlassSurface.viewType,
                hitTestBehavior: _isButton
                    ? PlatformViewHitTestBehavior.opaque
                    : PlatformViewHitTestBehavior.transparent,
                gestureRecognizers: _isButton
                    ? const {
                        Factory<OneSequenceGestureRecognizer>(
                          EagerGestureRecognizer.new,
                        ),
                      }
                    : null,
                creationParams: {
                  'radius': widget.radius,
                  'outset': OloidGlassSurface.outset,
                  'interactive': _isButton,
                  'dark': dark,
                  'tint': widget.tint?.toARGB32(),
                },
                creationParamsCodec: const StandardMessageCodec(),
                onPlatformViewCreated: _onCreated,
              ),
            ),
          ),
        ),
        // 버튼의 터치는 네이티브 유리가 받는다. 그래야 유리가 반응한다.
        IgnorePointer(ignoring: _isButton, child: widget.child),
      ],
    );
    if (!_isButton) return glass;
    return Semantics(
      container: true,
      button: true,
      label: widget.semanticLabel,
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: glass,
    );
  }

  Widget _buildSolid(BuildContext context) {
    final surface = _solidFace(context, child: widget.child);
    if (!_isButton) return surface;
    return Semantics(
      container: true,
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        child: surface,
      ),
    );
  }

  /// 유리를 쓸 수 없거나 네이티브 뷰가 아직 없을 때의 불투명한 면.
  Widget _solidFace(BuildContext context, {Widget? child}) {
    final c = OloidColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: widget.tint == null
            ? c.background
            : Color.alphaBlend(widget.tint!, c.background),
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(
          color: c.textSecondary.withValues(alpha: _isButton ? 0.2 : 0.6),
          width: 0.5,
        ),
        boxShadow: OloidShadows.floating(c),
      ),
      child: child,
    );
  }
}
