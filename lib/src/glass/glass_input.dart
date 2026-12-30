import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../components/shimmer_border.dart';
import '../tokens/colors.dart';
import '../tokens/tokens.dart';
import '../tokens/typography.dart';
import 'glass_surface.dart';

/// 화면 위에 떠 있는 리퀴드 글래스 입력창.
///
/// 한 줄일 때는 [leading]·입력칸·[trailing]이 한 줄에 놓인 알약이다. 글이 두 줄이
/// 되면 입력칸이 폭을 다 쓰도록 넓어지고 버튼은 아래 줄로 내려간다. 글이 다시 한
/// 줄에 들어가면 알약으로 돌아온다. [maxLines]까지 늘어난 뒤에는 안에서 스크롤한다.
///
/// 검색처럼 늘어나면 안 되는 곳에는 [maxLines]를 1로 준다.
class OloidGlassInput extends StatefulWidget {
  const OloidGlassInput({
    super.key,
    required this.controller,
    this.focusNode,
    this.hintText,
    this.leading = const [],
    this.trailing = const [],
    this.maxLines = 5,
    this.maxLength,
    this.enabled = true,
    this.autofocus = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
  }) : assert(maxLines > 0);

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? hintText;

  /// 입력칸 앞뒤의 버튼. [OloidInputAction]을 쓴다.
  final List<Widget> leading;
  final List<Widget> trailing;
  final int maxLines;
  final int? maxLength;
  final bool enabled;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  static const double minHeight = 48;

  @override
  State<OloidGlassInput> createState() => _OloidGlassInputState();
}

class _OloidGlassInputState extends State<OloidGlassInput> {
  static const _fieldKey = ValueKey('oloid-glass-input-field');

  FocusNode? _ownFocus;
  bool _expanded = false;

  /// 한 줄일 때 입력칸 말고 버튼과 여백이 차지하는 폭. 늘어난 뒤에도 이 폭으로
  /// 재야, 넓어진 칸에 한 줄로 들어간다고 접혔다 펴지기를 되풀이하지 않는다.
  double? _inlineWidth;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(OloidGlassInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    _ownFocus?.dispose();
    super.dispose();
  }

  void _onText() => setState(() {});

  TextStyle _style(BuildContext context) =>
      // TextField가 테마 글자에 덧입히는 방식과 같게 해야 줄 수가 맞는다.
      Theme.of(context).textTheme.bodyLarge!.merge(
        OloidTypography.input.copyWith(
          color: OloidColors.of(context).textPrimary,
        ),
      );

  bool _wraps(BuildContext context, double totalWidth) {
    final inline = _inlineWidth;
    final text = widget.controller.text;
    if (widget.maxLines == 1 || inline == null || text.isEmpty) return false;
    final painter = TextPainter(
      text: TextSpan(text: text, style: _style(context)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      // 커서 자리만큼 입력칸이 글자에 주는 폭이 좁다.
    )..layout(maxWidth: (totalWidth - inline - 3).clamp(1, double.infinity));
    final wraps = painter.computeLineMetrics().length > 1;
    painter.dispose();
    return wraps;
  }

  /// 한 줄 배치가 실제로 놓인 뒤에야 버튼 폭을 알 수 있다.
  void _measured(double inline) {
    if (_inlineWidth == inline) return;
    _inlineWidth = inline;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final total = constraints.maxWidth;
        _expanded = _wraps(context, total);
        return ListenableBuilder(
          listenable: _focus,
          builder: (context, child) => OloidShimmerBorder(
            isActive: _focus.hasFocus,
            borderRadius: OloidRadius.pill,
            child: child!,
          ),
          child: OloidGlassSurface(
            radius: OloidRadius.pill,
            // 뒤로 지나가는 글자가 안내 문구와 겹쳐 읽히지 않게 배경색을 입힌다.
            tint: c.background.withValues(alpha: 0.35),
            // 버튼을 눌러도 키보드가 닫히지 않게 입력창의 일부로 친다.
            child: TextFieldTapRegion(
              child: Material(
                type: MaterialType.transparency,
                child: AnimatedSize(
                  duration: OloidMotion.fast,
                  curve: OloidMotion.enter,
                  alignment: Alignment.topCenter,
                  child: _buildContent(context, total),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, double total) {
    final hasActions = widget.leading.isNotEmpty || widget.trailing.isNotEmpty;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: OloidGlassInput.minHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              if (!_expanded && widget.leading.isNotEmpty) ...[
                const SizedBox(width: 4),
                ...widget.leading,
              ],
              // 앞에 버튼이 끼고 빠져도 입력칸과 포커스가 새로 만들어지지 않는다.
              Expanded(
                key: _fieldKey,
                child: Padding(
                  padding: _expanded
                      ? const EdgeInsets.fromLTRB(16, 14, 16, 0)
                      : EdgeInsets.only(
                          left: widget.leading.isEmpty ? 16 : 4,
                          right: widget.trailing.isEmpty ? 16 : 4,
                        ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      if (!_expanded) _measured(total - constraints.maxWidth);
                      return _buildField(context, hasActions);
                    },
                  ),
                ),
              ),
              if (!_expanded && widget.trailing.isNotEmpty) ...[
                ...widget.trailing,
                const SizedBox(width: 4),
              ],
            ],
          ),
          if (_expanded && hasActions)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
              child: Row(
                children: [
                  ...widget.leading,
                  const Spacer(),
                  ...widget.trailing,
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildField(BuildContext context, bool hasActions) {
    final c = OloidColors.of(context);
    return TextField(
      controller: widget.controller,
      focusNode: _focus,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      minLines: 1,
      maxLines: widget.maxLines,
      maxLength: widget.maxLength,
      keyboardType:
          widget.keyboardType ??
          (widget.maxLines == 1 ? TextInputType.text : TextInputType.multiline),
      textInputAction:
          widget.textInputAction ??
          (widget.maxLines == 1
              ? TextInputAction.done
              : TextInputAction.newline),
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      onTapOutside: (_) => _focus.unfocus(),
      style: _style(context),
      cursorColor: c.primary,
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintMaxLines: 1,
        hintStyle: OloidTypography.input.copyWith(color: c.textSecondary),
        counterText: '',
        // 칠하면 뒤의 유리가 가려진다.
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        isDense: true,
        // 알약의 위아래 어디를 눌러도 입력칸이 받게 한다.
        contentPadding: _expanded
            ? EdgeInsets.only(bottom: hasActions ? 0 : 14)
            : const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}

/// [OloidGlassInput] 안의 동그란 버튼.
class OloidInputAction extends StatelessWidget {
  const OloidInputAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.prominent = false,
  });

  final FaIconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// 보내기처럼 하나뿐인 주 동작. 강조색으로 채운다.
  final bool prominent;

  static const double size = 40;

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(size),
        minimumSize: const Size.square(size),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: prominent ? c.primary : null,
        foregroundColor: prominent ? Colors.white : c.textPrimary,
        disabledBackgroundColor: prominent ? c.backgroundSecondary : null,
        disabledForegroundColor: c.textSecondary,
      ),
      icon: FaIcon(icon, size: 17),
    );
  }
}
