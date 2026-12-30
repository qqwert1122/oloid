import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/tokens.dart';
import '../tokens/typography.dart';
import 'ai_sparkle_icon.dart';

/// AI 보조 surface 전용 장식. 일반 카드에는 쓰지 않는다.
abstract final class OloidAiDecoration {
  static BoxDecoration card(
    BuildContext context, {
    double radius = OloidRadius.pill,
  }) {
    final c = OloidColors.of(context);
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [c.aiGradientStart, c.aiGradientMid, c.aiGradientEnd],
        stops: const [0.0, 0.48, 1.0],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: c.aiBorder),
    );
  }

  /// AI 카드 안에 한 번 더 들어가는 면(미니 타일 등).
  static BoxDecoration inset(
    BuildContext context, {
    double radius = OloidRadius.card,
  }) {
    final c = OloidColors.of(context);
    return BoxDecoration(
      color: c.aiInset,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: c.aiBorder),
    );
  }
}

/// 조용한 보조자처럼 보이는 AI 카드. 내부 추론이나 raw 응답은 넣지 않는다.
class OloidAiCard extends StatelessWidget {
  const OloidAiCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: OloidAiDecoration.card(context),
      child: child,
    );
  }
}

/// memoaid 검색의 답변·진행 카드를 위한 AI 심볼 헤더가 있는 카드.
///
/// 카드 바탕과 패딩은 [OloidAiCard]와 같고, 상단에 [OloidAiSparkleIcon]과
/// 12px 간격을 둔 뒤 [child]를 표시한다. 로딩 단계나 답변, 출처 목록을
/// [child]로 전달한다.
class OloidAiAnswerCard extends StatelessWidget {
  const OloidAiAnswerCard({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
    this.padding = const EdgeInsets.all(16),
    this.iconSize = 24,
    this.animated = true,
  });

  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final double iconSize;
  final bool animated;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      child: OloidAiCard(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OloidAiSparkleIcon(size: iconSize, animated: animated),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// memoaid 검색에서 이어서 물어볼 질문을 보여주는 둥근 AI 제안 말풍선.
class OloidAiBubble extends StatelessWidget {
  const OloidAiBubble({
    super.key,
    required this.label,
    this.onTap,
    this.maxWidth = 292,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.borderRadius = 18,
    this.gradient = false,
  });

  final String label;
  final VoidCallback? onTap;
  final double maxWidth;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  /// AI 카드와 같은 그라데이션 면으로 그린다. 기본은 옅은 테두리의 흰 면.
  final bool gradient;

  @override
  Widget build(BuildContext context) {
    final colors = OloidColors.of(context);
    final radius = BorderRadius.circular(borderRadius);

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Ink(
            padding: padding,
            decoration: gradient
                ? OloidAiDecoration.card(context, radius: borderRadius)
                : BoxDecoration(
                    color: colors.background,
                    borderRadius: radius,
                    border: Border.all(
                      color: colors.textPrimary.withValues(alpha: 0.08),
                      width: 0.7,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colors.textPrimary.withValues(alpha: 0.035),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
            child: Text(
              label,
              textAlign: TextAlign.left,
              style: OloidTypography.body.copyWith(
                color: colors.textPrimary.withValues(alpha: 0.84),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
