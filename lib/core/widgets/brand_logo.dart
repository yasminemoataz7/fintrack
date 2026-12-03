import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// "FinTrack" wordmark with a hand-drawn underline.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'Fin', style: TextStyle(color: ink)),
              const TextSpan(text: 'Track', style: TextStyle(color: AppColors.mint)),
            ],
          ),
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            height: 1,
          ),
        ),
        SizedBox(height: size * 0.15),
        Swoosh(width: size * 3.6, color: ink),
      ],
    );
  }
}

/// Curved underline used under the logo and highlighted words.
class Swoosh extends StatelessWidget {
  const Swoosh({
    super.key,
    required this.width,
    required this.color,
    this.strokeWidth = 2.2,
  });

  final double width;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(width, width * 0.08 + strokeWidth * 2),
        painter: _SwooshPainter(color, strokeWidth),
      );
}

class _SwooshPainter extends CustomPainter {
  _SwooshPainter(this.color, this.strokeWidth);

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(strokeWidth, size.height * 0.75)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.05,
        size.width - strokeWidth,
        size.height * 0.55,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SwooshPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}
