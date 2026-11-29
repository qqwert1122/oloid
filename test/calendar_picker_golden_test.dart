@Tags(['golden'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oloid/oloid.dart';

Future<void> _loadFonts() async {
  final pretendard = FontLoader(OloidTypography.fontFamily);
  for (final name in ['Light', 'Regular', 'Bold', 'ExtraBold']) {
    final bytes = File('fonts/Pretendard-$name.otf').readAsBytesSync();
    pretendard.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await pretendard.load();

  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);
  for (final dark in [false, true]) {
    testWidgets('calendar range ${dark ? "dark" : "light"}', (tester) async {
      tester.view.physicalSize = const Size(390, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? OloidTheme.dark() : OloidTheme.light(),
        home: Scaffold(
            body: Center(
                child: Padding(
          padding: const EdgeInsets.all(16),
          child: OloidCalendarPicker(
            firstDay: DateTime(2026, 4, 1),
            lastDay: DateTime(2026, 5, 31),
            initialRange: DateTimeRange(
                start: DateTime(2026, 4, 10), end: DateTime(2026, 4, 20)),
            rangeSelectionEnabled: true,
            showTimePicker: true,
            onConfirmed: (_) {},
            onClose: () {},
          ),
        ))),
      ));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile(
              'goldens/calendar_range_${dark ? "dark" : "light"}.png'));
    });
  }
}
