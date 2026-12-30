import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/colors.dart';
import '../tokens/tokens.dart';
import '../tokens/typography.dart';
import 'button.dart';
import 'pull_down_dismiss.dart';
import 'sheet_dismissible.dart';

/// sheet 상단 중앙의 drag handle.
class OloidDragHandle extends StatelessWidget {
  const OloidDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return OloidSheetDragRegion(
      child: Center(
        child: Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: OloidColors.of(context).backgroundSecondary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

/// 앱에서 공통 시트 헤더 버튼의 배경을 지정한다.
class OloidSheetHeaderStyle extends InheritedWidget {
  const OloidSheetHeaderStyle({
    super.key,
    required this.background,
    required super.child,
  });

  final Widget Function(Widget button, Color? tint) background;

  @override
  bool updateShouldNotify(OloidSheetHeaderStyle oldWidget) =>
      oldWidget.background != background;
}

/// sheet 상단 바의 원형 버튼(닫기·수정·저장·더보기 등).
///
/// 회색 원 위에 아이콘을 그린다. 일반 액션 아이콘은 라이트에서 검정,
/// 다크에서 textPrimary이고, 선택·완료처럼 의미가 있으면 [iconColor]를 준다.
///
/// [tooltip]은 화면 읽기가 읽는 버튼 이름으로도 쓴다. [onPressed]가 null이면
/// 누를 수 없는 버튼으로 읽힌다.
class OloidSheetButton extends StatelessWidget {
  const OloidSheetButton({
    super.key,
    this.icon,
    this.iconWidget,
    required this.tooltip,
    required this.onPressed,
    this.iconColor,
    this.backgroundColor,
    this.iconSize,
  }) : assert(
         (icon == null) != (iconWidget == null),
         'icon과 iconWidget 중 하나만 준다.',
       );

  static const double size = 42;

  final FaIconData? icon;

  /// FontAwesome에 없는 직접 그린 아이콘. [IconTheme]으로 크기와 색을 받는다.
  final Widget? iconWidget;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? iconColor;

  /// 의미 있는 주 액션에 배경색을 줄 때 사용한다. 기본은 중립 회색이다.
  final Color? backgroundColor;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onPressed != null;
    final color = !enabled
        ? c.textSecondary
        : iconColor ?? (isDark ? c.textPrimary : Colors.black);
    // 화면 읽기에는 이름을 tooltip이 아니라 label로 알린다. iOS는 label·값·힌트·
    // 액션이 모두 없는 노드를 내놓지 않아서, tooltip만 있으면 누를 수 없는 버튼이
    // 사라진다. 둘 다 알리면 이름이 두 번 읽히므로 tooltip은 semantics에서 뺀다.
    // IconButton의 tooltip 인자로는 뺄 수 없어 Tooltip을 직접 두고, 버튼과 한
    // 노드가 되게 묶는다.
    final button = MergeSemantics(
      child: Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        child: IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: size, height: size),
          onPressed: !enabled
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                },
          icon: iconWidget != null
              ? Semantics(
                  label: tooltip,
                  child: IconTheme(
                    data: IconThemeData(
                      size: iconSize ?? OloidIconSize.row + 2,
                      color: color,
                    ),
                    child: iconWidget!,
                  ),
                )
              : FaIcon(
                  icon,
                  size: iconSize ?? OloidIconSize.row + 2,
                  color: color,
                  semanticLabel: tooltip,
                ),
        ),
      ),
    );
    final style = context
        .dependOnInheritedWidgetOfExactType<OloidSheetHeaderStyle>();
    if (style != null &&
        context.findAncestorWidgetOfExactType<OloidSheetTopBar>() != null) {
      return style.background(button, backgroundColor);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? c.backgroundSecondary,
        shape: BoxShape.circle,
      ),
      child: button,
    );
  }
}

/// 상세·편집 sheet의 상단 바. 왼쪽 닫기, 가운데 제목, 오른쪽 액션.
///
/// 제목은 양쪽 버튼 수와 상관없이 sheet 가운데에 둔다.
class OloidSheetTopBar extends StatelessWidget {
  const OloidSheetTopBar({
    super.key,
    this.title,
    this.actions = const [],
    this.showCloseButton = true,
    this.closeTooltip = '닫기',
    this.onClose,
  });

  final String? title;

