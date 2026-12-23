import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Bottom-bar glyphs the Material set has no close match for: Telegram's two
/// speech bubbles and its six-lobed gear. Filled when selected.
class TabGlyph extends StatelessWidget {
  const TabGlyph.chats({super.key, required this.color, required this.filled}) : gear = false;
  const TabGlyph.settings({super.key, required this.color, required this.filled}) : gear = true;
  final Color color;
  final bool filled, gear;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size.square(24), painter: _GlyphPainter(color, filled, gear));
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.color, this.filled, this.gear);
  final Color color;
  final bool filled, gear;

  static Path _bubbles() {
    final small = Path.combine(
        PathOperation.union,
        Path()..addOval(const Rect.fromLTRB(9.5, 9, 22.5, 19.5)),
        Path()
          ..moveTo(20.5, 17)
          ..quadraticBezierTo(20.5, 20, 22.5, 21.5)
          ..quadraticBezierTo(18.5, 21.5, 16, 19)
          ..close());
    final big = Path.combine(
        PathOperation.union,
        Path()..addOval(const Rect.fromLTRB(1.5, 3, 17.5, 16.5)),
        Path()
          ..moveTo(3.5, 13)
          ..quadraticBezierTo(4, 17, 1.5, 19)
          ..quadraticBezierTo(6, 19, 9, 16)
          ..close());
    // A gap keeps the two bubbles apart where they overlap.
    final gap = Path()..addOval(const Rect.fromLTRB(8, 7.5, 24, 21));
    return Path()
      ..addPath(Path.combine(PathOperation.difference, big, gap), Offset.zero)
      ..addPath(small, Offset.zero);
  }

  static Path _gear() {
    const center = Offset(12, 12);
    Offset at(double degrees, double radius) =>
        center + Offset.fromDirection(degrees * math.pi / 180, radius);
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = i * 60.0;
      final points = [at(a - 24, 8), at(a - 14, 10.3), at(a + 14, 10.3), at(a + 24, 8)];
      i == 0 ? path.moveTo(points[0].dx, points[0].dy) : path.lineTo(points[0].dx, points[0].dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final paint = Paint()
      ..color = color
      ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeJoin = StrokeJoin.round;
    if (!gear) return canvas.drawPath(_bubbles(), paint);
    final hole = Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 3.2));
    if (filled) {
      canvas.drawPath(Path.combine(PathOperation.difference, _gear(), hole), paint);
    } else {
      canvas
        ..drawPath(_gear(), paint)
        ..drawPath(hole, paint);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.color != color || old.filled != filled || old.gear != gear;
}
