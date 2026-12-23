import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/media.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';
import '../chat/chat_screen.dart';
import 'story_art.dart';
import 'story_data.dart';

const storyDuration = Duration(milliseconds: 4500);

/// See-through route so that swiping down reveals the chat list.
Route<void> storyViewerRoute(List<StoryReel> reels, int initial) => PageRouteBuilder<void>(
      opaque: false,
      pageBuilder: (_, _, _) => StoryViewer(reels: reels, initial: initial),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0)
              .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    );

/// Full-screen player: tap sides to step, hold to pause, swipe down to close.
class StoryViewer extends StatefulWidget {
  const StoryViewer({super.key, required this.reels, this.initial = 0});

  final List<StoryReel> reels;
  final int initial;

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> with SingleTickerProviderStateMixin {
  late final AnimationController _progress =
      AnimationController(vsync: this, duration: storyDuration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) _next();
        });
  late final AppLifecycleListener _lifecycle;
  final _reply = TextEditingController();
  final _focus = FocusNode();

  late int _reel = widget.initial;
  int _index = 0;
  double _drag = 0;
  bool _pressed = false, _held = false, _dragging = false;
  bool _background = false, _closing = false;

  StoryReel get _author => widget.reels[_reel];
  Story get _story => _author.stories[_index];

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => _update(() {}));
    _lifecycle = AppLifecycleListener(
      onInactive: () => _update(() => _background = true),
      onResume: () => _update(() => _background = false),
    );
    _start();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _progress.dispose();
    _reply.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Applies a state change, then plays or pauses to match it.
  void _update(VoidCallback change) {
    if (!mounted) return;
    setState(change);
    final paused =
        _pressed || _held || _dragging || _background || _closing || _focus.hasFocus;
    if (paused) {
      _progress.stop();
    } else if (!_progress.isAnimating && !_progress.isCompleted) {
      _progress.forward();
    }
  }

  void _start() {
    _progress
      ..reset()
      ..forward();
    final id = _author.contactId;
    if (id == null) return;
    // The store notifies listeners, which is not allowed while building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.store.markStorySeen(id);
    });
  }

  void _show(int reel, int index) {
    setState(() {
      _reel = reel;
      _index = index;
    });
    _start();
  }

  void _next() {
    if (_index < _author.stories.length - 1) {
      _show(_reel, _index + 1);
    } else if (_reel < widget.reels.length - 1) {
      _show(_reel + 1, 0);
    } else {
      _close();
    }
  }

  void _previous() {
    if (_index > 0) {
      _show(_reel, _index - 1);
    } else if (_reel > 0) {
      _show(_reel - 1, 0);
    } else {
      _show(_reel, 0);
    }
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    _progress.stop();
    // Only ever remove this route: a plain pop() when the last story ends could
    // close whatever is on top, such as the passcode lock.
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context)!;
    route.isCurrent ? navigator.pop() : navigator.removeRoute(route);
  }

  void _send() {
    final text = _reply.text.trim();
    final id = _author.contactId;
    if (text.isEmpty || id == null || _closing) return;
    final store = context.store;
    if (store.blocked.contains(id)) return;
    _closing = true;
    _progress.stop();
    final chat = store.chatWithContact(id);
    store.send(chat.id, text);
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute<void>(builder: (_) => ChatScreen(chatId: chat.id)));
  }

  void _delete() {
    StoryBox.of(context.store).remove(_story);
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final fade = (1 - _drag / 400).clamp(0.0, 1.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black.withValues(alpha: fade),
        body: SafeArea(
          child: Transform.translate(
            offset: Offset(0, _drag),
            child: Transform.scale(
              scale: 1 - (_drag / 2000).clamp(0.0, 0.2),
              child: Column(children: [
                Expanded(child: _card()),
                _author.mine ? _ownBar() : _replyBar(),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card() => LayoutBuilder(
        builder: (context, box) => GestureDetector(
          key: const Key('story-area'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _update(() => _pressed = true),
          onTapCancel: () => _update(() => _pressed = false),
          onTapUp: (d) {
            _update(() => _pressed = false);
            if (_focus.hasFocus) {
              _focus.unfocus();
            } else if (d.localPosition.dx < box.maxWidth / 3) {
              _previous();
            } else {
              _next();
            }
          },
          onLongPressStart: (_) => _update(() => _held = true),
          onLongPressEnd: (_) => _update(() => _held = false),
          onVerticalDragStart: (_) => _update(() => _dragging = true),
          onVerticalDragUpdate: (d) =>
              setState(() => _drag = (_drag + d.delta.dy).clamp(0.0, double.infinity)),
          onVerticalDragEnd: (d) {
            if (_drag > 110 || d.velocity.pixelsPerSecond.dy > 700) {
              _close();
            } else {
              _update(() {
                _drag = 0;
                _dragging = false;
              });
            }
          },
          onVerticalDragCancel: () => _update(() {
            _drag = 0;
            _dragging = false;
          }),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: StoryArt(
              palette: _story.palette,
              scene: _story.scene,
              child: Stack(children: [
                if (Media.resolve(_story.photo) case final file?)
                  Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black,
                      child: Image.file(file,
                          cacheWidth: 1440,
                          fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox()),
                    ),
                  ),
                if (_story.caption.isNotEmpty) _caption(),
                // Holding hides the controls, as in the real app.
                AnimatedOpacity(
                  opacity: _held ? 0 : 1,
                  duration: const Duration(milliseconds: 150),
                  child: _header(),
                ),
              ]),
            ),
          ),
        ),
      );

  Widget _caption() {
    final text = Text(
      _story.caption,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.white,
        fontSize: _story.scene == StoryScene.plain ? 28 : 21,
        fontWeight: FontWeight.w700,
        height: 1.3,
        shadows: const [Shadow(color: Colors.black45, blurRadius: 12)],
      ),
    );
    final centred = _story.scene == StoryScene.plain && _story.photo == null;
    return Positioned.fill(
      top: 70,
      child: Align(
        alignment: centred ? Alignment.center : const Alignment(0, 0.55),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 320), child: text),
          ),
        ),
      ),
    );
  }

  Widget _header() => Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 4, 18),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.black54, Colors.transparent],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            for (var i = 0; i < _author.stories.length; i++)
              Expanded(child: _segment(i)),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            const SizedBox(width: 2),
            Avatar(
                id: _author.contactId ?? context.store.me.id,
                name: _author.mine ? context.store.me.name : _author.name,
                size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_author.mine ? 'My Story' : _author.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500)),
                Text(storyAge(_story.time, context.store.clock()),
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
              ]),
            ),
            if (!_author.mine && _story.key != null)
              IconButton(
                key: const Key('story-delete'),
                tooltip: 'Delete story',
                color: Colors.white,
                icon: const Icon(Icons.delete_outline),
                onPressed: _delete,
              ),
            IconButton(
              key: const Key('story-close'),
              tooltip: 'Close',
              color: Colors.white,
              icon: const Icon(Icons.close),
              onPressed: _close,
            ),
          ]),
        ]),
      );

  Widget _segment(int i) => Container(
        height: 2.5,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(color: Colors.white38, borderRadius: BorderRadius.circular(2)),
        alignment: Alignment.centerLeft,
        child: AnimatedBuilder(
          animation: _progress,
          builder: (_, _) => FractionallySizedBox(
            key: i == _index ? const Key('story-progress') : null,
            widthFactor: i < _index ? 1 : (i > _index ? 0 : _progress.value),
            heightFactor: 1,
            child: DecoratedBox(
              decoration:
                  BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(2)),
            ),
          ),
        ),
      );

  Widget _replyBar() {
    final typed = _reply.text.trim().isNotEmpty;
    final liked = context.store.toggle(_story.likeKey, fallback: false);
    final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: Colors.white24));
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
      child: Row(children: [
        Expanded(
          child: TextField(
            key: const Key('story-reply'),
            controller: _reply,
            focusNode: _focus,
            textInputAction: TextInputAction.send,
            textCapitalization: TextCapitalization.sentences,
            minLines: 1,
            maxLines: 4,
            cursorColor: Colors.white,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Reply privately…',
              hintStyle: const TextStyle(color: Colors.white54),
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              enabledBorder: border,
              focusedBorder: border,
            ),
          ),
        ),
        const SizedBox(width: 4),
        if (typed)
          IconButton(
            key: const Key('story-send'),
            tooltip: 'Send reply',
            color: const Color(0xFF64B5EF),
            icon: const Icon(Icons.send),
            onPressed: _send,
          )
        else
          IconButton(
            key: const Key('story-like'),
            tooltip: liked ? 'Remove like' : 'Like',
            onPressed: () => liked
                ? context.store.removeToggle(_story.likeKey)
                : context.store.setToggle(_story.likeKey, true),
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
              child: Icon(
                liked ? Icons.favorite : Icons.favorite_border,
                key: ValueKey(liked),
                color: liked ? const Color(0xFFFF4D67) : Colors.white,
                size: 28,
              ),
            ),
          ),
      ]),
    );
  }

  Widget _ownBar() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 6, 8),
        child: Row(children: [
          const Icon(Icons.lock_outline, color: Colors.white54, size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('Only on this device. Nothing is uploaded.',
                style: TextStyle(color: Colors.white60, fontSize: 13.5)),
          ),
          IconButton(
            key: const Key('story-delete'),
            tooltip: 'Delete story',
            color: Colors.white,
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
        ]),
      );
}
