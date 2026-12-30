import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../tokens/colors.dart';
import '../tokens/tokens.dart';
import '../tokens/typography.dart';
import 'sheets.dart';

/// MemoAid의 더 보기 시트. 본문에 액션·스위치·메타데이터 패널을 배치한다.
///
/// builder는 스크롤을 제외한 콘텐츠를 반환한다. 상태가 필요한 본문은 별도
/// StatefulWidget 또는 StatefulBuilder를 사용한다. 액션 탭으로 자동 닫지 않는다.
Future<T?> showOloidMoreSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String title = '더 보기',
  String closeTooltip = '닫기',
  List<Widget> actions = const [],
  bool isDismissible = true,
  bool enableDrag = true,
}) => showOloidBottomSheet<T>(
  context,
  title: title,
  closeTooltip: closeTooltip,
  actions: actions,
  isDismissible: isDismissible,
  enableDrag: enableDrag,
  maxHeightFactor: 0.9,
  builder: (context) => SingleChildScrollView(
    physics: const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    ),
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
    child: builder(context),
  ),
);

/// 회색 배경의 더 보기 액션. 오른쪽에 아이콘이나 임의 컨트롤을 넣을 수 있다.
///
/// [onTap]이 있으면 화면 읽기에서 버튼으로 읽히고, [enabled]가 false면 누를 수
/// 없는 버튼으로 읽힌다. [onTap]이 없는 행은 글로만 읽힌다.
class OloidMoreAction extends StatelessWidget {
  const OloidMoreAction({
    super.key,
    required this.title,
    this.titleSpan,
    this.description,
    this.icon,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.enabled = true,
  }) : _isButton = true;

  /// [OloidMoreSwitch]의 행. 스위치로 읽혀야 하므로 버튼 역할을 붙이지 않는다.
  const OloidMoreAction._control({
    required this.title,
    this.description,
    this.icon,
    this.trailing,
    this.onTap,
    this.enabled = true,
  }) : titleSpan = null,
       destructive = false,
       _isButton = false;

  final String title;

  /// 제목 일부만 다른 색으로 칠할 때. 없으면 [title]을 그대로 쓴다.
  final InlineSpan? titleSpan;
  final String? description;
  final FaIconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  final bool enabled;
  final bool _isButton;

  @override
  Widget build(BuildContext context) {
    final colors = OloidColors.of(context);
    final color = !enabled
        ? colors.textSecondary
        : destructive
        ? colors.danger
        : colors.textPrimary;
    final isButton = _isButton && onTap != null;
    // InkWell은 탭 액션만 알려서 화면 읽기가 일반 글로 읽는다. 버튼 역할과 누를 수
    // 있는지를 알리고, 행 하나가 노드 하나가 되게 한다.
    return Semantics(
      container: isButton,
      button: isButton ? true : null,
      enabled: isButton ? enabled : null,
      child: _buildRow(colors, color),
    );
  }

  Widget _buildRow(OloidColors colors, Color color) {
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(OloidRadius.pill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: !enabled || onTap == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                onTap!();
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              if (icon != null) ...[
                SizedBox(
                  width: 20,
                  child: FaIcon(icon, size: 16, color: color),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        titleSpan ?? TextSpan(text: title),
                        semanticsLabel: title,
                        style: OloidTypography.body.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (description != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          description!,
                          style: OloidTypography.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 12),
                // 비활성 행에서는 임의로 전달한 컨트롤도 조작할 수 없다.
                if (!enabled) IgnorePointer(child: trailing!) else trailing!,
              ] else if (onTap != null) ...[
                const SizedBox(width: 12),
                FaIcon(FontAwesomeIcons.chevronRight, size: 13, color: color),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 앱이 값을 관리하는 스위치. 저장 중에는 onChanged=null로 비활성화한다.
class OloidMoreSwitch extends StatelessWidget {
  const OloidMoreSwitch({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.description,
    this.icon,
  });

  final String title;
  final String? description;
  final FaIconData? icon;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: OloidMoreAction._control(
      title: title,
      description: description,
      icon: icon,
      enabled: onChanged != null,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      trailing: Switch.adaptive(value: value, onChanged: onChanged),
    ),
  );
}

/// 임의 정보를 담는 회색 패널. 메타데이터나 보조 설명에 사용한다.
class OloidMorePanel extends StatelessWidget {
  const OloidMorePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: OloidColors.of(context).surface,
      borderRadius: BorderRadius.circular(OloidRadius.button),
    ),
    child: child,
  );
}

@immutable
class OloidMetadataItem {
  const OloidMetadataItem({
    required this.label,
    required this.value,
    this.icon,
    this.maxLines,
  }) : assert(maxLines == null || maxLines > 0);

  final FaIconData? icon;
  final String label;
  final String value;
  final int? maxLines;
}

/// 아이콘·라벨·오른쪽 정렬 값을 표시하는 메타데이터 패널.
class OloidMetadataCard extends StatelessWidget {
  const OloidMetadataCard({super.key, required this.items, this.footer});

  final List<OloidMetadataItem> items;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = OloidColors.of(context);
    final style = OloidTypography.caption.copyWith(color: colors.textPrimary);
    return OloidMorePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              children: [
                if (items[i].icon != null) ...[
                  FaIcon(items[i].icon, size: 13, color: colors.textSecondary),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  flex: 2,
                  child: Text(
                    items[i].label,
                    style: style,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Text(
                    items[i].value,
                    style: style,
                    textAlign: TextAlign.end,
                    maxLines: items[i].maxLines,
                    overflow: items[i].maxLines == null
                        ? TextOverflow.visible
                        : TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          if (footer != null) ...[
            if (items.isNotEmpty) const SizedBox(height: 12),
            footer!,
          ],
        ],
      ),
    );
  }
}
