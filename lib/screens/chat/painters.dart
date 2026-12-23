import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import 'chat_common.dart';

/// Original chat wallpaper: a soft gradient with small hand-drawn doodles.
class Wallpaper extends StatelessWidget {
  const Wallpaper({super.key, this.color});

  /// This chat's own background (ARGB), overriding the app-wide one.
  final int? color;

  @override
  Widget build(BuildContext context) {
    final chosen = color ?? context.store.wallpaper;
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _WallpaperPainter(isDark(context),
            chosen == null ? context.tg.chatBackground : Color(chosen),
            custom: chosen != null),
      ),
    );
  }
}

class _WallpaperPainter extends CustomPainter {
  _WallpaperPainter(this.dark, this.base, {required this.custom});
  final bool dark, custom;
  final Color base;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = base);
    if (!dark && !custom) {
      canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFFDBDDA5), Color(0xFF9EBF8F), Color(0xFFD3D39B), Color(0xFF8DBB93)],
            ).createShader(rect));
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = dark ? const Color(0x0FFFFFFF) : const Color(0x1F2F4A1E);
    final random = Random(7);
    const cell = 46.0;
    for (var y = 0.0; y < size.height + cell; y += cell) {
      for (var x = 0.0; x < size.width + cell; x += cell) {
        canvas.save();
        canvas.translate(x + random.nextDouble() * 20 - 10, y + random.nextDouble() * 20 - 10);
        canvas.rotate(random.nextDouble() * 1.4 - 0.7);
        canvas.scale(0.85);
        _doodle(canvas, random.nextInt(10), paint);
        canvas.restore();
      }
    }
  }

  void _doodle(Canvas c, int kind, Paint p) {
    switch (kind) {
      case 0: // star
        final path = Path();
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? 11.0 : 5.0;
          final a = i * pi / 5 - pi / 2;
          final o = Offset(cos(a) * r, sin(a) * r);
          i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
        }
        c.drawPath(path..close(), p);
      case 1: // paper boat
        c.drawPath(
            Path()
              ..moveTo(-13, 2)
              ..lineTo(13, 2)
              ..lineTo(7, 10)
              ..lineTo(-7, 10)
              ..close()
              ..moveTo(0, 2)
              ..lineTo(0, -11)
              ..lineTo(8, -1),
            p);
      case 2: // cup
        c.drawRRect(RRect.fromLTRBR(-8, -6, 6, 9, const Radius.circular(4)), p);
        c.drawArc(const Rect.fromLTWH(2, -3, 10, 8), -pi / 2, pi, false, p);
        c.drawLine(const Offset(-3, -11), const Offset(-3, -8), p);
        c.drawLine(const Offset(2, -12), const Offset(2, -9), p);
      case 3: // leaf
        c.drawPath(
            Path()
              ..moveTo(-10, 8)
              ..quadraticBezierTo(-10, -10, 10, -10)
              ..quadraticBezierTo(10, 8, -10, 8)
              ..moveTo(-10, 8)
              ..lineTo(3, -3),
            p);
      case 4: // bubble
        c.drawCircle(Offset.zero, 7, p);
        c.drawCircle(const Offset(10, -9), 2.5, p);
      case 5: // heart
        c.drawPath(
            Path()
              ..moveTo(0, 9)
              ..cubicTo(-18, -3, -7, -15, 0, -5)
              ..cubicTo(7, -15, 18, -3, 0, 9),
            p);
      case 6: // handheld game
        c.drawRRect(RRect.fromLTRBR(-9, -13, 9, 13, const Radius.circular(3)), p);
        c.drawRect(const Rect.fromLTRB(-6, -10, 6, 0), p);
        c.drawLine(const Offset(-6, 6), const Offset(-2, 6), p);
        c.drawLine(const Offset(-4, 4), const Offset(-4, 8), p);
        c.drawCircle(const Offset(4, 6), 1.8, p);
      case 7: // ball
        c.drawCircle(Offset.zero, 11, p);
        c.drawLine(const Offset(-11, 0), const Offset(11, 0), p);
        c.drawArc(const Rect.fromLTWH(-18, -11, 14, 22), -1.2, 2.4, false, p);
        c.drawArc(const Rect.fromLTWH(4, -11, 14, 22), pi - 1.2, 2.4, false, p);
      case 8: // crown
        c.drawPath(
            Path()
              ..moveTo(-11, 8)
              ..lineTo(-13, -7)
              ..lineTo(-5, 0)
              ..lineTo(0, -10)
              ..lineTo(5, 0)
              ..lineTo(13, -7)
              ..lineTo(11, 8)
              ..close(),
            p);
      default: // wave
        c.drawPath(
            Path()
              ..moveTo(-12, 0)
              ..quadraticBezierTo(-6, -8, 0, 0)
              ..quadraticBezierTo(6, 8, 12, 0),
            p);
    }
  }

  @override
  bool shouldRepaint(_WallpaperPainter old) => old.dark != dark || old.base != base || old.custom != custom;
}

