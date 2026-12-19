import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oloid/oloid.dart';

/// Dart 토큰을 일반 웹(HTML/CSS)용 CSS 변수로 옮긴 `css/oloid-tokens.css`가
/// 최신인지 확인한다. 토큰을 바꾼 뒤에는 골든과 같은 방법으로 갱신한다.
///
///   flutter test --update-goldens test/web_tokens_test.dart
///
/// 값은 모두 이 파일이 Dart 상수에서 읽어 쓰므로 CSS에 숫자를 손으로 옮기지 않는다.
/// 새 토큰을 추가했다면 아래 목록에 이름만 더한다.
const _outputPath = 'css/oloid-tokens.css';

String _kebab(String camel) => camel.replaceAllMapped(
      RegExp('[A-Z]'),
      (m) => '-${m[0]!.toLowerCase()}',
    );

String _px(double v) => v == v.roundToDouble() ? '${v.toInt()}px' : '${v}px';

String _num(double v) => v == v.roundToDouble()
    ? '${v.toInt()}'
    : v.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '');

String _color(Color c) {
  final argb = c.toARGB32();
  final a = (argb >> 24) & 0xFF;
  final r = (argb >> 16) & 0xFF;
  final g = (argb >> 8) & 0xFF;
  final b = argb & 0xFF;
  String hex(int v) => v.toRadixString(16).padLeft(2, '0');
  if (a == 0xFF) return '#${hex(r)}${hex(g)}${hex(b)}';
  return 'rgb($r $g $b / ${_num(a / 255)})';
}

Map<String, Color> _colors(OloidColors c) => {
      // primary는 브랜드 색이라 테마와 무관하게 :root 한 곳에서만 정한다.
      'background': c.background,
      'backgroundSecondary': c.backgroundSecondary,
      'surface': c.surface,
      'textPrimary': c.textPrimary,
      'textSecondary': c.textSecondary,
      'border': c.border,
      'shadow': c.shadow,
      'divider': c.divider,
      'person': c.person,
      'location': c.location,
      'date': c.date,
      'favorite': c.favorite,
      'danger': c.danger,
      'todo': c.todo,
      'positive': c.positive,
      'warning': c.warning,
      'aiGradientStart': c.aiGradientStart,
      'aiGradientMid': c.aiGradientMid,
      'aiGradientEnd': c.aiGradientEnd,
      'aiBorder': c.aiBorder,
      'aiInset': c.aiInset,
    };

const _radius = {
  'xs': OloidRadius.xs,
  'chip': OloidRadius.chip,
  'control': OloidRadius.control,
  'card': OloidRadius.card,
  'button': OloidRadius.button,
  'sheet': OloidRadius.sheet,
  'pill': OloidRadius.pill,
  'dialog': OloidRadius.dialog,
};

const _spacing = {
  's1': OloidSpacing.s1,
  's2': OloidSpacing.s2,
  's3': OloidSpacing.s3,
  's4': OloidSpacing.s4,
  's5': OloidSpacing.s5,
  's6': OloidSpacing.s6,
  's8': OloidSpacing.s8,
  'screen': OloidSpacing.screen,
  'row': OloidSpacing.row,
  'sheet': OloidSpacing.sheet,
  'indent': OloidSpacing.indent,
};

const _iconSize = {
  'metadata': OloidIconSize.metadata,
  'row': OloidIconSize.row,
  'nav': OloidIconSize.nav,
  'picker': OloidIconSize.picker,
};

const _motion = {
  'fast': OloidMotion.fast,
  'standard': OloidMotion.standard,
  'shimmer': OloidMotion.shimmer,
  'number': OloidMotion.number,
  'toast': OloidMotion.toast,
};

const _type = {
  'largeTitle': OloidTypography.largeTitle,
  'title': OloidTypography.title,
  'subTitle': OloidTypography.subTitle,
  'headline': OloidTypography.headline,
  'body': OloidTypography.body,
  'bodyStrong': OloidTypography.bodyStrong,
  'input': OloidTypography.input,
  'caption': OloidTypography.caption,
  'captionStrong': OloidTypography.captionStrong,
  'tab': OloidTypography.tab,
  'button': OloidTypography.button,
};

