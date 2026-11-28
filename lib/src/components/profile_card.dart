import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/tokens.dart';
import '../tokens/typography.dart';

/// 프로필 정보와 선택적인 계정 요약을 담는 카드.
///
/// 아바타, provider 표시, 액션은 앱에서 전달한다. 계정 모델이나 인증 로직은
/// 포함하지 않으므로 설정·계정 화면에서 공통으로 쓸 수 있다.
class OloidProfileCard extends StatelessWidget {
  const OloidProfileCard({
    super.key,
    required this.title,
    this.avatar,
    this.subtitle,
    this.badges = const [],
    this.action,
    this.guestHint,
    this.footer,
    this.onTap,
    this.borderOnly = false,
  });

  final String title;
  final Widget? avatar;
  final String? subtitle;

  /// 제목 옆에 둘 provider 아이콘이나 상태 badge.
  final List<Widget> badges;

  /// 로그아웃 등 제목 행의 오른쪽 액션.
  final Widget? action;

  /// 비회원 안내. 점선 둥근 상자에 표시한다.
  final String? guestHint;

  /// 카드 하단에 구분선을 두고 표시할 임의의 요약 영역.
  final Widget? footer;

  /// 설정 상단처럼 카드 전체에 테두리만 표시한다.
  final bool borderOnly;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = OloidColors.of(context);
    final titleStyle = OloidTypography.body.copyWith(
      color: colors.textPrimary,
      fontSize: 18,
      fontWeight: FontWeight.w700,
    );
    final hint = guestHint;
    final header = hint == null
        ? _ProfileHeader(
            title: title,
            titleStyle: titleStyle,
            avatar: avatar,
            subtitle: subtitle,
            badges: badges,
            action: action,
            colors: colors,
          )
        : _GuestHeader(
            title: title,
            titleStyle: titleStyle,
            hint: hint,
            colors: colors,
          );

    return Material(
      color: borderOnly ? Colors.transparent : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OloidRadius.button),
        side: borderOnly
            ? BorderSide(color: colors.backgroundSecondary)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: header,
            ),
          ),
          if (footer != null) ...[
            Divider(
              height: 1,
              indent: 18,
              endIndent: 18,
              color: colors.divider,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
              child: footer!,
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.title,
    required this.titleStyle,
    required this.avatar,
    required this.subtitle,
    required this.badges,
    required this.action,
    required this.colors,
  });

  final String title;
  final TextStyle titleStyle;
  final Widget? avatar;
  final String? subtitle;
  final List<Widget> badges;
  final Widget? action;
  final OloidColors colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (avatar != null) ...[
          avatar!,
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: titleStyle,
                    ),
                  ),
                  for (final badge in badges) ...[
                    const SizedBox(width: 6),
                    badge,
                  ],
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: OloidTypography.caption.copyWith(
                    color: colors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (action != null) ...[
          const SizedBox(width: OloidSpacing.s2),
          action!,
        ],
      ],
    );
  }
}

class _GuestHeader extends StatelessWidget {
  const _GuestHeader({
    required this.title,
    required this.titleStyle,
    required this.hint,
    required this.colors,
  });

  final String title;
  final TextStyle titleStyle;
  final String hint;
  final OloidColors colors;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: titleStyle,
        ),
        const SizedBox(height: 10),
        CustomPaint(
          foregroundPainter: _DashedRoundedRectPainter(
            color: colors.textSecondary.withValues(alpha: 0.72),
            radius: OloidRadius.button,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              hint,
              style: OloidTypography.body.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  const _DashedRoundedRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 1.0;
    final path = Path()
      ..addRRect(
        RRect.fromLTRBR(
          inset,
          inset,
          size.width - inset,
          size.height - inset,
          Radius.circular(radius),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = color;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(
            distance,
            math.min(distance + 7, metric.length),
          ),
          paint,
        );
        distance += 19;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
