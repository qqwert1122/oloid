import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:oloid/oloid.dart';

void main() {
  tearDown(() => OloidGlass.supported = false);

  Widget app(Widget child) => MaterialApp(
    theme: OloidTheme.light(),
    navigatorObservers: [OloidGlass.observer],
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('유리를 못 쓰면 버튼을 Flutter로 그리고 눌린다', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      app(
        OloidGlassButton(
          sfSymbol: 'plus',
          icon: FontAwesomeIcons.plus,
          semanticLabel: '추가',
          onPressed: () => pressed++,
        ),
      ),
    );
    expect(find.byType(UiKitView), findsNothing);
    await tester.tap(find.byType(OloidGlassButton));
    expect(pressed, 1);
  });

  testWidgets('세그먼트는 다른 칸을 누를 때만 알린다', (tester) async {
    final changes = <int>[];
    await tester.pumpWidget(
      app(
        OloidGlassSegmentedControl(
          segments: const [
            OloidGlassSegment(label: '일'),
            OloidGlassSegment(label: '월'),
          ],
          selectedIndex: 0,
          onChanged: changes.add,
        ),
      ),
    );
    await tester.tap(find.text('일'));
    await tester.tap(find.text('월'));
    expect(changes, [1]);
  });

  testWidgets('탭 바의 추가 버튼은 콜백을 줄 때만 있다', (tester) async {
    Widget bar(VoidCallback? onAdd) => app(
      OloidGlassTabBar(
        items: const [
          OloidGlassTab(
            label: '홈',
            sfSymbol: 'house',
            sfSymbolSelected: 'house.fill',
            icon: FontAwesomeIcons.house,
            selectedIcon: FontAwesomeIcons.solidHouse,
          ),
        ],
        selectedIndex: 0,
        onTabSelected: (_) {},
        onAddPressed: onAdd,
      ),
    );
    await tester.pumpWidget(bar(null));
    expect(find.byIcon(FontAwesomeIcons.plus.data), findsNothing);
    await tester.pumpWidget(bar(() {}));
    final plus = find.byIcon(FontAwesomeIcons.plus.data);
    expect(plus, findsOneWidget);
    // 버튼을 가득 채우면 글리프가 왼쪽 위에 그려진다.
    expect(tester.getSize(plus).width, lessThan(OloidGlassTabBar.barHeight));
    final button = find.ancestor(of: plus, matching: find.byType(InkWell));
    expect(tester.getCenter(plus), tester.getCenter(button));
  });

  testWidgets('시트가 덮으면 뒤 화면의 네이티브 유리를 끈다', (tester) async {
    OloidGlass.supported = true;
    final seen = <bool>[];
    late BuildContext page;
    await tester.pumpWidget(
      app(
        OloidGlassBuilder(
          builder: (context, useNative) {
            page = context;
            seen.add(useNative);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seen.last, isTrue);
    showOloidBottomSheet<void>(page, builder: (_) => const Text('sheet'));
    await tester.pumpAndSettle();
    expect(seen.last, isFalse);
    Navigator.of(page).pop();
    await tester.pumpAndSettle();
    expect(seen.last, isTrue);
  });

  testWidgets('지원 여부는 네이티브에 물어 정한다', (tester) async {
    const channel = MethodChannel('oloid/glass');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'isSupported',
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await OloidGlass.ensureInitialized();
    expect(OloidGlass.supported, isTrue);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('네이티브 탭 바가 그려지기 전에는 Flutter 탭 바를 보인다', (tester) async {
    OloidGlass.supported = true;
    await tester.pumpWidget(
      app(
        OloidGlassTabBar(
          items: const [
            OloidGlassTab(
              label: '홈',
              sfSymbol: 'house',
              sfSymbolSelected: 'house.fill',
              icon: FontAwesomeIcons.house,
              selectedIcon: FontAwesomeIcons.house,
            ),
          ],
          selectedIndex: 0,
          onTabSelected: (_) {},
        ),
      ),
    );
    expect(find.byType(UiKitView), findsOneWidget);
    expect(find.text('홈'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