/// Locally generated "photograph": a landscape derived from [seed].
class PhotoArt extends StatelessWidget {
  const PhotoArt({super.key, required this.seed});
  final int seed;

  static double aspectFor(int seed) => const [4 / 3, 1.0, 3 / 4, 3 / 2][seed % 4];

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _PhotoPainter(seed));
}

class _PhotoPainter extends CustomPainter {
  _PhotoPainter(this.seed);
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed + 1);
    final rect = Offset.zero & size;
    canvas.clipRect(rect);
    final hue = random.nextDouble() * 360;
    Color hsl(double h, double s, double l) => HSLColor.fromAHSL(1, h % 360, s, l).toColor();
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [hsl(hue, 0.55, 0.45), hsl(hue + 50, 0.75, 0.75)],
          ).createShader(rect));
    canvas.drawCircle(
        Offset(size.width * (0.2 + random.nextDouble() * 0.6), size.height * 0.34),
        size.shortestSide * 0.11,
        Paint()..color = hsl(hue + 60, 0.9, 0.85));
    for (var layer = 0; layer < 3; layer++) {
      final top = size.height * (0.5 + layer * 0.15);
      final path = Path()..moveTo(0, size.height);
      path.lineTo(0, top);
      for (var x = 1; x <= 5; x++) {
        path.lineTo(size.width * x / 5, top + (random.nextDouble() - 0.5) * size.height * 0.24);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = hsl(hue + 190, 0.35, 0.42 - layer * 0.11));
    }
  }

  @override
  bool shouldRepaint(_PhotoPainter old) => old.seed != seed;
}

/// Stylised street map used for simulated locations.
class MapArt extends StatelessWidget {
  const MapArt({super.key});

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        CustomPaint(painter: _MapPainter(isDark(context))),
        const Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: 30),
            child: Icon(Icons.location_on, color: Color(0xFFE5484D), size: 40),
          ),
        ),
      ]);
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(dark ? const Color(0xFF25313D) : const Color(0xFFEDEAE2), BlendMode.src);
    canvas.drawCircle(Offset(size.width * 0.82, size.height * 0.2), size.height * 0.28,
        Paint()..color = dark ? const Color(0xFF2E4636) : const Color(0xFFC9E3B5));
    final road = Paint()
      ..color = dark ? const Color(0xFF3C4B5A) : Colors.white
      ..strokeWidth = 7;
    for (var i = -2; i < 8; i++) {
      canvas.drawLine(Offset(i * 55, 0), Offset(i * 55 + 40, size.height), road);
    }
    for (var i = 0; i < 5; i++) {
      canvas.drawLine(Offset(0, i * 45 + 12), Offset(size.width, i * 45 - 8), road);
    }
    canvas.drawLine(
        Offset(0, size.height * 0.85),
        Offset(size.width, size.height * 0.55),
        Paint()
          ..color = dark ? const Color(0xFF23405C) : const Color(0xFFA9CFF0)
          ..strokeWidth = 14);
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.dark != dark;
}

/// Bubble outline with grouped corners and an optional tail.
class BubblePainter extends CustomPainter {
  BubblePainter({
    required this.color,
    required this.outgoing,
    required this.joinedAbove,
    required this.tail,
  });
  final Color color;
  final bool outgoing, joinedAbove, tail;

