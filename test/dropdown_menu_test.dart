import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oloid/oloid.dart';

void main() {
  Widget app({
    ThemeData? theme,
    bool enabled = true,
    ValueChanged<int?>? onChanged,
    bool icons = false,
  }) => MaterialApp(
    theme: theme ?? OloidTheme.light(),
    home: Scaffold(
      body: Center(
        child: OloidDropdownMenu<int>(
          value: 1,
          enabled: enabled,
          width: 160,
          trigger: const OloidDropdownTrigger(label: '선택'),
          items: [
            OloidDropdownMenuItem(
              value: 0,
              label: '첫째',
              icon: icons ? FontAwesomeIcons.star : null,
            ),
            const OloidDropdownMenuItem(value: 1, label: '둘째'),
          ],
          onChanged: onChanged,
        ),
      ),
    ),
  );

  testWidgets('selects a value and closes menu', (tester) async {
    int? selected;
    await tester.pumpWidget(app(onChanged: (value) => selected = value));
    await tester.tap(find.byType(OloidDropdownTrigger));
    await tester.pumpAndSettle();
    await tester.tap(find.text('첫째').last);
    await tester.pumpAndSettle();
    expect(selected, 0);
    expect(find.text('첫째').hitTestable(), findsNothing);
  });

  testWidgets('selected and unselected labels keep the same left edge', (
    tester,
  ) async {
    await tester.pumpWidget(app(onChanged: (_) {}));
    await tester.tap(find.byType(OloidDropdownTrigger));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('첫째').last).dx,
      tester.getTopLeft(find.text('둘째').last).dx,
    );
  });

  for (final disabledByCallback in [false, true]) {
    testWidgets(
      'disabled menu does not open (null callback: $disabledByCallback)',
      (tester) async {
        await tester.pumpWidget(
          app(
            enabled: disabledByCallback,
            onChanged: disabledByCallback ? null : (_) {},
          ),
        );
        await tester.tap(find.byType(OloidDropdownTrigger));
        await tester.pumpAndSettle();
        expect(find.text('첫째').hitTestable(), findsNothing);
      },
    );
  }

  for (final dark in [false, true]) {
    testWidgets('menu uses Oloid colors and renders icons (dark: $dark)', (
      tester,
    ) async {
      final colors = dark ? OloidColors.dark() : OloidColors.light();
      await tester.pumpWidget(
        app(
          theme: dark ? OloidTheme.dark() : OloidTheme.light(),
          onChanged: (_) {},
          icons: true,
        ),
      );
      await tester.tap(find.byType(OloidDropdownTrigger));
      await tester.pumpAndSettle();
      final label = tester.widget<Text>(find.text('첫째').last);
      expect(label.style!.color, colors.textPrimary);
      expect(
        find.byIcon(FontAwesomeIcons.star.data).hitTestable(),
        findsOneWidget,
      );
      final selected = find
          .ancestor(of: find.text('둘째').last, matching: find.byType(Container))
          .first;
      final decoration =
          tester.widget<Container>(selected).decoration! as BoxDecoration;
      expect(decoration.color, colors.backgroundSecondary);
      expect(tester.takeException(), isNull);
    });
  }
}
