import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/tokens.dart';
import '../tokens/typography.dart';

/// 화면 안의 내용을 나누는 밑줄 탭. 고른 탭 아래에 윗모서리가 둥근 굵은 줄을 둔다.
///
/// [controller]를 비우면 위의 [DefaultTabController]를 쓴다.
class OloidUnderlineTabBar extends StatelessWidget
    implements PreferredSizeWidget {
  const OloidUnderlineTabBar({
    super.key,
    required this.labels,
    this.controller,
    this.onTap,
  });

  final List<String> labels;
  final TabController? controller;
  final ValueChanged<int>? onTap;

  static const double height = 48;

  @override
  Size get preferredSize => const Size.fromHeight(height + 2);

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    return TabBar(
      controller: controller,
      onTap: onTap,
      labelColor: c.primary,
      unselectedLabelColor: c.textSecondary,
      labelStyle: OloidTypography.bodyStrong,
      unselectedLabelStyle: OloidTypography.body,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: UnderlineTabIndicator(
        borderSide: BorderSide(color: c.primary, width: 3),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
        insets: const EdgeInsets.symmetric(horizontal: OloidSpacing.sheet),
      ),
      dividerColor: c.divider,
      dividerHeight: 1,
      tabs: [for (final label in labels) Tab(text: label, height: height)],
    );
  }
}
