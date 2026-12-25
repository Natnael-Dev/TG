import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/media.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import '../chat/media_widgets.dart' show MissingMedia;
import '../settings/settings_common.dart';

final _link = RegExp(r'(https?://|www\.)[^\s]+', caseSensitive: false);

class MediaTabs extends SliverPersistentHeaderDelegate {
  MediaTabs(this.tabs, this.selected, this.onSelect);
  final List<String> tabs;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  double get minExtent => 48;
  @override
  double get maxExtent => 48;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Material(
        color: context.tg.surface,
        child: Row(children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: InkWell(
                onTap: () => onSelect(i),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Expanded(
                    child: Center(
                      child: Text(tabs[i],
                          style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: i == selected ? context.tg.accent : context.tg.tabInactive)),
                    ),
                  ),
                  Container(
                    height: 3,
                    width: 44,
                    decoration: BoxDecoration(
                        color: i == selected ? context.tg.accent : Colors.transparent,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(3))),
                  ),
                ]),
              ),
            ),
        ]),
      );

  @override
  bool shouldRebuild(MediaTabs old) => true;
}

/// One shared-media tab, built from the chat's own messages (newest first).
class SharedMedia extends StatelessWidget {
  const SharedMedia({super.key, required this.chat, required this.tab});
  final Chat chat;
  final String tab;

  @override
  Widget build(BuildContext context) {
    final all = chat.messages.reversed;
    final items = switch (tab) {
      'Media' => all
          .where((m) => m.type == MessageType.photo || (m.type == MessageType.video && m.media != null))
          .toList(),
      'Files' => all.where((m) => m.type == MessageType.file).toList(),
      'Voice' => all.where((m) => m.type == MessageType.voice || m.type == MessageType.audio).toList(),
      _ => all.where((m) => _link.hasMatch(m.text)).toList(),
    };
    if (items.isEmpty) {
      return EmptyState(icon: Icons.perm_media_outlined, title: 'No ${tab.toLowerCase()} yet');
    }
    if (tab == 'Media') {
      return GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 2),
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
        children: [
          for (final m in items)
            GestureDetector(
              onTap: () => m.type == MessageType.video
                  ? explain(context, 'Video', 'Open the chat to play this video.')
                  : push(context, _PhotoViewer(message: m)),
              child: m.type == MessageType.video
                  ? const ColoredBox(
                      color: Colors.black,
                      child: Icon(Icons.play_circle_outline, color: Colors.white, size: 40))
                  : _Picture(m),
            ),
        ],
      );
    }
    final now = context.store.clock();
    return Column(children: [
      for (final m in items) _row(context, m, now),
    ]);
  }

  Widget _row(BuildContext context, Message m, DateTime now) {
    final url = _link.firstMatch(m.text)?.group(0) ?? '';
    final (icon, title, subtitle) = switch (tab) {
      'Files' => (Icons.insert_drive_file, m.fileName ?? m.text, listTime(m.time, now)),
      'Voice' => (Icons.play_arrow, m.senderName ?? (m.outgoing ? 'You' : chat.title), '${durationLabel(m.duration)} · ${listTime(m.time, now)}'),
      _ => (Icons.link, url, m.text),
    };
    return ListTile(
      leading: CircleAvatar(backgroundColor: context.tg.accent, child: Icon(icon, color: Colors.white)),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      onTap: () {
        if (tab == 'Links') {
          Clipboard.setData(ClipboardData(text: url));
          toast(context, 'Link copied');
        } else {
          explain(
              context,
              title,
              Media.resolve(m.media) == null
                  ? 'This message has no ${tab == 'Files' ? 'file' : 'recording'} attached.'
                  : 'Open the chat to ${tab == 'Files' ? 'view this file' : 'play this recording'}.');
        }
      },
    );
  }
}

class _PhotoViewer extends StatelessWidget {
  const _PhotoViewer({required this.message});
  final Message message;

  @override
  Widget build(BuildContext context) => DarkSystemBars(child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
        body: Column(children: [
          Expanded(
            child: Center(
              child: InteractiveViewer(child: AspectRatio(aspectRatio: 1, child: _Picture(message, fit: BoxFit.contain))),
            ),
          ),
          if (message.text.isNotEmpty)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(message.text, style: const TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
        ]),
      ));
}

/// The attached image, or generated artwork for sample messages.
class _Picture extends StatelessWidget {
  const _Picture(this.message, {this.fit = BoxFit.cover});
  final Message message;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (message.media == null) return _Art(message.seed);
    const missing = MissingMedia(label: 'Photo');
    final file = Media.resolve(message.media);
    return file == null
        ? missing
        : Image.file(file,
            cacheWidth: fit == BoxFit.contain
                ? 2048
                : (200 * MediaQuery.devicePixelRatioOf(context)).round(),
            fit: fit,
            errorBuilder: (_, _, _) => missing);
  }
}

/// Locally generated landscape standing in for a photo.
class _Art extends StatelessWidget {
  const _Art(this.seed);
  final int seed;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _ArtPainter(seed), child: const SizedBox.expand());
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.seed);
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(seed);
    final hue = r.nextDouble() * 360;
    Color shade(double h, double l) => HSLColor.fromAHSL(1, h % 360, 0.55, l).toColor();
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [shade(hue, 0.55), shade(hue + 50, 0.8)]).createShader(Offset.zero & size));
    canvas.drawCircle(Offset(size.width * (0.2 + 0.6 * r.nextDouble()), size.height * 0.3),
        size.width * 0.11, Paint()..color = Colors.white.withValues(alpha: 0.85));
    for (var i = 0; i < 3; i++) {
      final base = size.height * (0.55 + i * 0.14);
      final path = Path()..moveTo(0, base);
      for (var x = 1; x <= 4; x++) {
        path.lineTo(size.width * x / 4, base - size.height * 0.16 * r.nextDouble());
      }
      path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = shade(hue + 130, 0.42 - i * 0.1));
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.seed != seed;
}
