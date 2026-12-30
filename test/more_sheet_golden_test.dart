@Tags(['golden'])
library;

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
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

  // Font Awesome은 pub 캐시의 패키지에서 읽는다.
  final config =
      jsonDecode(File('.dart_tool/package_config.json').readAsStringSync())
          as Map<String, dynamic>;
  final fontAwesome = (config['packages'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((p) => p['name'] == 'font_awesome_flutter');
  final fonts = Directory.fromUri(
    Uri.parse('${fontAwesome['rootUri']}/').resolve('lib/fonts/'),
  );
  for (final (family, file) in [
    ('FontAwesomeSolid', 'Solid-900'),
    ('FontAwesomeRegular', 'Regular-400'),
  ]) {
    final font = fonts.listSync().whereType<File>().firstWhere(
      (f) => f.path.contains(file),
    );
    await (FontLoader('packages/font_awesome_flutter/$family')
          ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync()))))
        .load();
  }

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
      await tester.pumpWidget(
        MaterialApp(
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
                          icon: FontAwesomeIcons.arrowUpFromBracket,
                          onTap: () {},
                        ),
                        const SizedBox(height: 8),
                        OloidMoreSwitch(
                          title: '추천에서 제외하기',
                          description: '기록은 목록에 그대로 남아요.',
                          value: true,
                          onChanged: (_) {},
                        ),
                        const SizedBox(height: 24),
                        const OloidMetadataCard(
                          items: [
                            OloidMetadataItem(
                              icon: FontAwesomeIcons.clock,
                              label: '작성일',
                              value: '2026. 12. 03',
                            ),
                            OloidMetadataItem(
                              icon: FontAwesomeIcons.penToSquare,
                              label: '수정일',
                              value: '2026. 12. 03',
                            ),
                            OloidMetadataItem(
                              icon: FontAwesomeIcons.font,
                              label: '글자 수',
                              value: '128',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(Navigator),
        matchesGoldenFile('goldens/more_sheet_${dark ? "dark" : "light"}.png'),
      );
    });
  }
}
