import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import 'story_composer.dart';
import 'story_data.dart';
import 'story_viewer.dart';

/// Horizontal stories row shown above the chat folders.
class StoriesRow extends StatelessWidget {
  const StoriesRow({super.key});

  static const double height = 96;

  void _open(BuildContext context, List<StoryReel> reels, int index) =>
      Navigator.of(context).push(storyViewerRoute(reels, index));

  void _compose(BuildContext context) => push<void>(context, const StoryComposer());

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final box = StoryBox.of(store);
    return ListenableBuilder(
      listenable: box,
      builder: (context, _) {
        final reels = box.reels(store);
        final mine = box.mine;
        return SizedBox(
          height: height,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            children: [
              _Bubble(
                key: const Key('story-mine'),
                id: store.me.id,
                name: store.me.name,
                label: 'My Story',
                segments: mine.length,
                unseen: mine.isNotEmpty,
                onAdd: () => _compose(context),
                onTap: mine.isEmpty
                    ? () => _compose(context)
                    : () => _open(context, [
                          StoryReel(contactId: null, name: store.me.name, stories: [...mine])
                        ], 0),
              ),
              for (var i = 0; i < reels.length; i++)
                _Bubble(
                  key: Key('story-${reels[i].contactId}'),
                  id: reels[i].contactId!,
                  name: reels[i].name,
                  label: reels[i].name.split(' ').first,
                  segments: reels[i].stories.length,
                  unseen: !store.seenStories.contains(reels[i].contactId),
                  onTap: () => _open(context, reels, i),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    super.key,
    required this.id,
    required this.name,
    required this.label,
    required this.segments,
    required this.unseen,
    required this.onTap,
    this.onAdd,
  });

  final String id, name, label;
  final int segments;
  final bool unseen;
  final VoidCallback onTap;

  /// Set on the user's own bubble, which carries the "add" badge.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.tg;
    return Semantics(
      button: true,
      label: onAdd != null
          ? 'My Story'
          : 'Story by $name, ${unseen ? 'not seen' : 'seen'}',
      child: InkResponse(
        onTap: onTap,
        radius: 44,
        child: SizedBox(
          width: 72,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            SizedBox.square(
              dimension: 62,
              child: Stack(children: [
                CustomPaint(
                  painter: segments == 0
                      ? null
                      : _RingPainter(segments, unseen ? null : c.unreadMuted),
                  child: Center(child: Avatar(id: id, name: name, size: 52)),
                ),
                if (onAdd != null)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: GestureDetector(
                      key: const Key('story-add'),
                      onTap: onAdd,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: c.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.background, width: 2),
                        ),
                        child: const Icon(Icons.add, size: 16, color: Colors.white),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 4),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                style: TextStyle(fontSize: 12, color: unseen ? c.text : c.secondaryText)),
          ]),
        ),
      ),
    );
  }
}

/// One arc per story: gradient while unseen, flat [seenColor] afterwards.
class _RingPainter extends CustomPainter {
  const _RingPainter(this.segments, this.seenColor);
  final int segments;
  final Color? seenColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1.5);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = seenColor == null ? 2.5 : 1.5;
    if (seenColor == null) {
      paint.shader = const LinearGradient(
        colors: [Color(0xFF4CD964), Color(0xFF2AB5F6), Color(0xFF3D7BF0)],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      ).createShader(rect);
    } else {
      paint.color = seenColor!;
    }
    final gap = segments > 1 ? 0.16 : 0.0;
    final sweep = 2 * math.pi / segments;
    for (var i = 0; i < segments; i++) {
      canvas.drawArc(rect, -math.pi / 2 + i * sweep + gap / 2, sweep - gap, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.segments != segments || old.seenColor != seenColor;
}
