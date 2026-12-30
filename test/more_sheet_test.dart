import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oloid/oloid.dart';

Widget app(Widget child, {bool dark = false}) => MaterialApp(
  theme: dark ? OloidTheme.dark() : OloidTheme.light(),
  home: Scaffold(
    body: Center(child: SizedBox(width: 300, child: child)),
  ),
);

void main() {
  testWidgets('action runs callback, custom icon and destructive color', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      app(
        OloidMoreAction(
          title: '삭제',
          icon: FontAwesomeIcons.trashCan,
          destructive: true,
          trailing: const FaIcon(FontAwesomeIcons.triangleExclamation),
          onTap: () => taps++,
        ),
      ),
    );
    expect(
      tester.widget<Text>(find.text('삭제')).style!.color,
      OloidColors.light().danger,
    );
    expect(
      find.byIcon(FontAwesomeIcons.triangleExclamation.data),
      findsOneWidget,
    );
    await tester.tap(find.text('삭제'));
    expect(taps, 1);
  });

  testWidgets('disabled row blocks action and custom trailing controls', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      app(
        OloidMoreAction(
          title: '비활성',
          enabled: false,
          onTap: () => taps++,
          trailing: IconButton(
            onPressed: () => taps++,
            icon: const FaIcon(FontAwesomeIcons.plus),
          ),
        ),
      ),
    );
    await tester.tap(find.text('비활성'));
    await tester.tap(
      find.byIcon(FontAwesomeIcons.plus.data),
      warnIfMissed: false,
    );
    expect(taps, 0);
  });

  testWidgets(
    'controlled switch updates by row or switch, follows external state',
    (tester) async {
      var value = false;
      var changes = 0;
      late StateSetter update;
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return OloidMoreSwitch(
                title: '숨기기',
                value: value,
                onChanged: (next) {
                  changes++;
                  setState(() => value = next);
                },
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('숨기기'));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      expect(changes, 1);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(value, isFalse);
      expect(changes, 2);
      update(() => value = true);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    },
  );

  testWidgets('disabled switch preserves value', (tester) async {
    await tester.pumpWidget(
      app(const OloidMoreSwitch(title: '저장 중', value: true, onChanged: null)),
    );
    await tester.tap(find.text('저장 중'));
    await tester.pumpAndSettle();
    final control = tester.widget<Switch>(find.byType(Switch));
    expect(control.value, isTrue);
    expect(control.onChanged, isNull);
  });

  testWidgets('action reads as a button with its enabled state', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      app(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OloidMoreAction(
              title: '삭제',
              description: '되돌릴 수 없어요',
              onTap: () => taps++,
            ),
            OloidMoreAction(title: '비활성', enabled: false, onTap: () => taps++),
            const OloidMoreAction(title: '정보'),
          ],
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text('삭제')),
      isSemantics(
        label: '삭제\n되돌릴 수 없어요',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('비활성')),
      isSemantics(
        label: '비활성',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
    // A row without onTap does nothing, so it stays plain text.
    expect(
      tester.getSemantics(find.text('정보')),
      isSemantics(
        label: '정보',
        isButton: false,
        hasEnabledState: false,
        hasTapAction: false,
      ),
    );
    tester.semantics.tap(find.semantics.byLabel('삭제\n되돌릴 수 없어요'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('switch row reads as a switch, not a button', (tester) async {
    await tester.pumpWidget(
      app(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OloidMoreSwitch(title: '숨기기', value: true, onChanged: (_) {}),
            const OloidMoreSwitch(title: '저장 중', value: false, onChanged: null),
          ],
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text('숨기기')),
      isSemantics(
        label: '숨기기',
        isButton: false,
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('저장 중')),
      isSemantics(
        label: '저장 중',
        isButton: false,
        hasToggledState: true,
        isToggled: false,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
  });

  for (final dark in [false, true]) {
    testWidgets('metadata wraps long values and renders footer (dark=$dark)', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const SizedBox(
            width: 220,
            child: OloidMetadataCard(
              items: [
                OloidMetadataItem(
                  icon: FontAwesomeIcons.clock,
                  label: '아주 긴 작성일 라벨',
                  value:
                      '2026.12.03 / long metadata value that wraps onto multiple lines',
                ),
                OloidMetadataItem(label: 'ID', value: 'abc123', maxLines: 1),
              ],
              footer: Text('추가 정보'),
            ),
          ),
          dark: dark,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('추가 정보'), findsOneWidget);
      expect(
        tester.getBottomRight(find.text('abc123')).dx,
        tester.getBottomRight(find.byType(OloidMorePanel)).dx - 16,
      );
      final color = dark
          ? OloidColors.dark().textPrimary
          : OloidColors.light().textPrimary;
      expect(tester.widget<Text>(find.text('ID')).style!.color, color);
    });
  }

  Widget opener(WidgetBuilder builder, {bool enableDrag = true}) => MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showOloidMoreSheet<void>(
            context,
            builder: builder,
            enableDrag: enableDrag,
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );

  testWidgets('long sheet scrolls on small screen and close stays reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var taps = 0;
    await tester.pumpWidget(
      opener(
        (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 18; i++) ...[
              OloidMoreAction(title: 'action $i', onTap: () => taps++),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('action 0'));
    expect(taps, 1);
    expect(find.text('더 보기'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('action 17'),
      200,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    expect(find.text('action 17').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    expect(find.text('더 보기'), findsNothing);
  });

  testWidgets('shows pull progress and closes on release', (tester) async {
    await tester.pumpWidget(
      opener(
        (context) =>
            const SizedBox(height: 200, child: Center(child: Text('metadata'))),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('metadata')),
    );
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 150));
    await tester.pump();
    expect(find.byIcon(FontAwesomeIcons.chevronDown.data), findsOneWidget);
    expect(find.text('더 보기'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('더 보기'), findsNothing);
  });
}
