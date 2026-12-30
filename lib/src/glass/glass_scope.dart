import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 바텀시트가 떠 있는 동안 네이티브 유리(platform view)를 끄는 기준.
///
/// iOS에서는 platform view보다 나중에 그려지는 Flutter 콘텐츠가 clip 안에 있으면
/// 흰 면으로 가려질 수 있다. 시트 안의 버튼이나 시트 뒤 화면의 버튼·탭 바가 모두
/// 해당하므로, 시트와 그 시트가 덮은 화면은 유리를 Flutter로 그린다.
/// 유리를 맨 나중에 그리는 시트만 [OloidGlassSheet]로 감싸 네이티브를 쓴다.
///
/// `main`에서 [ensureInitialized]를 부르고 `MaterialApp.navigatorObservers`에
/// [observer]를 넣어야 동작한다.
class OloidGlass {
  OloidGlass._();

  static final NavigatorObserver observer = _SheetObserver();

  /// 화면에 남아 있는 route들. 아래에서 위 순서이고, 닫히는 시트는 애니메이션이
  /// 끝날 때까지 남긴다.
  static final ValueNotifier<List<Route<dynamic>>> _routes = ValueNotifier(
    const [],
  );

  static bool _supported = false;

  /// 이 기기의 시스템이 Liquid Glass를 그릴 수 있는지(iOS 26 이상).
  static bool get supported => _supported;

  @visibleForTesting
  static set supported(bool value) => _supported = value;

  /// `runApp` 전에 한 번 부른다. 부르지 않으면 유리 대신 불투명한 면을 그린다.
  static Future<void> ensureInitialized() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      _supported =
          await const MethodChannel(
            'oloid/glass',
          ).invokeMethod<bool>('isSupported') ??
          false;
    } on PlatformException {
      _supported = false;
    } on MissingPluginException {
      _supported = false;
    }
  }

  static bool _isSheet(Route<dynamic>? route) =>
      route is ModalBottomSheetRoute || route is CupertinoModalPopupRoute;

  /// [route]에 네이티브 유리를 그려도 되는지. 위에 시트가 있으면 안 되고, 시트
  /// 자신은 [sheetAllowed]일 때만 된다.
  static bool _allows(Route<dynamic>? route, {required bool sheetAllowed}) {
    if (!_supported || (_isSheet(route) && !sheetAllowed)) return false;
    final routes = _routes.value;
    final index = route == null ? -1 : routes.indexOf(route);
    return !routes.skip(index + 1).any(_isSheet);
  }
}

/// 네이티브 유리를 써도 되는지를 [builder]에 알려 주고, 바뀌면 다시 그린다.
class OloidGlassBuilder extends StatelessWidget {
  const OloidGlassBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, bool useNative) builder;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    final covered = OloidGlassCover._of(context);
    final sheetAllowed = OloidGlassSheet._of(context);
    return ValueListenableBuilder(
      valueListenable: OloidGlass._routes,
      builder: (context, _, _) => builder(
        context,
        !covered && OloidGlass._allows(route, sheetAllowed: sheetAllowed),
      ),
    );
  }
}

/// 이 안의 유리는 바텀시트에서도 네이티브로 그린다.
///
/// 유리 컨트롤을 시트의 다른 콘텐츠보다 나중에 그리는 시트에만 쓴다. 위에 다른 시트가 뜨면 이 안의
/// 유리도 Flutter로 바뀐다.
class OloidGlassSheet extends InheritedWidget {
  const OloidGlassSheet({super.key, required super.child});

  static bool _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OloidGlassSheet>() != null;

  @override
  bool updateShouldNotify(OloidGlassSheet oldWidget) => false;
}

