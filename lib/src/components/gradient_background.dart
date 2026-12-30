import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 화면 배경으로 쓰는 메쉬 그라디언트.
///
/// 색은 왼위, 오른위, 왼아래, 오른아래 순서다. 마주 보는 모서리에 보색을 두지
/// 않아 가운데가 회색으로 죽지 않는다. 다크 모드에서는 같은 색조의 어두운 색을 쓴다.
/// 고른 배경을 저장할 때는 [name]을 쓰므로 이름을 바꾸지 않는다.
enum OloidGradient {
  /// 인스타그램.
  instagram(
    '인스타그램',
    light: [
      Color(0xFFCDBDF4),
      Color(0xFFF8B8D6),
      Color(0xFFFFE6A6),
      Color(0xFFFFC6A6),
    ],
    dark: [
      Color(0xFF3A3262),
      Color(0xFF5C3050),
      Color(0xFF5E4A2A),
      Color(0xFF603A30),
    ],
  ),

  /// 선셋.
  sunset(
    '선셋',
    light: [
      Color(0xFFFFE4AC),
      Color(0xFFFFCCAA),
      Color(0xFFF0BED8),
      Color(0xFFD2BFEE),
    ],
    dark: [
      Color(0xFF5E4628),
      Color(0xFF603C30),
      Color(0xFF503246),
      Color(0xFF3C345A),
    ],
  ),

  /// 캔디.
  candy(
    '캔디',
    light: [
      Color(0xFFFFC8DC),
      Color(0xFFE4CCF6),
      Color(0xFFC6ECDF),
      Color(0xFFC2E2F4),
    ],
    dark: [
      Color(0xFF5A3848),
      Color(0xFF4A385E),
      Color(0xFF2E5048),
      Color(0xFF2E4A60),
    ],
  ),

  /// 오션.
  ocean(
    '오션',
    light: [
      Color(0xFFC2D4F8),
      Color(0xFFBCE4F1),
      Color(0xFFC0ECDF),
      Color(0xFFADCDF0),
    ],
    dark: [
      Color(0xFF2C3E68),
      Color(0xFF24505E),
      Color(0xFF234E44),
      Color(0xFF22406C),
    ],
  ),

  /// 오로라.
  aurora(
    '오로라',
    light: [
      Color(0xFFCCF0C9),
      Color(0xFFBCEADF),
      Color(0xFFF6CDE1),
      Color(0xFFC9D4F8),
    ],
    dark: [
      Color(0xFF2C5038),
      Color(0xFF24504C),
      Color(0xFF5A3648),
      Color(0xFF34396A),
    ],
  );

  const OloidGradient(this.label, {required this.light, required this.dark});

  /// 고르는 화면과 스크린리더에 쓰는 이름.
  final String label;
  final List<Color> light;
  final List<Color> dark;

  List<Color> corners(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  /// 한 가지 색이 필요한 곳(머리의 fade, 글자 대비 계산)에 쓰는 평균색.
  Color average(Brightness brightness) {
    final [a, b, c, d] = corners(brightness);
    return _Oklab.lerp2d(a, b, c, d, 0.5, 0.5);
  }
}

/// [gradient]를 깐 면. 화면 배경과 동그란 견본([BoxShape.circle])에 함께 쓴다.
/// 색이 바뀌면 부드럽게 넘어간다.
///
/// 화면 배경으로 쓸 때는 배경이 투명한 `Scaffold`를 [child]로 넣는다. `Scaffold`
/// 안에 깔면 키보드가 올라올 때 함께 줄어, 키보드의 둥근 모서리 뒤가 비어 보인다.
class OloidGradientBackground extends StatelessWidget {
  const OloidGradientBackground({
    super.key,
    required this.gradient,
    this.shape = BoxShape.rectangle,
    this.child,
  });