String generateTokensCss() {
  final b = StringBuffer()
    ..writeln('/* 자동 생성 파일: 직접 고치지 않는다.')
    ..writeln(' * 원본은 lib/src/tokens/*.dart이고, test/web_tokens_test.dart가 만든다.')
    ..writeln(
        ' * 갱신: flutter test --update-goldens test/web_tokens_test.dart */')
    ..writeln();

  // Pretendard는 저장소의 fonts/를 그대로 쓴다(css/와 fonts/가 형제 폴더).
  for (final (name, weight) in [
    ('Light', 300),
    ('Regular', 400),
    ('Bold', 700),
    ('ExtraBold', 800),
  ]) {
    b
      ..writeln('@font-face {')
      ..writeln('  font-family: "Pretendard";')
      ..writeln(
          '  src: url("../fonts/Pretendard-$name.otf") format("opentype");')
      ..writeln('  font-weight: $weight;')
      ..writeln('  font-style: normal;')
      ..writeln('  font-display: swap;')
      ..writeln('}');
  }
  b.writeln();

  b
    ..writeln(':root {')
    ..writeln('  --oloid-primary: ${_color(OloidColors.defaultPrimary)};')
    ..writeln(
        '  --oloid-font-family: "Pretendard", -apple-system, BlinkMacSystemFont, "Apple SD Gothic Neo", "Noto Sans KR", sans-serif;');
  for (final e in _radius.entries) {
    b.writeln('  --oloid-radius-${_kebab(e.key)}: ${_px(e.value)};');
  }
  for (final e in _spacing.entries) {
    b.writeln('  --oloid-space-${_kebab(e.key)}: ${_px(e.value)};');
  }
  for (final e in _iconSize.entries) {
    b.writeln('  --oloid-icon-${_kebab(e.key)}: ${_px(e.value)};');
  }
  for (final e in _motion.entries) {
    b.writeln(
        '  --oloid-motion-${_kebab(e.key)}: ${e.value.inMilliseconds}ms;');
  }
  b.writeln('  --oloid-motion-enter: cubic-bezier(0.215, 0.61, 0.355, 1);');
  for (final e in _type.entries) {
    final s = e.value;
    final n = _kebab(e.key);
    b
      ..writeln('  --oloid-text-$n-size: ${_px(s.fontSize!)};')
      ..writeln('  --oloid-text-$n-weight: ${s.fontWeight!.value};')
      ..writeln(
          '  --oloid-text-$n-line-height: ${s.height == null ? 'normal' : _num(s.height!)};');
  }
  b
    ..writeln('}')
    ..writeln();

  void theme(String selector, OloidColors c, String scheme,
      {String indent = ''}) {
    b.writeln('$indent$selector {');
    b.writeln('$indent  color-scheme: $scheme;');
    for (final e in _colors(c).entries) {
      b.writeln('$indent  --oloid-${_kebab(e.key)}: ${_color(e.value)};');
    }
    b.writeln('$indent}');
  }

  // 기본은 라이트, 시스템이 다크면 다크. data-oloid-theme으로 어느 요소에서든
  // 강제할 수 있다(페이지 일부만 다크로 보여줄 때).
  theme(':root, [data-oloid-theme="light"]', OloidColors.light(), 'light');
  b.writeln();
  b.writeln('@media (prefers-color-scheme: dark) {');
  theme(':root:not([data-oloid-theme="light"])', OloidColors.dark(), 'dark',
      indent: '  ');
  b
    ..writeln('}')
    ..writeln();
  theme('[data-oloid-theme="dark"]', OloidColors.dark(), 'dark');
  b.writeln();

  // 타이포그래피 유틸리티. 색은 넣지 않는다(Dart 토큰과 같은 원칙).
  for (final n in _type.keys.map(_kebab)) {
    b
      ..writeln('.oloid-text-$n {')
      ..writeln('  font-family: var(--oloid-font-family);')
      ..writeln('  font-size: var(--oloid-text-$n-size);')
      ..writeln('  font-weight: var(--oloid-text-$n-weight);')
      ..writeln('  line-height: var(--oloid-text-$n-line-height);')
      ..writeln('  letter-spacing: 0;')
      ..writeln('}');
  }
  return b.toString();
}

void main() {
  test('css/oloid-tokens.css matches Dart tokens', () {
    final generated = generateTokensCss();
    final file = File(_outputPath);
    if (autoUpdateGoldenFiles) {
      file.writeAsStringSync(generated);
      return;
    }
    expect(
      file.existsSync() ? file.readAsStringSync() : '',
      generated,
      reason: '토큰이 바뀌었다. '
          'flutter test --update-goldens test/web_tokens_test.dart 로 갱신한다.',
    );
  });
}
