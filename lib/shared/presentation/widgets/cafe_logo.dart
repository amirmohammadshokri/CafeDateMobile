import 'package:flutter/material.dart';

/// Two welcoming hands holding a heart, drawn as a scalable CafeDate mark.
class CafeLogo extends StatelessWidget {
  const CafeLogo({super.key, this.size = 48});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'کافه‌دیت؛ دو دست و یک قلب',
    image: true,
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _CafeLogoPainter()),
    ),
  );
}

class _CafeLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    canvas.drawCircle(
      const Offset(50, 50),
      49,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xffff7590), Color(0xffed3f67)],
        ).createShader(const Rect.fromLTWH(0, 0, 100, 100)),
    );
    final ink = Paint()
      ..color = const Color(0xfffffaf5)
      ..isAntiAlias = true;
    final heart = Path()
      ..moveTo(50, 51)
      ..cubicTo(45, 47, 33, 39, 33, 31)
      ..cubicTo(33, 21, 45, 18, 50, 27)
      ..cubicTo(55, 18, 67, 21, 67, 31)
      ..cubicTo(67, 39, 55, 47, 50, 51)
      ..close();
    canvas.drawPath(heart, ink);
    final hand = Path()
      ..moveTo(17, 66)
      ..lineTo(24, 79)
      ..lineTo(43, 69)
      ..cubicTo(48, 66, 49, 61, 46, 59)
      ..cubicTo(44, 57, 41, 58, 38, 59)
      ..lineTo(31, 62)
      ..cubicTo(28, 63, 26, 61, 25, 58)
      ..lineTo(19, 42)
      ..cubicTo(18, 39, 15, 38, 13, 40)
      ..cubicTo(11, 42, 12, 45, 13, 48)
      ..lineTo(17, 61)
      ..cubicTo(18, 63, 18, 64, 17, 66)
      ..close();
    canvas.drawPath(hand, ink);
    canvas.save();
    canvas.translate(100, 0);
    canvas.scale(-1, 1);
    canvas.drawPath(hand, ink);
    canvas.restore();
    final cuff = Paint()
      ..color = const Color(0xff4a1730)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(19, 67), const Offset(25, 77), cuff);
    canvas.drawLine(const Offset(81, 67), const Offset(75, 77), cuff);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
