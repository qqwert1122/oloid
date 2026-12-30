import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/tokens.dart';
import '../tokens/typography.dart';

/// 드롭다운 항목. label은 앱에서 번역해 전달한다.
class OloidDropdownMenuItem<T> {
  final T value;
  final String label;
  final FaIconData? icon;
  final bool destructive;

  const OloidDropdownMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.destructive = false,
  });
}

/// MemoAid의 공용 드롭다운: radius 16 메뉴, 얇은 테두리, 선택 항목 배경.
///
/// [trigger]에 임의 위젯이나 [OloidDropdownTrigger]를 전달한다.
class OloidDropdownMenu<T> extends StatelessWidget {
  final Widget trigger;
  final List<OloidDropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final T? value;
  final double width;
  final Offset offset;
  final double itemHeight;
  final bool enabled;
  final double iconSize;
  final double borderRadius;
  final int elevation;
  final Color? borderColor;

  /// 메뉴 그림자. 기본은 앱 공통 그림자(`OloidColors.shadow`)이며 Material
  /// elevation은 기본 0이다.
  final List<BoxShadow>? boxShadow;

  /// [value]로 선택된 칸 뒤에 까는 둥근 바탕 색. 기본은 `backgroundSecondary`.
  final Color? selectedItemColor;

  const OloidDropdownMenu({
    super.key,
    required this.trigger,
    required this.items,
    required this.onChanged,
    this.value,
    this.width = 132,
    this.offset = const Offset(0, 4),
    this.itemHeight = 40,
    this.enabled = true,
    this.iconSize = 14,
    this.borderRadius = OloidRadius.button,
    this.elevation = 0,
    this.borderColor,
    this.boxShadow,
    this.selectedItemColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = OloidColors.of(context);
    return DropdownButtonHideUnderline(
      child: DropdownButton2<T>(
        value: value,
        customButton: trigger,
        items: items.map((item) => _buildMenuItem(item, colors)).toList(),
        onChanged: enabled ? onChanged : null,
        dropdownStyleData: DropdownStyleData(
          width: width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            color: colors.background,
            boxShadow:
                boxShadow ?? [BoxShadow(color: colors.shadow, blurRadius: 12)],
            border: Border.all(color: borderColor ?? colors.border),
          ),
          elevation: elevation,
          offset: offset,
        ),
        menuItemStyleData: MenuItemStyleData(
          height: itemHeight,
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }

  DropdownMenuItem<T> _buildMenuItem(
    OloidDropdownMenuItem<T> item,
    OloidColors colors,
  ) {
    final isSelected = value != null && item.value == value;
    final foreground = item.destructive ? colors.danger : colors.textPrimary;
    final highlight = selectedItemColor ?? colors.backgroundSecondary;
    return DropdownMenuItem<T>(
      value: item.value,
      // 선택 여부와 관계없이 같은 여백을 둬 글자의 왼쪽 위치를 통일한다.
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: isSelected ? highlight : null,
          borderRadius: BorderRadius.circular(OloidRadius.control),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item.icon != null) ...[
              FaIcon(item.icon, size: iconSize, color: foreground),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: OloidTypography.body.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 설정의 언어·테마 선택에 쓰는 기본 드롭다운 트리거.
///
/// 탭과 비활성 여부는 이 위젯을 감싸는 [OloidDropdownMenu]가 처리한다.
class OloidDropdownTrigger extends StatelessWidget {
  const OloidDropdownTrigger({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = OloidColors.of(context);
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(OloidRadius.control),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: OloidTypography.body.copyWith(color: colors.textPrimary),
            ),
          ),
          const SizedBox(width: 8),
          FaIcon(
            FontAwesomeIcons.chevronDown,
            size: 12,
            color: colors.textSecondary,
          ),
        ],
      ),
    );
  }
}