  @override
  void paint(Canvas canvas, Size size) {
    const big = Radius.circular(16), small = Radius.circular(6);
    // Drawn as an outgoing bubble (tail on the right), mirrored for incoming.
    canvas.save();
    if (!outgoing) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    var path = Path()
      ..addRRect(RRect.fromRectAndCorners(
        Offset.zero & size,
        topLeft: big,
        bottomLeft: big,
        topRight: joinedAbove ? small : big,
        bottomRight: tail ? Radius.zero : small,
      ));
    if (tail) {
      final w = size.width, h = size.height;
      path = Path.combine(
          PathOperation.union,
          path,
          Path()
            ..moveTo(w - 8, h - 14)
            ..lineTo(w, h - 14)
            ..quadraticBezierTo(w + 0.5, h - 4, w + 6, h - 1.5)
            ..quadraticBezierTo(w + 6.5, h, w + 4, h)
            ..lineTo(w - 8, h)
            ..close());
    }
    canvas.drawPath(path.shift(const Offset(0, 0.8)), Paint()..color = const Color(0x1A10233A));
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(BubblePainter old) =>
      old.color != color ||
      old.outgoing != outgoing ||
      old.joinedAbove != joinedAbove ||
      old.tail != tail;
}

/// Voice message bars; the first [progress] fraction uses [active].
class WaveformPainter extends CustomPainter {
  WaveformPainter(this.seed, this.progress, this.active, this.inactive);
  final int seed;
  final double progress;
  final Color active, inactive;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed + 3);
    final count = (size.width / 4).floor();
    for (var i = 0; i < count; i++) {
      final h = 3 + random.nextDouble() * (size.height - 3);
      canvas.drawRRect(
          RRect.fromLTRBR(i * 4, size.height - h, i * 4 + 2.5, size.height, const Radius.circular(2)),
          Paint()..color = i / count < progress ? active : inactive);
    }
  }

  @override
  bool shouldRepaint(WaveformPainter old) =>
      old.seed != seed || old.progress != progress || old.active != active;
}

/// Incoming bubble with three bouncing dots, shown while the peer types.
class TypingBubble extends StatefulWidget {
  const TypingBubble({super.key});

  @override
  State<TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<TypingBubble> with SingleTickerProviderStateMixin {
  late final _anim =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Typing',
        child: Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(9, 2, 9, 3),
            child: CustomPaint(
              painter: BubblePainter(
                  color: context.tg.bubbleIn, outgoing: false, joinedAbove: false, tail: true),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: AnimatedBuilder(
                  animation: _anim,
                  builder: (context, _) => Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var i = 0; i < 3; i++) _dot(context, (_anim.value - i * 0.18) % 1),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _dot(BuildContext context, double t) {
    final lift = t < 0.5 ? sin(t * 2 * pi) : 0.0;
    return Container(
      width: 7,
      height: 7,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      transform: Matrix4.translationValues(0, -4 * lift, 0),
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: context.tg.secondaryText.withValues(alpha: 0.5 + 0.5 * lift)),
    );
  }
}

/// The composer's sticker button: a face on a sheet with a turned-up corner.
class StickerIconPainter extends CustomPainter {
  StickerIconPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    canvas.drawPath(
        Path()
          ..moveTo(14, 22)
          ..lineTo(8, 22)
          ..cubicTo(4, 22, 2, 20, 2, 16)
          ..lineTo(2, 8)
          ..cubicTo(2, 4, 4, 2, 8, 2)
          ..lineTo(16, 2)
          ..cubicTo(20, 2, 22, 4, 22, 8)
          ..lineTo(22, 14)
          ..cubicTo(17, 14, 14, 17, 14, 22)
          ..lineTo(22, 14),
        line);
    final dot = Paint()..color = color;
    canvas.drawCircle(const Offset(8.3, 9), 1.5, dot);
    canvas.drawCircle(const Offset(15.7, 9), 1.5, dot);
    canvas.drawArc(const Rect.fromLTWH(8, 9, 8, 7), 0.45, 2.24, false, line);
  }

  @override
  bool shouldRepaint(StickerIconPainter old) => old.color != color;
}