/// 화면에 붙어 있는 시트(캘린더)처럼 route로 열리지 않는 시트용.
///
/// [covered]인 동안 [child] 안의 유리를 Flutter로 그린다. 겹쳐 쓰면 하나라도
/// 덮은 동안 덮인다. 풀릴 때는 시트가 내려가는
/// 애니메이션이 끝난 뒤에 네이티브로 돌아가도록 조금 늦춘다.
class OloidGlassCover extends StatefulWidget {
  const OloidGlassCover({
    super.key,
    required this.covered,
    required this.child,
  });

  final bool covered;
  final Widget child;

  static const releaseDelay = Duration(milliseconds: 300);

  static bool _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_CoverData>()?.covered ??
      false;

  @override
  State<OloidGlassCover> createState() => _OloidGlassCoverState();
}

class _OloidGlassCoverState extends State<OloidGlassCover> {
  late bool _covered = widget.covered;
  Timer? _release;

  @override
  void didUpdateWidget(OloidGlassCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.covered) {
      _release?.cancel();
      _release = null;
      _covered = true;
    } else if (_covered) {
      _release ??= Timer(OloidGlassCover.releaseDelay, () {
        _release = null;
        setState(() => _covered = false);
      });
    }
  }

  @override
  void dispose() {
    _release?.cancel();
    super.dispose();
  }

  // 바깥에서 이미 덮었으면 안쪽이 풀지 못한다.
  @override
  Widget build(BuildContext context) => _CoverData(
    covered: _covered || OloidGlassCover._of(context),
    child: widget.child,
  );
}

class _CoverData extends InheritedWidget {
  const _CoverData({required this.covered, required super.child});

  final bool covered;

  @override
  bool updateShouldNotify(_CoverData oldWidget) => covered != oldWidget.covered;
}

/// 네이티브 유리가 화면에 뜰 때까지 그 자리에 Flutter 유리를 남겨 둔다.
///
/// platform view는 만들어져 그려지기까지 몇 프레임이 걸린다. 그동안 자리가 비어
/// 버튼이 사라졌다 나타나 보이므로, [created]가 된 뒤 조금 있다가 [placeholder]를
/// 걷는다. [placeholder]는 보이기만 하고 누를 수 없다.
class OloidGlassHandover extends StatefulWidget {
  const OloidGlassHandover({
    super.key,
    required this.created,
    required this.placeholder,
    required this.child,
  });

  /// platform view가 만들어졌는지.
  final bool created;
  final Widget placeholder;
  final Widget child;

  /// 만들어진 뷰가 첫 그림을 올릴 때까지 기다리는 시간.
  static const settle = Duration(milliseconds: 150);

  @override
  State<OloidGlassHandover> createState() => _OloidGlassHandoverState();
}

class _OloidGlassHandoverState extends State<OloidGlassHandover> {
  late bool _handedOver = widget.created;
  Timer? _settle;

  @override
  void didUpdateWidget(OloidGlassHandover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.created) {
      _settle?.cancel();
      _settle = null;
      _handedOver = false;
    } else if (!_handedOver) {
      _settle ??= Timer(OloidGlassHandover.settle, () {
        _settle = null;
        setState(() => _handedOver = true);
      });
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        // 걷은 뒤에도 자리를 남겨 네이티브 뷰가 다시 만들어지지 않게 한다.
        if (_handedOver)
          const SizedBox.shrink()
        else
          IgnorePointer(child: ExcludeSemantics(child: widget.placeholder)),
        widget.child,
      ],
    );
  }
}

class _SheetObserver extends NavigatorObserver {
  void _add(Route<dynamic> route) =>
      OloidGlass._routes.value = [...OloidGlass._routes.value, route];

  void _remove(Route<dynamic> route) => OloidGlass._routes.value = [
    for (final r in OloidGlass._routes.value)
      if (r != route) r,
  ];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _add(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is TransitionRoute) {
      route.completed.then((_) => _remove(route));
    } else {
      _remove(route);
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _remove(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    OloidGlass._routes.value = [
      for (final r in OloidGlass._routes.value)
        if (r != oldRoute) r else if (newRoute != null) newRoute,
    ];
  }
}
