import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import 'chat_common.dart';
import 'media_widgets.dart';

/// Full-screen viewer over all photos of a chat: swipe between them, pinch or
/// double-tap to zoom, drag down to close.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({super.key, required this.chatId, required this.messageId, required this.onForward});
  final String chatId, messageId;
  final Future<void> Function(BuildContext, Message) onForward;

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  PageController? _pages;
  final _zoom = TransformationController();
  int _index = 0;
  bool _chrome = true, _zoomed = false;
  double _drag = 0;
  Offset _tap = Offset.zero;

  @override
  void dispose() {
    _pages?.dispose();
    _zoom.dispose();
    super.dispose();
  }

  void _setZoomed() {
    final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
  }

  void _doubleTap() {
    if (_zoomed) {
      _zoom.value = Matrix4.identity();
    } else {
      const s = 2.5;
      _zoom.value = Matrix4.identity()
        ..translateByDouble(-_tap.dx * (s - 1), -_tap.dy * (s - 1), 0, 1)
        ..scaleByDouble(s, s, 1, 1);
    }
    _setZoomed();
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.store.chat(widget.chatId);
    final photos = chat?.messages.where((m) => m.type == MessageType.photo && !m.notDownloaded).toList() ?? [];
    if (photos.isEmpty) return const Scaffold(backgroundColor: Colors.black);
    if (_pages == null) {
      _index = photos.indexWhere((m) => m.id == widget.messageId).clamp(0, photos.length - 1);
      _pages = PageController(initialPage: _index);
    }
    final m = photos[_index.clamp(0, photos.length - 1)];
    return DarkSystemBars(
      child: EmojiText(
          child: Scaffold(
        backgroundColor: Colors.black.withValues(alpha: (1 - _drag.abs() / 400).clamp(0.3, 1)),
        body: Stack(children: [
          GestureDetector(
            onTap: () => setState(() => _chrome = !_chrome),
            onDoubleTapDown: (d) => _tap = d.localPosition,
            onDoubleTap: _doubleTap,
            onVerticalDragUpdate: _zoomed ? null : (d) => setState(() => _drag += d.delta.dy),
            onVerticalDragEnd: _zoomed
                ? null
                : (_) {
                    if (_drag.abs() > 100) {
                      Navigator.pop(context);
                    } else {
                      setState(() => _drag = 0);
                    }
                  },
            child: Transform.translate(
              offset: Offset(0, _drag),
              child: PageView.builder(
                controller: _pages,
                physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                itemCount: photos.length,
                onPageChanged: (i) => setState(() {
                  _index = i;
                  _zoom.value = Matrix4.identity();
                  _zoomed = false;
                }),
                itemBuilder: (_, i) => InteractiveViewer(
                  transformationController: i == _index ? _zoom : null,
                  panEnabled: _zoomed,
                  maxScale: 5,
                  onInteractionEnd: (_) => _setZoomed(),
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: photoAspect(photos[i]),
                      child: Hero(
                          tag: 'photo-${photos[i].id}',
                          child: MessagePhoto(photos[i], fit: BoxFit.contain, cacheWidth: 2048)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_chrome) ...[
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AppBar(
                backgroundColor: Colors.black54,
                foregroundColor: Colors.white,
                title: Text('${_index + 1} of ${photos.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 18)),
                actions: [
                  IconButton(
                    tooltip: 'Forward',
                    icon: const Icon(Icons.reply, textDirection: TextDirection.rtl),
                    onPressed: () => widget.onForward(context, m),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final store = context.store;
                      final navigator = Navigator.of(context);
                      if (!await confirm(context,
                          title: 'Delete photo', message: 'Delete this photo from the chat?')) {
                        return;
                      }
                      navigator.pop();
                      store.deleteMessages(widget.chatId, {m.id});
                    },
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: Colors.black54,
                padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + MediaQuery.paddingOf(context).bottom),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (m.text.isNotEmpty)
                    Text(m.text, style: const TextStyle(color: Colors.white, fontSize: 16)),
                  Text(
                      '${authorName(chat!, m)} · ${dayLabel(m.time, context.store.clock())} at ${clockTime(m.time)}',
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ]),
              ),
            ),
          ],
        ]),
      )),
    );
  }
}
