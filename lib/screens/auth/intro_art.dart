import 'dart:math';

import 'package:flutter/material.dart';

/// Original welcome artwork: a tilted blob with one of four simple motifs.
class IntroArtPainter extends CustomPainter {
  IntroArtPainter(this.page);
  final int page;

  static const _colors = [
    [Color(0xFF5AC8FA), Color(0xFF2F7FE0)],
    [Color(0xFFFFB55C), Color(0xFFF4694B)],
    [Color(0xFF7ED98B), Color(0xFF2FA675)],
    [Color(0xFFC08CF5), Color(0xFF7456D8)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 200;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(s);
    final colors = _colors[page];
    final blob = Path();
    for (var i = 0; i <= 72; i++) {
      final a = i * pi / 36;
      final r = 82 + 6 * sin(a * 3 + page);
      final p = Offset(cos(a) * r, sin(a) * r);
      i == 0 ? blob.moveTo(p.dx, p.dy) : blob.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
        blob,
        Paint()
          ..shader = LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight)
              .createShader(const Rect.fromLTWH(-90, -90, 180, 180)));
    for (var i = 0; i < 6; i++) {
      final a = i * pi / 3 + page * 0.4;
      canvas.drawCircle(Offset(cos(a) * 96, sin(a) * 96), i.isEven ? 4 : 2.5,
          Paint()..color = colors[i % 2].withValues(alpha: 0.7));
    }
    final white = Paint()..color = Colors.white;
    final ink = Paint()..color = colors[1];
    RRect box(double l, double t, double w, double h, double r) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r));
    switch (page) {
      case 0: // two chat bubbles
        canvas.drawRRect(box(-48, -42, 72, 44, 20), white);
        canvas.drawRRect(box(-14, 8, 64, 38, 18), Paint()..color = Colors.white.withValues(alpha: 0.75));
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(Offset(-30 + i * 18.0, -20), 5, ink);
        }
      case 1: // lightning bolt
        canvas.drawPath(Path()..addPolygon(const [Offset(8, -52), Offset(-30, 8), Offset(-4, 8), Offset(-10, 52), Offset(30, -10), Offset(4, -10)], true), white);
      case 2: // padlock
        canvas.drawArc(const Rect.fromLTWH(-24, -48, 48, 52), pi, pi, false,
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 10);
        canvas.drawRRect(box(-36, -22, 72, 62, 14), white);
        canvas.drawCircle(const Offset(0, 4), 8, ink);
        canvas.drawRRect(box(-3.5, 6, 7, 18, 3), ink);
      default: // stacked cards
        for (var i = 2; i >= 0; i--) {
          canvas.drawRRect(box(-44 + i * 8.0, -32 + i * 14.0 - 8, 72, 40, 10),
              Paint()..color = Colors.white.withValues(alpha: 1 - i * 0.28));
        }
        canvas.drawCircle(const Offset(-28, -20), 8, ink);
        canvas.drawRRect(box(-14, -28, 32, 6, 3), ink);
        canvas.drawRRect(box(-14, -16, 22, 6, 3), ink);
    }
  }

  @override
  bool shouldRepaint(IntroArtPainter old) => old.page != page;
}