  final OloidGradient gradient;
  final BoxShape shape;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final fill = AnimatedSwitcher(
      duration: OloidMotion.standard,
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: CustomPaint(
        key: ValueKey((gradient, brightness)),
        painter: _MeshGradientPainter(gradient.corners(brightness)),
        child: const SizedBox.expand(),
      ),
    );
    final surface = Stack(
      children: [
        Positioned.fill(child: fill),
        ?child,
      ],
    );
    return shape == BoxShape.circle
        ? ClipOval(child: surface)
        : ClipRect(child: surface);
  }
}

/// 네 모서리 색을 Oklab에서 쌍선형 보간해 촘촘한 삼각형 메쉬로 칠한다.
/// 선형 RGB 보간보다 중간색이 밝고 맑게 유지된다.
class _MeshGradientPainter extends CustomPainter {
  _MeshGradientPainter(this.corners);

  final List<Color> corners;

  static const _columns = 12;
  static const _rows = 20;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final [topLeft, topRight, bottomLeft, bottomRight] = corners;
    final positions = <Offset>[];
    final colors = <Color>[];
    for (var row = 0; row <= _rows; row++) {
      final v = row / _rows;
      for (var column = 0; column <= _columns; column++) {
        final u = column / _columns;
        positions.add(Offset(u * size.width, v * size.height));
        colors.add(
          _Oklab.lerp2d(topLeft, topRight, bottomLeft, bottomRight, u, v),
        );
      }
    }
    final indices = <int>[];
    for (var row = 0; row < _rows; row++) {
      for (var column = 0; column < _columns; column++) {
        final i = row * (_columns + 1) + column;
        final below = i + _columns + 1;
        indices.addAll([i, i + 1, below, i + 1, below + 1, below]);
      }
    }
    final vertices = ui.Vertices(
      VertexMode.triangles,
      positions,
      colors: colors,
      indices: indices,
    );
    canvas.drawVertices(vertices, BlendMode.dst, Paint());
    vertices.dispose();
  }

  @override
  bool shouldRepaint(_MeshGradientPainter oldDelegate) =>
      oldDelegate.corners != corners;
}

/// sRGB ↔ Oklab 변환. 지각적으로 고른 보간에만 쓴다.
abstract final class _Oklab {
  static Color lerp2d(
    Color topLeft,
    Color topRight,
    Color bottomLeft,
    Color bottomRight,
    double u,
    double v,
  ) {
    final a = _toLab(topLeft);
    final b = _toLab(topRight);
    final c = _toLab(bottomLeft);
    final d = _toLab(bottomRight);
    double mix(int k) {
      final top = a[k] + (b[k] - a[k]) * u;
      final bottom = c[k] + (d[k] - c[k]) * u;
      return top + (bottom - top) * v;
    }

    return _fromLab(mix(0), mix(1), mix(2));
  }

  static double _toLinear(double c) =>
      c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

  static double _toGamma(double c) {
    final clamped = c.clamp(0.0, 1.0);
    return clamped <= 0.0031308
        ? clamped * 12.92
        : 1.055 * math.pow(clamped, 1 / 2.4) - 0.055;
  }

  static double _cbrt(double x) =>
      x < 0 ? -math.pow(-x, 1 / 3).toDouble() : math.pow(x, 1 / 3).toDouble();

  static List<double> _toLab(Color color) {
    final r = _toLinear(color.r);
    final g = _toLinear(color.g);
    final b = _toLinear(color.b);
    final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    return [
      0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
      1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
      0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
    ];
  }

  static Color _fromLab(double lightness, double a, double b) {
    final l = math.pow(lightness + 0.3963377774 * a + 0.2158037573 * b, 3);
    final m = math.pow(lightness - 0.1055613458 * a - 0.0638541728 * b, 3);
    final s = math.pow(lightness - 0.0894841775 * a - 1.2914855480 * b, 3);
    return Color.from(
      alpha: 1,
      red: _toGamma(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
      green: _toGamma(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
      blue: _toGamma(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s),
    );
  }
}
