import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../tokens/colors.dart';
import '../tokens/tokens.dart';
import 'button.dart';

/// Apple 로그인 버튼. 어느 화면에서나 로고가 있는 검정 버튼으로 그린다.
///
/// 로그인 창을 여는 동안 [isLoading]을 켜고, 다른 버튼의 [onPressed]를 비운다.
class OloidAppleLoginButton extends StatelessWidget {
  const OloidAppleLoginButton({
    super.key,
    this.label = 'Apple로 계속하기',
    this.isLoading = false,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OloidButton(
    label: label,
    icon: isLoading
        ? const _Spinner(color: Colors.white)
        : const FaIcon(FontAwesomeIcons.apple, size: 18),
    color: Colors.black,
    // 기다리는 동안에도 어느 버튼을 눌렀는지 보이게 회색으로 바꾸지 않는다.
    onPressed: isLoading ? () {} : onPressed,
  );
}

/// Google 브랜드 가이드의 흰 바탕·회색 테두리 버튼. 회색 채움은 비활성처럼 보인다.
class OloidGoogleLoginButton extends StatelessWidget {
  const OloidGoogleLoginButton({
    super.key,
    this.label = 'Google로 계속하기',
    this.isLoading = false,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(OloidRadius.button),
        border: Border.all(
          color: dark ? const Color(0xFF8E918F) : const Color(0xFF747775),
        ),
      ),
      child: OloidButton(
        label: label,
        icon: isLoading
            ? _Spinner(color: OloidColors.of(context).textSecondary)
            : const OloidGoogleLogo(size: 16),
        variant: OloidButtonVariant.secondary,
        color: dark ? const Color(0xFF131314) : Colors.white,
        onPressed: isLoading ? () {} : onPressed,
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 16,
    child: CircularProgressIndicator(strokeWidth: 2, color: color),
  );
}

/// 네 가지 색의 Google 로고.
class OloidGoogleLogo extends StatelessWidget {
  const OloidGoogleLogo({super.key, this.size = 16});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: const CustomPaint(painter: _GoogleLogoPainter()),
  );
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = s * 0.2;
    final r = (s - stroke) / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: r);
    double rad(double degrees) => degrees * math.pi / 180;
    void arc(Color color, double from, double to) => canvas.drawArc(
      rect,
      rad(from),
      rad(to - from),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    // 0도는 3시 방향, 시계 방향으로 커진다. 오른쪽 위(-40~0도)가 G의 열린 곳이다.
    arc(_blue, 0, 45);
    arc(_green, 45, 135);
    arc(_yellow, 135, 215);
    arc(_red, 215, 320);
    canvas.drawRect(
      Rect.fromLTRB(
        center.dx,
        center.dy - stroke / 2,
        center.dx + r + stroke / 2,
        center.dy + stroke / 2,
      ),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(_GoogleLogoPainter oldDelegate) => false;
}
