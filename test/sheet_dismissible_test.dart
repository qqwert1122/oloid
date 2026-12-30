import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oloid/oloid.dart';

void main() {
  Future<void> openSheet(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: OloidTheme.light(),
        home: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showOloidBottomSheet<void>(
                context,
                title: '제목',
                heightFactor: 0.7,
                builder: (_) => ListView(
                  children: [
                    for (var i = 0; i < 30; i++)
                      SizedBox(height: 40, child: Text('row $i')),
                  ],
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('본문을 당기면 본문만 손가락을 따라 내려온다', (tester) async {
    await openSheet(tester);
    final title = tester.getTopLeft(find.text('제목'));
    final row = tester.getTopLeft(find.text('row 0'));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('row 3')),
    );
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();
    expect(tester.getTopLeft(find.text('row 0')).dy, greaterThan(row.dy));
    expect(tester.getTopLeft(find.text('제목')), title);
    expect(find.byType(OloidSheetPullIndicator), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('제목'), findsOneWidget);
    expect(tester.getTopLeft(find.text('row 0')), row);
  });

  testWidgets('임계값을 넘겨 놓으면 닫힌다', (tester) async {
    await openSheet(tester);
    await tester.drag(find.text('row 3'), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('제목'), findsNothing);
  });

  testWidgets('시스템이 터치를 취소하면 닫지 않는다', (tester) async {
    await openSheet(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('row 3')),
    );
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 270));
    await tester.pump();
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(find.text('제목'), findsOneWidget);
  });

  testWidgets('손잡이를 끌면 시트가 따라 내려오고 진행 표시는 없다', (tester) async {
    await openSheet(tester);
    final title = tester.getTopLeft(find.text('제목'));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(OloidDragHandle)),
    );
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump();
    expect(tester.getTopLeft(find.text('제목')).dy, greaterThan(title.dy));
    expect(find.byType(OloidSheetPullIndicator), findsNothing);
    await gesture.moveBy(const Offset(0, 200));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('제목'), findsNothing);
  });

  testWidgets('스크롤이 없는 짧은 본문도 따라 내려오고 놓으면 닫힌다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: OloidTheme.light(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => OloidConfirmSheet.show(
              context,
              title: '삭제할까요?',
              confirmText: '삭제',
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final title = tester.getTopLeft(find.text('삭제할까요?'));
    final handle = tester.getTopLeft(find.byType(OloidDragHandle));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('삭제할까요?')),
    );
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();
    expect(
      tester.getTopLeft(find.text('삭제할까요?')).dy,
      greaterThan(title.dy + 20),
    );
    expect(tester.getTopLeft(find.byType(OloidDragHandle)), handle);
    await gesture.moveBy(const Offset(0, 100));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('삭제할까요?'), findsNothing);
  });

  testWidgets('키보드가 올라와도 시트가 상태 바를 덮지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
    await openSheet(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byType(OloidDragHandle)).dy,
      greaterThanOrEqualTo(59),
    );
    expect(find.text('제목').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
