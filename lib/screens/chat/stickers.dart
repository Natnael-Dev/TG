import 'dart:math';

import 'package:flutter/material.dart';

/// The app's own stickers: a round creature with different moods. A sticker
/// message stores the emoji as its text and the index here as its seed.
const stickers = <(String, String, Color)>[
  ('😊', 'Happy', Color(0xFFFFC247)),
  ('😂', 'Laughing', Color(0xFF7BC96F)),
  ('😍', 'In love', Color(0xFFFF8FB1)),
  ('😎', 'Cool', Color(0xFF5BB8F5)),
  ('😢', 'Sad', Color(0xFF8EA3E8)),
  ('😮', 'Surprised', Color(0xFFB99AF0)),
  ('😡', 'Angry', Color(0xFFF2705F)),
  ('😴', 'Sleepy', Color(0xFF63C9BC)),
];

class StickerArt extends StatelessWidget {
  const StickerArt(this.index, {super.key, this.size = 150});
  final int index;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '${stickers[index % stickers.length].$2} sticker',
        child: CustomPaint(size: Size.square(size), painter: _StickerPainter(index % stickers.length)),
      );
}

class _StickerPainter extends CustomPainter {
  _StickerPainter(this.mood);
  final int mood;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 100x100 grid.
    canvas.scale(size.width / 100, size.height / 100);
    final color = stickers[mood].$3;
    final fill = Paint()..color = color;
    const ink = Color(0xFF33261F);
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    final dot = Paint()..color = ink;

    final body = Path()
      ..moveTo(50, 8)
      ..cubicTo(82, 8, 94, 38, 92, 62)
      ..cubicTo(90, 86, 72, 92, 50, 92)
      ..cubicTo(28, 92, 10, 86, 8, 62)
      ..cubicTo(6, 38, 18, 8, 50, 8)
      ..close();
    // White die-cut border, then the creature.
    canvas.drawPath(
        body,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7);
    canvas.drawCircle(const Offset(22, 16), 9, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(78, 16), 9, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(22, 17), 7, fill);
    canvas.drawCircle(const Offset(78, 17), 7, fill);
    canvas.drawPath(body, fill);
    canvas.drawOval(const Rect.fromLTWH(30, 66, 40, 24), Paint()..color = const Color(0x40FFFFFF));
    final blush = Paint()..color = const Color(0x55FF4D6D);
    canvas.drawCircle(const Offset(24, 56), 6, blush);
    canvas.drawCircle(const Offset(76, 56), 6, blush);

    void arc(double x, double y, double r, {bool up = false}) => canvas.drawArc(
        Rect.fromCircle(center: Offset(x, y), radius: r), up ? pi : 0, pi, false, line);
    void eyes() {
      canvas.drawCircle(const Offset(35, 43), 4.5, dot);
      canvas.drawCircle(const Offset(65, 43), 4.5, dot);
    }

    switch (mood) {
      case 0:
        eyes();
        arc(50, 55, 13);
      case 1:
        arc(35, 45, 7, up: true);
        arc(65, 45, 7, up: true);
        canvas.drawArc(const Rect.fromLTWH(32, 40, 36, 36), 0, pi, true, dot);
      case 2:
        final heart = Paint()..color = const Color(0xFFE5264A);
        for (final x in [35.0, 65.0]) {
          canvas.drawPath(
              Path()
                ..moveTo(x, 50)
                ..cubicTo(x - 15, 40, x - 6, 31, x, 39)
                ..cubicTo(x + 6, 31, x + 15, 40, x, 50),
              heart);
        }
        arc(50, 58, 11);
      case 3:
        canvas.drawRRect(RRect.fromLTRBR(24, 37, 46, 50, const Radius.circular(5)), dot);
        canvas.drawRRect(RRect.fromLTRBR(54, 37, 76, 50, const Radius.circular(5)), dot);
        canvas.drawLine(const Offset(44, 40), const Offset(56, 40), line);
        arc(52, 60, 10);
      case 4:
        eyes();
        arc(50, 68, 11, up: true);
        canvas.drawOval(
            const Rect.fromLTWH(66, 48, 8, 13), Paint()..color = const Color(0xFF3E8BE0));
      case 5:
        eyes();
        canvas.drawOval(const Rect.fromLTWH(43, 55, 14, 18), dot);
      case 6:
        eyes();
        canvas.drawLine(const Offset(27, 33), const Offset(42, 39), line);
        canvas.drawLine(const Offset(73, 33), const Offset(58, 39), line);
        arc(50, 68, 10, up: true);
      default:
        arc(35, 42, 6);
        arc(65, 42, 6);
        canvas.drawCircle(const Offset(50, 64), 4, line);
        canvas.drawPath(
            Path()
              ..moveTo(68, 22)
              ..lineTo(76, 22)
              ..lineTo(68, 31)
              ..lineTo(76, 31),
            line);
    }
  }

  @override
  bool shouldRepaint(_StickerPainter old) => old.mood != mood;
}
