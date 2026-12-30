import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:oloid/oloid.dart';

/// Oloid 디자인을 한 웹페이지에서 보는 쇼케이스.
///
/// 화면을 새로 그리지 않고 패키지의 [OloidGallery]를 그대로 띄운다.
/// 컴포넌트나 카탈로그를 고치면 이 페이지에도 바로 반영된다.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await OloidGlass.ensureInitialized();
  runApp(const OloidShowcaseApp());
}

/// 쇼케이스에서 바꿔 볼 수 있는 브랜드 색.
const _brandColors = <(String, Color)>[
  ('기본', OloidColors.defaultPrimary),
  ('블루', Color(0xFF3B82F6)),
  ('틸', Color(0xFF14B8A6)),
  ('그린', Color(0xFF22C55E)),
  ('오렌지', Color(0xFFF97316)),
  ('핑크', Color(0xFFEC4899)),
];

/// 넓은 화면에서 갤러리를 담는 휴대폰 프레임 크기(iPhone 14 기준 논리 크기).
const _deviceSize = Size(390, 844);
const _deviceInsets = EdgeInsets.only(top: 20, bottom: 16);

/// 이보다 좁으면 프레임 없이 갤러리 하나만 전체 화면으로 보여준다.
const _wideBreakpoint = 880.0;

/// 웹에서 마우스 드래그로도 스크롤·당겨 닫기를 해 볼 수 있게 한다.
class _AllPointerScrollBehavior extends MaterialScrollBehavior {
  const _AllPointerScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}

class OloidShowcaseApp extends StatefulWidget {
  const OloidShowcaseApp({super.key});

  @override
  State<OloidShowcaseApp> createState() => _OloidShowcaseAppState();
}

class _OloidShowcaseAppState extends State<OloidShowcaseApp> {
  Color _primary = OloidColors.defaultPrimary;
  bool _dark = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _wideBreakpoint;
        if (!wide) {
          // 좁은 화면(모바일 브라우저): 실제 앱처럼 갤러리 하나만 띄운다.
          return MaterialApp(
            title: 'Oloid',
            navigatorObservers: [OloidGlass.observer],
            debugShowCheckedModeBanner: false,
            scrollBehavior: const _AllPointerScrollBehavior(),
            theme: OloidTheme.light(primary: _primary),
            darkTheme: OloidTheme.dark(primary: _primary),
            themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
            home: OloidGallery(
              onToggleTheme: () => setState(() => _dark = !_dark),
            ),
          );
        }

        // 넓은 화면: 라이트·다크 프레임을 나란히 둔다.
        // 각 프레임은 자기 MaterialApp(Navigator·Overlay)을 가지므로 시트·토스트·
        // 사진 뷰어가 프레임 안에서 열린다. 바깥 앱은 Navigator를 만들지 않도록
        // builder에서 child를 버리고 페이지를 직접 그린다(토스트가 rootOverlay를
        // 찾을 때 바깥으로 새지 않게 하기 위함).
        return MaterialApp(
          title: 'Oloid',
          navigatorObservers: [OloidGlass.observer],
          debugShowCheckedModeBanner: false,
          theme: OloidTheme.light(primary: _primary),
          builder: (context, _) => _WideShowcase(
            primary: _primary,
            onPrimaryChanged: (color) => setState(() => _primary = color),
          ),
        );
      },
    );
  }
}

class _WideShowcase extends StatelessWidget {
  const _WideShowcase({required this.primary, required this.onPrimaryChanged});

  final Color primary;
  final ValueChanged<Color> onPrimaryChanged;

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    return Material(
      color: c.backgroundSecondary,
      child: Column(
        children: [
          _Header(primary: primary, onPrimaryChanged: onPrimaryChanged),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // 세로가 짧은 창에서도 프레임 전체가 보이도록 비율을 유지해 줄인다.
                const labelHeight = 36.0;
                const vPad = 24.0 * 2;
                final available = constraints.maxHeight - labelHeight - vPad;
                final scale = (available / _deviceSize.height).clamp(0.5, 1.0);
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 24,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DeviceFrame(
                            label: '라이트',
                            scale: scale,
                            theme: OloidTheme.light(primary: primary),
                          ),
                          const SizedBox(width: 40),
                          _DeviceFrame(
                            label: '다크',
                            scale: scale,
                            theme: OloidTheme.dark(primary: primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.primary, required this.onPrimaryChanged});

  final Color primary;
  final ValueChanged<Color> onPrimaryChanged;

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    return Container(
      color: c.background,
      padding: const EdgeInsets.fromLTRB(32, 20, 32, 16),
      child: Row(
        children: [
          Text(
            'Oloid',
            style: OloidTypography.title.copyWith(color: c.textPrimary),
          ),
          const SizedBox(width: OloidSpacing.s3),
          Expanded(
            child: Text(
              'LuceForge 공용 디자인 시스템 · 실제 Flutter 위젯으로 렌더링',
              overflow: TextOverflow.ellipsis,
              style: OloidTypography.caption.copyWith(color: c.textSecondary),
            ),
          ),
          const SizedBox(width: OloidSpacing.s4),
          Text(
            '브랜드 색',
            style: OloidTypography.caption.copyWith(color: c.textSecondary),
          ),
          const SizedBox(width: OloidSpacing.s3),
          for (final (name, color) in _brandColors)
            Padding(
              padding: const EdgeInsets.only(left: OloidSpacing.s2),
              child: _ColorDot(
                name: name,
                color: color,
                selected: color.toARGB32() == primary.toARGB32(),
                onTap: () => onPrimaryChanged(color),
              ),
            ),
        ],
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.name,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    // 바깥 앱에는 Overlay가 없으므로 Tooltip 대신 Semantics로 이름을 붙인다.
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 28,
            height: 28,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? c.textPrimary : Colors.transparent,
                width: 2,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        ),
      ),
    );
  }
}

/// 갤러리를 휴대폰 크기로 띄우는 프레임.
class _DeviceFrame extends StatelessWidget {
  const _DeviceFrame({
    required this.label,
    required this.scale,
    required this.theme,
  });

  final String label;
  final double scale;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    final outer = MediaQuery.of(context);
    return Column(
      children: [
        SizedBox(
          height: 36,
          child: Text(
            label,
            style: OloidTypography.body.copyWith(
              color: c.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(
          width: _deviceSize.width * scale,
          height: _deviceSize.height * scale,
          child: FittedBox(
            child: Container(
              width: _deviceSize.width,
              height: _deviceSize.height,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(44),
                border: Border.all(color: const Color(0xFF1C1C1E), width: 6),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 32,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(38),
                // 시트 높이·SafeArea가 브라우저 창이 아니라 프레임 기준이 되게 한다.
                child: MediaQuery(
                  data: outer.copyWith(
                    size: _deviceSize,
                    padding: _deviceInsets,
                    viewPadding: _deviceInsets,
                    viewInsets: EdgeInsets.zero,
                  ),
                  child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    scrollBehavior: const _AllPointerScrollBehavior(),
                    theme: theme,
                    home: const OloidGallery(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
