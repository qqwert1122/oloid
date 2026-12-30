import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:oloid/oloid.dart';
import 'package:oloid/src/gallery/floating_demo.dart';

void main() {
  tearDown(() => OloidGlass.supported = false);

  Widget app(Widget child) => MaterialApp(
    theme: OloidTheme.light(),
    home: Scaffold(body: Center(child: child)),
  );

  group('늘어나는 입력창', () {
    late TextEditingController text;
    setUp(() => text = TextEditingController());
    tearDown(() => text.dispose());

    Widget input({int maxLines = 5}) => app(
      SizedBox(
        width: 340,
        child: OloidGlassInput(
          controller: text,
          maxLines: maxLines,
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
              onPressed: () {},
            ),
          ],
        ),
      ),
    );

    double height(WidgetTester t) =>
        t.getSize(find.byType(OloidGlassInput)).height;
    double fieldWidth(WidgetTester t) =>
        t.getSize(find.byType(TextField)).width;
    bool buttonsBelow(WidgetTester t) =>
        t.getTopLeft(find.byTooltip('보내기')).dy >=
        t.getBottomLeft(find.byType(TextField)).dy;

    testWidgets('두 줄이 되면 넓어지고 한 줄로 줄이면 돌아온다', (tester) async {
      await tester.pumpWidget(input());
      await tester.pump();
      expect(height(tester), OloidGlassInput.minHeight);
      final narrow = fieldWidth(tester);

      await tester.enterText(find.byType(TextField), '짧은 글');
      await tester.pump(const Duration(milliseconds: 400));
      expect(height(tester), OloidGlassInput.minHeight);

      final editable = tester.state(find.byType(EditableText));
      await tester.enterText(find.byType(TextField), '첫 줄\n둘째 줄');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(buttonsBelow(tester), isTrue);
      expect(fieldWidth(tester), greaterThan(narrow));
      // 입력칸이 새로 만들어지면 키보드가 내려갔다 올라온다.
      expect(tester.state(find.byType(EditableText)), same(editable));
      expect(tester.testTextInput.isVisible, isTrue);

      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(height(tester), OloidGlassInput.minHeight);
      expect(tester.state(find.byType(EditableText)), same(editable));
    });

    testWidgets('넓어진 칸에는 한 줄로 들어가는 글도 펴진 채로 멈춘다', (tester) async {
      await tester.pumpWidget(input());
      await tester.pump();
      final narrow = fieldWidth(tester);
      // 좁은 칸은 넘고 넓은 칸에는 들어가는 길이를 찾는다.
      var letters = '가';
      while (!buttonsBelow(tester)) {
        letters += '가';
        await tester.enterText(find.byType(TextField), letters);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(fieldWidth(tester), greaterThan(narrow));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(buttonsBelow(tester), isTrue);
      }
    });

    testWidgets('이미 긴 글이 있으면 펴진 채로 열리고, 정한 줄 수까지만 늘어난다', (tester) async {
      text.text = List.filled(5, '줄').join('\n');
      await tester.pumpWidget(input());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(buttonsBelow(tester), isTrue);
      final five = height(tester);
      text.text = List.filled(30, '줄').join('\n');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(height(tester), five);
    });

    testWidgets('한 줄짜리 입력창은 늘어나지 않는다', (tester) async {
      text.text = '가' * 100;
      await tester.pumpWidget(input(maxLines: 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(height(tester), OloidGlassInput.minHeight);
    });

    testWidgets('유리를 쓸 수 있으면 네이티브 유리를 깐다', (tester) async {
      OloidGlass.supported = true;
      await tester.pumpWidget(input());
      expect(find.byType(UiKitView), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  group('알약 하단 바', () {
    Widget bar({
      int selected = 0,
      bool visible = true,
      ValueChanged<int>? onTab,
    }) => MaterialApp(
      theme: OloidTheme.light(),
      home: Scaffold(
        extendBody: true,
        bottomNavigationBar: OloidGlassPillTabBar(
          selectedIndex: selected,
          visible: visible,
          onTabSelected: onTab ?? (_) {},
          items: const [
            OloidPillTab(icon: FontAwesomeIcons.solidHouse, label: '홈'),
            OloidPillTab(icon: FontAwesomeIcons.magnifyingGlass, label: '검색'),
          ],
        ),
        body: const Stack(
          key: ValueKey('body'),
          children: [
            Positioned.fill(child: OloidBottomFade()),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: OloidAboveBottomBar(
                child: SizedBox(key: ValueKey('input'), height: 48),
              ),
            ),
          ],
        ),
      ),
    );

    testWidgets('누르면 알리고, 숨기면 fade와 함께 사라진다', (tester) async {
      final semantics = tester.ensureSemantics();
      final taps = <int>[];
      await tester.pumpWidget(bar(onTab: taps.add));
      await tester.tap(find.bySemanticsLabel('검색'));
      await tester.tap(find.bySemanticsLabel('홈'));
      expect(taps, [1, 0]);
      final fade = find.descendant(
        of: find.byType(OloidBottomFade),
        matching: find.byType(DecoratedBox),
      );
      expect(fade, findsOneWidget);
      await tester.pumpWidget(bar(visible: false));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(OloidGlassPillTabBar)).height, 0);
      expect(find.semantics.byLabel('홈'), findsNothing);
      expect(fade, findsNothing);
      semantics.dispose();
    });

    testWidgets('입력창은 바·홈 인디케이터·키보드 바로 위에 선다', (tester) async {
      tester.view.padding = const FakeViewPadding(bottom: 102);
      tester.view.viewPadding = const FakeViewPadding(bottom: 102);
      addTearDown(tester.view.reset);
      double gap() =>
          tester.getSize(find.byKey(const ValueKey('body'))).height -
          tester.getBottomLeft(find.byKey(const ValueKey('input'))).dy;
      await tester.pumpWidget(bar());
      expect(gap(), 34 + OloidGlassPillTabBar.barHeight + 8);
      await tester.pumpWidget(bar(visible: false));
      await tester.pumpAndSettle();
      expect(gap(), 34 + 8);
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      tester.view.padding = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(gap(), 8);
    });

    testWidgets('네이티브 바와 선택을 주고받는다', (tester) async {
      OloidGlass.supported = true;
      final messenger = tester.binding.defaultBinaryMessenger;
      final updates = <Object?>[];
      late int id;
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') {
          id = (call.arguments as Map)['id'] as int;
          messenger.setMockMethodCallHandler(
            MethodChannel('${OloidGlassPillTabBar.viewType}/$id'),
            (call) async {
              updates.add((call.arguments as Map)['selectedIndex']);
              return null;
            },
          );
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          SystemChannels.platform_views,
          null,
        ),
      );
      final taps = <int>[];
      await tester.pumpWidget(bar(onTab: taps.add));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      updates.clear();
      await messenger.handlePlatformMessage(
        '${OloidGlassPillTabBar.viewType}/$id',
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('select', 1),
        ),
        (_) {},
      );
      await tester.pumpWidget(bar(selected: 1, onTab: taps.add));
      await tester.pump();
      expect(taps, [1]);
      // 네이티브가 스스로 옮긴 선택은 되돌려 보내지 않는다.
      expect(updates, isEmpty);
      await tester.pumpWidget(bar(onTab: taps.add));
      await tester.pump();
      expect(updates, [0]);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  testWidgets('밑줄 탭은 위의 컨트롤러를 따른다', (tester) async {
    await tester.pumpWidget(
      app(
        const DefaultTabController(
          length: 2,
          child: Column(
            children: [
              OloidUnderlineTabBar(labels: ['책', '메모']),
              Expanded(child: TabBarView(children: [Text('첫째'), Text('둘째')])),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('메모'));
    await tester.pumpAndSettle();
    expect(find.text('둘째'), findsOneWidget);
  });

  testWidgets('로그인 중에는 표시를 돌리고 다시 눌러도 부르지 않는다', (tester) async {
    var taps = 0;
    Widget buttons(bool loading) => app(
      Column(
        children: [
          OloidAppleLoginButton(isLoading: loading, onPressed: () => taps++),
          OloidGoogleLoginButton(isLoading: loading, onPressed: () => taps++),
        ],
      ),
    );
    await tester.pumpWidget(buttons(false));
    await tester.tap(find.text('Apple로 계속하기'));
    await tester.tap(find.text('Google로 계속하기'));
    expect(taps, 2);
    await tester.pumpWidget(buttons(true));
    await tester.tap(find.text('Apple로 계속하기'));
    await tester.tap(find.text('Google로 계속하기'));
    expect(taps, 2);
    expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
  });

  for (final brightness in Brightness.values) {
    testWidgets('떠 있는 화면이 넘치지 않고 배경을 바꾼다 (${brightness.name})', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: brightness == Brightness.light
              ? OloidTheme.light()
              : OloidTheme.dark(),
          home: const OloidFloatingDemoPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text(OloidGradient.sunset.label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        tester
            .widgetList<OloidGradientBackground>(
              find.byType(OloidGradientBackground),
            )
            .first
            .gradient,
        OloidGradient.sunset,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
