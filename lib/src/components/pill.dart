import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../tokens/colors.dart';
import '../tokens/tokens.dart';
import '../tokens/typography.dart';

/// 필터와 드롭다운 진입점에 사용하는 작은 pill.
class OloidPill extends StatelessWidget {
  const OloidPill({
    super.key,
    required this.label,
    this.selected = false,
    this.dropdown = false,
    this.onTap,
  });

  final String label;
  final bool selected;
  final bool dropdown;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    // 선택하면 검정 배경에 흰 글씨로 보인다.
    final color = selected ? Colors.white : c.textPrimary;
    return Semantics(
      button: true,
      toggled: selected,
      child: Material(
        color: selected ? Colors.black : c.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OloidRadius.pill),
          side: BorderSide(color: selected ? Colors.black : c.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(OloidRadius.pill),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: OloidTypography.body.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (dropdown) ...[
                  const SizedBox(width: 6),
                  FaIcon(FontAwesomeIcons.chevronDown, size: 10, color: color),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