  /// 오른쪽 버튼들. 보통 [OloidSheetButton]이다.
  final List<Widget> actions;
  final bool showCloseButton;
  final String closeTooltip;

  /// 없으면 sheet를 닫는다(결과 null).
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    final title = this.title;
    return OloidSheetDragRegion(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SizedBox(
          height: OloidSheetButton.size,
          child: BackdropGroup(
            child: NavigationToolbar(
              centerMiddle: true,
              middleSpacing: OloidSpacing.s2,
              leading: showCloseButton
                  ? OloidSheetButton(
                      icon: FontAwesomeIcons.xmark,
                      tooltip: closeTooltip,
                      onPressed:
                          onClose ?? () => Navigator.of(context).maybePop(),
                    )
                  : null,
              middle: title == null
                  ? null
                  : Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: OloidTypography.headline.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
              trailing: actions.isEmpty
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(width: OloidSpacing.s2),
                          actions[i],
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 작성·편집·상세용 기본 bottom sheet를 연다.
///
/// 손잡이 아래에 [OloidSheetTopBar]를 기본으로 그린다: 왼쪽 닫기 버튼,
/// 가운데 [title], 오른쪽 [actions]. 상단 바가 필요 없는 sheet는
/// [showTopBar]를 false로 둔다.
///
/// [heightFactor]를 주면 화면 높이의 그 비율로 고정한다(입력 sheet는 0.7,
/// 큰 상세 sheet는 0.9). [maxHeightFactor]는 내용만큼 자라다 화면 높이의 그
/// 비율에서 멈추게 한다. 키보드가 올라오면 그만큼 위로 밀린다. 기본적으로
/// 아래로 당겨 닫을 수 있으며, 바깥 영역 탭 닫기와 드래그 닫기는 각각
/// [isDismissible], [enableDrag]로 제어한다. 본문을 맨 위까지 스크롤한 뒤
/// 더 당겨도 같은 동작으로 닫힌다.
Future<T?> showOloidBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? title,
  List<Widget> actions = const [],
  bool showTopBar = true,
  String closeTooltip = '닫기',
  double? heightFactor,
  double? maxHeightFactor,
  bool showDragHandle = true,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  return showOloidSheetRoute<T>(
    context: context,
    isScrollControlled: true,
    isDismissible: isDismissible,
    builder: (context) {
      final c = OloidColors.of(context);
      final media = MediaQuery.of(context);
      // 키보드가 올라와도 상단 바가 상태 바와 Dynamic Island에 가리지 않게 한다.
      // 시트 경로는 위쪽 안전 영역을 지우고 넘기므로 화면에서 직접 읽는다.
      final topInset = MediaQueryData.fromView(View.of(context)).padding.top;
      Widget body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDragHandle) const OloidDragHandle(),
          if (showTopBar)
            OloidSheetTopBar(
              title: title,
              actions: actions,
              closeTooltip: closeTooltip,
            ),
          Flexible(child: OloidSheetBodyFollower(child: builder(context))),
        ],
      );
      if (heightFactor != null) {
        body = SizedBox(height: media.size.height * heightFactor, child: body);
      } else if (maxHeightFactor != null) {
        body = ConstrainedBox(
          constraints: BoxConstraints(
            // 아래 안전 영역까지 합쳐 화면의 그 비율을 넘지 않게 한다.
            maxHeight:
                media.size.height * maxHeightFactor - media.padding.bottom,
          ),
          child: body,
        );
      }
      return OloidPullDownDismissSheetBody(
        enabled: enableDrag,
        child: Container(
          constraints: BoxConstraints(maxHeight: media.size.height - topInset),
          decoration: BoxDecoration(
            color: c.background,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(OloidRadius.sheet),
            ),
            border: Border.all(color: c.backgroundSecondary, width: 0.5),
          ),
          // 키보드의 둥근 모서리 뒤까지 시트 배경을 이어 그린다.
          child: Padding(
            padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
            child: SafeArea(top: false, child: body),
          ),
        ),
      );
    },
  );
}

/// 떠 있는 카드형(dialog형) sheet의 외곽. 확인·정보 sheet가 이 위에 올라간다.
class OloidDialogSheet extends StatelessWidget {
  const OloidDialogSheet({
    super.key,
    required this.child,
    this.enableDrag = true,
  });

  final Widget child;
  final bool enableDrag;

