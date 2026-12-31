import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oloid/oloid.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: OloidTheme.light(),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pumpAndSettle();
  }

  void install(String version) => PackageInfo.setMockInitialValues(
    appName: 'app',
    packageName: 'app',
    version: version,
    buildNumber: '7',
    buildSignature: '',
  );

  testWidgets('콜백을 준 항목만 나오고, 버전은 설치된 앱에서 읽는다', (tester) async {
    install('3.2.1');
    final tapped = <String>[];
    bool? analytics;
    await pump(
      tester,
      OloidAppInfoSection(
        onAnalyticsChanged: (value) => analytics = value,
        onReview: () => tapped.add('review'),
        onContact: () => tapped.add('contact'),
        onTerms: () => tapped.add('terms'),
        onPrivacy: () => tapped.add('privacy'),
      ),
    );
    for (final title in ['별점 5점 남기기', '문의하기', '이용약관', '개인정보처리방침']) {
      await tester.tap(find.text(title));
    }
    expect(tapped, ['review', 'contact', 'terms', 'privacy']);
    await tester.tap(find.byType(Switch));
    expect(analytics, isTrue);
    expect(find.text('3.2.1'), findsOneWidget);
  });

  testWidgets('아무것도 주지 않으면 버전만 나온다', (tester) async {
    install('1.0.0');
    await pump(tester, const OloidAppInfoSection());
    expect(find.byType(OloidSettingRow), findsOneWidget);
    expect(find.text('버전'), findsOneWidget);
    expect(find.text('1.0.0'), findsOneWidget);
  });
}
