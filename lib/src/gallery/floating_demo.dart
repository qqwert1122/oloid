import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../components/gradient_background.dart';
import '../components/underline_tab_bar.dart';
import '../glass/glass_button.dart';
import '../glass/glass_input.dart';
import '../glass/glass_pill_tab_bar.dart';
import '../tokens/colors.dart';
import '../tokens/tokens.dart';
import '../tokens/typography.dart';

/// 그라데이션 배경, 밑줄 탭, 늘어나는 입력창, 알약 하단 바를 한 화면에서 본다.
/// 아래로 스크롤하면 하단 바가 숨는다.
class OloidFloatingDemoPage extends StatefulWidget {
  const OloidFloatingDemoPage({super.key});

  @override
  State<OloidFloatingDemoPage> createState() => _OloidFloatingDemoPageState();
}

class _OloidFloatingDemoPageState extends State<OloidFloatingDemoPage> {
  final _input = TextEditingController();
  final List<String> _sent = [];
  OloidGradient _gradient = OloidGradient.aurora;
  int _tab = 1;
  bool _barVisible = true;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  bool _onScroll(UserScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    final visible = switch (notification.direction) {
      ScrollDirection.reverse => false,
      ScrollDirection.forward => true,
      ScrollDirection.idle => _barVisible,
    };
    if (visible != _barVisible) setState(() => _barVisible = visible);
    return false;
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() => _sent.insert(0, text));
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    final fade = _gradient.average(Theme.of(context).brightness);
    return DefaultTabController(
      length: 2,
      child: OloidGradientBackground(
        gradient: _gradient,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          bottomNavigationBar: OloidGlassPillTabBar(
            selectedIndex: _tab,
            visible: _barVisible,
            onTabSelected: (index) => setState(() => _tab = index),
            items: const [
              OloidPillTab(icon: FontAwesomeIcons.inbox, label: '기록'),
              OloidPillTab(icon: FontAwesomeIcons.solidHouse, label: '홈'),
              OloidPillTab(
                icon: FontAwesomeIcons.solidCalendarCheck,
                label: '일정',
              ),
              OloidPillTab(icon: FontAwesomeIcons.magnifyingGlass, label: '검색'),
            ],
          ),
          body: Builder(
            builder: (context) => Stack(
              children: [
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(OloidSpacing.s2),
                        child: Row(
                          children: [
                            OloidGlassBackButton(
                              onPressed: () => Navigator.of(context).maybePop(),
                            ),
                          ],
                        ),
                      ),
                      const OloidUnderlineTabBar(labels: ['배경', '보낸 글']),
                      Expanded(
                        child: NotificationListener<UserScrollNotification>(
                          onNotification: _onScroll,
                          child: TabBarView(
                            children: [_buildGradients(c), _buildSent(c)],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned.fill(child: OloidBottomFade(color: fade)),
                Positioned(
                  left: OloidSpacing.screen,
                  right: OloidSpacing.screen,
                  bottom: 0,
                  child: OloidAboveBottomBar(
                    child: ListenableBuilder(
                      listenable: _input,
                      builder: (context, _) => OloidGlassInput(
                        controller: _input,
                        hintText: '두 줄이 되면 넓어져요',
                        leading: [
                          OloidInputAction(
                            icon: FontAwesomeIcons.image,
                            tooltip: '사진',
                            onPressed: () {},
                          ),
                        ],
                        trailing: [
                          OloidInputAction(
                            icon: FontAwesomeIcons.arrowUp,
                            tooltip: '보내기',
                            prominent: true,
                            onPressed: _input.text.trim().isEmpty
                                ? null
                                : _send,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _listPadding = EdgeInsets.fromLTRB(16, 16, 16, 240);

  Widget _buildGradients(OloidColors c) => ListView(
    padding: _listPadding,
    children: [
      for (final gradient in OloidGradient.values)
        Semantics(
          button: true,
          selected: gradient == _gradient,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _gradient = gradient),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: OloidSpacing.s3),
              child: Row(
                spacing: OloidSpacing.s4,
                children: [
                  DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: gradient == _gradient ? c.textPrimary : c.border,
                        width: gradient == _gradient ? 2.5 : 1,
                      ),
                    ),
                    child: SizedBox.square(
                      dimension: 96,
                      child: OloidGradientBackground(
                        gradient: gradient,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Text(
                    gradient.label,
                    style: OloidTypography.bodyStrong.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );

  Widget _buildSent(OloidColors c) => ListView(
    padding: _listPadding,
    children: [
      if (_sent.isEmpty)
        Text(
          '아래에 써서 보내 보세요',
          style: OloidTypography.body.copyWith(color: c.textPrimary),
        ),
      for (final text in _sent)
        Padding(
          padding: const EdgeInsets.only(bottom: OloidSpacing.s4),
          child: Text(
            text,
            style: OloidTypography.body.copyWith(color: c.textPrimary),
          ),
        ),
    ],
  );
}
