import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'story_data.dart';

const storyPalettes = [
  [Color(0xFFFFB36B), Color(0xFF7B3FA0)],
  [Color(0xFF4FC3E8), Color(0xFF1B4F8A)],
  [Color(0xFF3B3B98), Color(0xFF120F2E)],
  [Color(0xFFF2709C), Color(0xFF6A4BC4)],
  [Color(0xFFF7A440), Color(0xFFB83B5E)],
  [Color(0xFF43C6AC), Color(0xFF14557B)],
];

/// Original procedural artwork behind a story.
class StoryArt extends StatelessWidget {
  const StoryArt({super.key, required this.palette, required this.scene, this.child});

  final int palette;
  final StoryScene scene;
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _ArtPainter(palette % storyPalettes.length, scene),
        child: SizedBox.expand(child: child),
      );
}

class _ArtPainter extends CustomPainter {
  const _ArtPainter(this.palette, this.scene);
  final int palette;
  final StoryScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final colors = storyPalettes[palette];
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
                  colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight)
              .createShader(Offset.zero & size));
    Paint white(double alpha) => Paint()..color = Colors.white.withValues(alpha: alpha);
    Paint shade(double alpha) => Paint()..color = Colors.black.withValues(alpha: alpha);

    // A band of ground whose top edge is a smooth or jagged curve.
    void ridge(double base, double height, int bumps, Paint paint, {bool sharp = false}) {
      final path = Path()..moveTo(0, h * base);
      final step = w / bumps;
      for (var i = 0; i < bumps; i++) {
        final peak = h * (base - height * (i.isEven ? 1 : 0.55));
        if (sharp) {
          path
            ..lineTo(step * (i + 0.5), peak)
            ..lineTo(step * (i + 1), h * base);
        } else {
          path.quadraticBezierTo(step * (i + 0.5), peak, step * (i + 1), h * base);
        }
      }
      path
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(path, paint);
    }

    switch (scene) {
      case StoryScene.plain:
        canvas.drawCircle(Offset(w * 0.9, h * 0.12), w * 0.45, white(0.08));
        canvas.drawCircle(Offset(w * 0.05, h * 0.9), w * 0.55, shade(0.08));
      case StoryScene.dunes:
        canvas.drawCircle(Offset(w * 0.68, h * 0.24), w * 0.17, white(0.8));
        ridge(0.72, 0.14, 2, white(0.18));
        ridge(0.82, 0.12, 3, shade(0.18));
        ridge(0.93, 0.1, 2, shade(0.28));
      case StoryScene.peaks:
        canvas.drawCircle(Offset(w * 0.3, h * 0.26), w * 0.13, white(0.85));
        ridge(0.74, 0.26, 3, white(0.22), sharp: true);
        ridge(0.84, 0.2, 4, shade(0.22), sharp: true);
        ridge(0.95, 0.12, 5, shade(0.34), sharp: true);
      case StoryScene.orbit:
        final random = math.Random(7);
        for (var i = 0; i < 70; i++) {
          canvas.drawCircle(Offset(random.nextDouble() * w, random.nextDouble() * h),
              0.6 + random.nextDouble() * 1.6, white(0.3 + random.nextDouble() * 0.6));
        }
        final centre = Offset(w * 0.5, h * 0.3);
        canvas.drawCircle(centre, w * 0.19, Paint()..color = const Color(0xFFF2C879));
        canvas.save();
        canvas.translate(centre.dx, centre.dy);
        canvas.rotate(-0.35);
        canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: w * 0.66, height: w * 0.17),
            white(0.7)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4);
        canvas.restore();
        ridge(0.92, 0.07, 3, shade(0.45));
      case StoryScene.waves:
        canvas.drawCircle(Offset(w * 0.72, h * 0.22), w * 0.12, white(0.75));
        for (var i = 0; i < 5; i++) {
          ridge(0.66 + i * 0.075, 0.035, 3 + i % 2, white(0.09 + i * 0.02));
        }
      case StoryScene.confetti:
        final random = math.Random(21);
        for (var i = 0; i < 90; i++) {
          canvas.save();
          canvas.translate(random.nextDouble() * w, random.nextDouble() * h);
          canvas.rotate(random.nextDouble() * math.pi);
          final color = storyPalettes[i % storyPalettes.length][0];
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  const Rect.fromLTWH(-7, -3, 14, 6), const Radius.circular(3)),
              Paint()..color = color.withValues(alpha: 0.85));
          canvas.restore();
        }
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.palette != palette || old.scene != scene;
}
