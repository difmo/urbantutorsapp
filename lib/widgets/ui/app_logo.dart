import 'package:flutter/material.dart';

/// The "ut" mark from the app icon, drawn as shapes so it is sharp at any size.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(size: Size.square(size), painter: const _Mark()),
      );
}

class _Mark extends CustomPainter {
  const _Mark();

  // The app icon's own colours.
  static const _teal = Color(0xFF0F7278);
  static const _cream = Color(0xFFFFE3C2);

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 100 x 100 grid.
    canvas.scale(size.width / 100, size.height / 100);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 100, 100), const Radius.circular(24)),
      Paint()..color = _teal,
    );
    canvas.drawPath(
      Path()
        // "u", whose right side carries on up as the stem of the "t"
        ..moveTo(24, 40)
        ..lineTo(24, 60.5)
        ..arcToPoint(const Offset(59, 60.5),
            radius: const Radius.circular(17.5), clockwise: false)
        ..lineTo(59, 24.5)
        // bar of the "t"
        ..moveTo(47.5, 40)
        ..lineTo(77, 40),
      Paint()
        ..color = _cream
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Mark oldDelegate) => false;
}