  @override
  Widget build(BuildContext context) {
    return OloidPullDownDismissSheetBody(
      enabled: enableDrag,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
          child: Container(
            decoration: BoxDecoration(
              color: OloidColors.of(context).background,
              borderRadius: BorderRadius.circular(OloidRadius.dialog),
              boxShadow: OloidShadows.dialog,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const OloidDragHandle(),
                OloidSheetBodyFollower(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 삭제·수정처럼 중요한 액션 전에 확인을 받는 sheet.
///
/// 확인을 누르면 true, 취소를 누르면 false, 바깥을 누르거나 아래로 당겨 닫으면 null.
class OloidConfirmSheet extends StatelessWidget {
  const OloidConfirmSheet({
    super.key,
    required this.title,
    this.content,
    this.bullets,
    required this.confirmText,
    this.cancelText = '취소',
    this.destructive = false,
    this.confirmColor,
    this.enableDrag = true,
  });

  final String title;

  /// 한 문단 본문. [bullets]가 있으면 대신 목록을 그린다.
  final String? content;
  final List<String>? bullets;
  final String confirmText;
  final String cancelText;
  final bool destructive;
  final Color? confirmColor;
  final bool enableDrag;

  static Future<bool?> show(
    BuildContext context, {
    required String title,
    String? content,
    List<String>? bullets,
    required String confirmText,
    String cancelText = '취소',
    bool destructive = false,
    Color? confirmColor,

    /// false면 바깥 영역을 눌러도 닫히지 않는다.
    bool isDismissible = true,

    /// false면 아래로 당겨 닫을 수 없다.
    bool enableDrag = true,
  }) {
    return showOloidSheetRoute<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      builder: (_) => OloidConfirmSheet(
        enableDrag: enableDrag,
        title: title,
        content: content,
        bullets: bullets,
        confirmText: confirmText,
        cancelText: cancelText,
        destructive: destructive,
        confirmColor: confirmColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OloidDialogSheet(
      enableDrag: enableDrag,
      child: _SheetBody(
        title: title,
        content: content,
        bullets: bullets,
        actions: Row(
          children: [
            Expanded(
              child: OloidButton(
                label: cancelText,
                variant: OloidButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OloidButton(
                label: confirmText,
                variant: destructive
                    ? OloidButtonVariant.destructive
                    : OloidButtonVariant.primary,
                color: confirmColor,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 안내만 하고 확인 버튼 하나로 닫는 sheet.
class OloidInfoSheet extends StatelessWidget {
  const OloidInfoSheet({
    super.key,
    required this.title,
    this.content,
    this.bullets,
    this.buttonText = '확인',
    this.enableDrag = true,
  }) : assert(content != null || bullets != null);

  final String title;
  final String? content;
  final List<String>? bullets;
  final String buttonText;
  final bool enableDrag;

  static Future<void> show(
    BuildContext context, {
    required String title,
    String? content,
    List<String>? bullets,
    String buttonText = '확인',

    /// false면 바깥 영역을 눌러도 닫히지 않는다.
    bool isDismissible = true,

    /// false면 아래로 당겨 닫을 수 없다.
    bool enableDrag = true,
  }) {
    return showOloidSheetRoute<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      builder: (_) => OloidInfoSheet(
        enableDrag: enableDrag,
        title: title,
        content: content,
        bullets: bullets,
        buttonText: buttonText,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OloidDialogSheet(
      enableDrag: enableDrag,
      child: _SheetBody(
        title: title,
        content: content,
        bullets: bullets,
        actions: OloidButton(
          label: buttonText,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}

class _SheetBody extends StatelessWidget {
  const _SheetBody({
    required this.title,
    required this.content,
    required this.bullets,
    required this.actions,
  });

  final String title;
  final String? content;
  final List<String>? bullets;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    final bodyStyle = OloidTypography.body.copyWith(
      color: c.textPrimary.withValues(alpha: 0.7),
    );
    final bulletList = bullets;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Text(
            title,
            style: OloidTypography.headline.copyWith(color: c.textPrimary),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: OloidSpacing.sheet),
          child: bulletList != null && bulletList.isNotEmpty
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final line in bulletList)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 16,
                              child: Text(
                                '•',
                                style: bodyStyle.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Expanded(child: Text(line, style: bodyStyle)),
                          ],
                        ),
                      ),
                  ],
                )
              : Text(content ?? '', style: bodyStyle),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: actions,
        ),
      ],
    );
  }
}
