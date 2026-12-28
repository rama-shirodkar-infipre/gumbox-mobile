import 'package:flutter/material.dart';

/// CustomPainter rendering the exact 17 stroke SVG icon paths from Gumbox_UI_Source.
class GumboxIcon extends StatelessWidget {
  const GumboxIcon(
    this.name, {
    super.key,
    this.size = 21,
    this.color = const Color(0xFF202821),
    this.strokeWidth = 1.7,
  });

  final String name;
  final double size;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SvgPathPainter(
          name: name.toLowerCase(),
          color: color,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _SvgPathPainter extends CustomPainter {
  const _SvgPathPainter({
    required this.name,
    required this.color,
    required this.strokeWidth,
  });

  final String name;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;
    canvas.save();
    canvas.scale(sx, sy);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = _buildPath(name);
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  Path _buildPath(String key) {
    switch (key) {
      case 'home':
        return Path()
          ..moveTo(3, 10)
          ..lineTo(12, 3)
          ..lineTo(21, 10)
          ..lineTo(21, 20)
          ..lineTo(3, 20)
          ..close()
          ..moveTo(9, 20)
          ..lineTo(9, 13)
          ..lineTo(15, 13)
          ..lineTo(15, 20);
      case 'pin':
        return Path()
          ..moveTo(20, 10)
          ..cubicTo(20, 15, 12, 20, 12, 20)
          ..cubicTo(12, 20, 4, 15, 4, 10)
          ..arcToPoint(const Offset(20, 10), radius: const Radius.circular(8))
          ..moveTo(12, 10)
          ..lineTo(12.01, 10);
      case 'ac':
        return Path()
          ..moveTo(12, 2)
          ..lineTo(12, 22)
          ..moveTo(3, 7)
          ..lineTo(21, 17)
          ..moveTo(3, 17)
          ..lineTo(21, 7)
          ..moveTo(9, 4)
          ..lineTo(12, 7)
          ..lineTo(15, 4)
          ..moveTo(9, 20)
          ..lineTo(12, 17)
          ..lineTo(15, 20);
      case 'power':
      case 'electrical':
        return Path()
          ..moveTo(13, 2)
          ..lineTo(4, 14)
          ..lineTo(11, 14)
          ..lineTo(10, 22)
          ..lineTo(20, 10)
          ..lineTo(13, 10)
          ..close();
      case 'water':
      case 'plumbing':
        return Path()
          ..moveTo(12, 2)
          ..cubicTo(12, 2, 19, 10, 19, 15)
          ..arcToPoint(
            const Offset(5, 15),
            radius: const Radius.circular(7),
          )
          ..cubicTo(5, 10, 12, 2, 12, 2)
          ..moveTo(8, 15)
          ..arcToPoint(
            const Offset(12, 19),
            radius: const Radius.circular(4),
            clockwise: false,
          );
      case 'clean':
      case 'cleaning':
        return Path()
          ..moveTo(12, 2)
          ..lineTo(14.4, 9.6)
          ..lineTo(22, 12)
          ..lineTo(14.4, 14.4)
          ..lineTo(12, 22)
          ..lineTo(9.6, 14.4)
          ..lineTo(2, 12)
          ..lineTo(9.6, 9.6)
          ..close();
      case 'tools':
      case 'carpentry':
        return Path()
          ..moveTo(20, 4)
          ..lineTo(16, 8)
          ..lineTo(17, 11)
          ..lineTo(20, 12)
          ..lineTo(23, 9)
          ..moveTo(5, 20)
          ..lineTo(12, 13)
          ..moveTo(3, 19)
          ..lineTo(5, 21)
          ..lineTo(13, 13)
          ..arcToPoint(
            const Offset(22, 9),
            radius: const Radius.circular(6),
            clockwise: false,
          )
          ..moveTo(3, 19)
          ..lineTo(11, 11)
          ..arcToPoint(
            const Offset(19, 3),
            radius: const Radius.circular(6),
          );
      case 'paint':
      case 'painting':
        return Path()
          ..addRect(const Rect.fromLTWH(4, 3, 14, 6))
          ..moveTo(18, 6)
          ..lineTo(21, 6)
          ..lineTo(21, 12)
          ..lineTo(12, 12)
          ..lineTo(12, 15)
          ..addRect(const Rect.fromLTWH(10, 15, 4, 6));
      case 'pest':
        return Path()
          ..moveTo(8, 8)
          ..arcToPoint(
            const Offset(16, 8),
            radius: const Radius.circular(4),
          )
          ..lineTo(16, 16)
          ..arcToPoint(
            const Offset(8, 16),
            radius: const Radius.circular(4),
          )
          ..close()
          ..moveTo(8, 12)
          ..lineTo(5, 12)
          ..lineTo(2, 10)
          ..moveTo(16, 12)
          ..lineTo(19, 12)
          ..lineTo(22, 10)
          ..moveTo(8, 16)
          ..lineTo(5, 16)
          ..lineTo(3, 19)
          ..moveTo(16, 16)
          ..lineTo(19, 16)
          ..lineTo(21, 19)
          ..moveTo(9, 5)
          ..lineTo(7, 2)
          ..moveTo(15, 5)
          ..lineTo(17, 2)
          ..moveTo(8, 9)
          ..lineTo(16, 9);
      case 'appliance':
      case 'appliances':
        return Path()
          ..addRect(const Rect.fromLTWH(5, 3, 14, 18))
          ..moveTo(5, 7)
          ..lineTo(19, 7)
          ..moveTo(9, 5)
          ..lineTo(9.01, 5)
          ..moveTo(16, 5)
          ..lineTo(16.01, 5)
          ..addOval(Rect.fromCircle(center: const Offset(12, 14), radius: 3.5));
      case 'clock':
        return Path()
          ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 10))
          ..moveTo(12, 6)
          ..lineTo(12, 12)
          ..lineTo(16, 14);
      case 'jobs':
        return Path()
          ..addRect(const Rect.fromLTWH(5, 6, 14, 15))
          ..addRect(const Rect.fromLTWH(9, 3, 6, 6))
          ..moveTo(8, 13)
          ..lineTo(16, 13)
          ..moveTo(8, 17)
          ..lineTo(16, 17);
      case 'people':
        return Path()
          ..moveTo(16, 21)
          ..lineTo(3, 21)
          ..lineTo(3, 17)
          ..arcToPoint(
            const Offset(7, 13),
            radius: const Radius.circular(4),
          )
          ..lineTo(12, 13)
          ..arcToPoint(
            const Offset(16, 17),
            radius: const Radius.circular(4),
          )
          ..close()
          ..addOval(Rect.fromCircle(center: const Offset(9.5, 6), radius: 3.5))
          ..moveTo(17, 3)
          ..arcToPoint(
            const Offset(17, 9),
            radius: const Radius.circular(3),
          )
          ..moveTo(18, 13)
          ..arcToPoint(
            const Offset(21, 17),
            radius: const Radius.circular(4),
          )
          ..lineTo(21, 21);
      case 'cash':
        return Path()
          ..addRect(const Rect.fromLTWH(2, 5, 20, 14))
          ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 3))
          ..moveTo(5, 12)
          ..lineTo(5.01, 12)
          ..moveTo(19, 12)
          ..lineTo(19.01, 12);
      case 'check':
        return Path()
          ..moveTo(4, 12)
          ..lineTo(9, 17)
          ..lineTo(20, 6);
      case 'star':
        return Path()
          ..moveTo(12, 2)
          ..lineTo(15, 8)
          ..lineTo(22, 9)
          ..lineTo(17, 14)
          ..lineTo(18, 21)
          ..lineTo(12, 18)
          ..lineTo(6, 21)
          ..lineTo(7, 14)
          ..lineTo(2, 9)
          ..lineTo(9, 8)
          ..close();
      case 'grid':
      default:
        return Path()
          ..addRect(const Rect.fromLTWH(3, 3, 7, 7))
          ..addRect(const Rect.fromLTWH(14, 3, 7, 7))
          ..addRect(const Rect.fromLTWH(3, 14, 7, 7))
          ..addRect(const Rect.fromLTWH(14, 14, 7, 7));
    }
  }

  @override
  bool shouldRepaint(covariant _SvgPathPainter oldDelegate) =>
      oldDelegate.name != name ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}
