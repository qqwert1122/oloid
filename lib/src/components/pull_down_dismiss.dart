import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'sheet_dismissible.dart';

typedef OloidPullDownDismissCallback = FutureOr<void> Function();

/// memoaid의 본문 당겨 닫기. 본문이 손가락을 따라 내려오고 아래쪽에 원형 진행
/// 표시가 차며, 임계값을 넘겨 놓으면 닫힌다. 손잡이 드래그도 함께 처리한다.
class OloidPullDownDismissSheetBody extends StatelessWidget {
  const OloidPullDownDismissSheetBody({
    super.key,
    required this.child,
    this.onDismiss,
    this.threshold = 72,
    this.enabled = true,
    this.onProgressChanged,
    this.indicatorBottom,
    this.indicatorIcon = FontAwesomeIcons.chevronDown,
  }) : assert(threshold >= 0);

  final Widget child;
  final OloidPullDownDismissCallback? onDismiss;
  final double threshold;
  final bool enabled;
  final ValueChanged<double>? onProgressChanged;
  final double? indicatorBottom;
  final FaIconData indicatorIcon;

  @override
  Widget build(BuildContext context) => OloidSheetDismissible(
    enabled: enabled,
    threshold: threshold,
    indicatorInside: true,
    indicatorBottom: indicatorBottom,
    indicatorIcon: indicatorIcon,
    onDismiss: onDismiss,
    onProgressChanged: onProgressChanged,
    child: child,
  );
}
