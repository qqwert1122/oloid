import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oloid/oloid.dart';

void main() {
  Widget app(Widget child, VoidCallback dismiss) => MaterialApp(
    home: Scaffold(
      body: OloidPullDownDismissSheetBody(onDismiss: dismiss, child: child),
    ),
  );

  testWidgets('bouncing: arms while held, closes only on release', (
    tester,
  ) async {
    var dismissed = 0;
    await tester.pumpWidget(
      app(
        ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: const [SizedBox(height: 1200)],
        ),
        () => dismissed++,
      ),
    );
    final gesture = await tester.startGesture(const Offset(200, 200));
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 220));
    await tester.pump();
    expect(find.byIcon(FontAwesomeIcons.chevronDown.data), findsOneWidget);
    expect(dismissed, 0);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(dismissed, 1);
    expect(find.byIcon(FontAwesomeIcons.chevronDown.data), findsNothing);
  });

  testWidgets('pulling back below threshold keeps sheet open after bounce', (
    tester,
  ) async {
    var dismissed = 0;
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app(
        ListView(
          controller: controller,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: const [SizedBox(height: 1200)],
        ),
        () => dismissed++,
      ),
    );
    final gesture = await tester.startGesture(const Offset(200, 200));
    await gesture.moveBy(const Offset(0, 30));
    for (var i = 0; i < 40 && controller.offset > -85; i++) {
      await gesture.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(controller.offset, lessThan(-72));
    for (var i = 0; i < 20 && controller.offset <= -30; i++) {
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(controller.offset, greaterThan(-72));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(dismissed, 0);
    expect(find.byIcon(FontAwesomeIcons.chevronDown.data), findsNothing);
  });

  testWidgets('scrolling in middle does not arm dismissal', (tester) async {
    var dismissed = 0;
    final controller = ScrollController(initialScrollOffset: 500);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app(
        ListView(
          controller: controller,
          physics: const BouncingScrollPhysics(),
          children: const [SizedBox(height: 1800)],
        ),
        () => dismissed++,
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(dismissed, 0);
    expect(find.byIcon(FontAwesomeIcons.chevronDown.data), findsNothing);
  });

  testWidgets('clamping accumulates overscroll and waits for release', (
    tester,
  ) async {
    var dismissed = 0;
    await tester.pumpWidget(
      app(
        ListView(
          physics: const ClampingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: const [SizedBox(height: 1200)],
        ),
        () => dismissed++,
      ),
    );
    final gesture = await tester.startGesture(const Offset(200, 200));
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 100));
    await tester.pump();
    expect(dismissed, 0);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(dismissed, 1);
  });

  testWidgets('static content stays in place, ignores horizontal drag', (
    tester,
  ) async {
    var dismissed = 0;
    await tester.pumpWidget(
      app(
        const SizedBox.expand(child: Center(child: Text('body'))),
        () => dismissed++,
      ),
    );
    final position = tester.getTopLeft(find.text('body'));
    await tester.drag(find.text('body'), const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(dismissed, 0);
    final gesture = await tester.startGesture(const Offset(200, 200));
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 100));
    await tester.pump();
    expect(tester.getTopLeft(find.text('body')), position);
    expect(dismissed, 0);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(dismissed, 1);
  });

  testWidgets('pull gesture stays out of semantics, content is not merged', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Column(children: [Text('title'), Text('caption'), TextField()]),
        () {},
      ),
    );
    final title = tester.getSemantics(find.text('title'));
    final caption = tester.getSemantics(find.text('caption'));
    final field = tester.getSemantics(find.byType(EditableText));
    expect({title.id, caption.id, field.id}, hasLength(3));
    for (final node in [title, caption, field]) {
      expect(
        node,
        isSemantics(hasScrollUpAction: false, hasScrollDownAction: false),
      );
    }
    expect(title.label, 'title');
    expect(field.label, isEmpty);
  });
}
