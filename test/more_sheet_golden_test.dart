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
    testWidgets('more sheet ${dark ? "dark" : "light"}', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? OloidTheme.dark() : OloidTheme.light(),
        home: Scaffold(
            body: Builder(
                builder: (context) => Center(
                      child: TextButton(
                          onPressed: () => showOloidMoreSheet<void>(
                                context,
                                builder: (_) => Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      OloidMoreAction(
                                          title: '공유하기',
                                          icon: Icons.ios_share_rounded,
                                          onTap: () {}),
                                      const SizedBox(height: 8),
                                      OloidMoreSwitch(
                                          title: '추천에서 제외하기',
                                          description: '기록은 목록에 그대로 남아요.',
                                          value: true,
                                          onChanged: (_) {}),
                                      const SizedBox(height: 24),
                                      const OloidMetadataCard(items: [
                                        OloidMetadataItem(
                                            icon: Icons.schedule,
                                            label: '작성일',
                                            value: '2026. 12. 03'),
                                        OloidMetadataItem(
                                            icon: Icons.edit_outlined,
                                            label: '수정일',
                                            value: '2026. 12. 03'),
                                        OloidMetadataItem(
                                            icon: Icons.text_fields,
                                            label: '글자 수',
                                            value: '128'),
                                      ]),
                                    ]),
                              ),
                          child: const Text('open')),
                    ))),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Navigator),
          matchesGoldenFile(
              'goldens/more_sheet_${dark ? "dark" : "light"}.png'));
    });
  }
}
