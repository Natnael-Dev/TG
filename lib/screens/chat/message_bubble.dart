import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/media.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import 'chat_common.dart';
import 'devices.dart';
import 'media_widgets.dart';
import 'painters.dart';
import 'stickers.dart';

/// Actions a bubble's content can trigger.
class BubbleActions {
  const BubbleActions({
    required this.openPhoto,
    required this.openContact,
    required this.jumpTo,
    required this.react,
    required this.vote,
    required this.openVideo,
    required this.changeTime,
    required this.download,
  });
  final ValueChanged<Message> openPhoto, openContact, openVideo, changeTime, download;
  final ValueChanged<String> jumpTo;
  final void Function(Message, String) react;
  final void Function(Message, int) vote;
}

/// Symbols below U+1F000 that show as emoji without a variation selector.
const _oldEmoji = '⌚⌛⏩⏪⏫⏬⏰⏳◽◾☔☕♈♉♊♋♌♍♎♏♐♑♒♓♿⚓⚡⚪⚫⚽⚾⛄⛅⛎⛔⛪⛲⛳⛵⛺⛽'
    '✅✊✋✨❌❎❓❔❕❗➕➖➗➰➿⬛⬜⭐⭕';

bool _isEmoji(String character) {
  final first = character.runes.first;
  return first >= 0x1F000 && first < 0x20000 ||
      first > 0x2000 && character.contains('\uFE0F') ||
      _oldEmoji.contains(character);
}

/// How many emoji [text] is made of, if it is nothing else and at most three.
int loneEmoji(String text) {
  final parts = text.trim().characters;
  final n = parts.length;
  return n >= 1 && n <= 3 && parts.every(_isEmoji) ? n : 0;
}

final _links = RegExp(
    r'https?://\S+|www\.\S+|(?<![\w@./])[@#][A-Za-z_]\w{2,}|'
    r'(?<![\w@.])[a-z0-9-]+(?:\.[a-z0-9-]+)*\.(?:com|org|net|io|me|dev|app)\b(?:/\S*)?',
    caseSensitive: false);

/// [text] with addresses, @names and #tags in the [link] style.
List<InlineSpan> linkSpans(String text, TextStyle link) {
  final spans = <InlineSpan>[];
  var at = 0;
  for (final m in _links.allMatches(text)) {
    // Punctuation that ends the sentence is not part of the address.
    final hit = m[0]!.replaceFirst(RegExp(r'[.,;:!?)\]]+$'), '');
    if (m.start > at) spans.add(TextSpan(text: text.substring(at, m.start)));
    spans.add(TextSpan(text: hit, style: link));
    at = m.start + hit.length;
  }
  if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
  return spans;
}

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.chat,
    required this.message,
    required this.joinedAbove,
    required this.lastInGroup,
    required this.actions,
    required this.maxWidth,
    this.timeKey,
  });
  final Chat chat;
  final Message message;
  final bool joinedAbove, lastInGroup;
  final BubbleActions actions;
  final double maxWidth;

  /// Marks the time, so that taps just beside it count too.
  final GlobalKey? timeKey;

  /// Widest a photo, map or video gets.
  static const mediaWidth = 298.0;

  bool get _isMedia =>
      message.type == MessageType.photo ||
      message.type == MessageType.location ||
      message.type == MessageType.video;

  /// Media without any surrounding text gets an overlaid time pill and no tail.
  bool get _bareMedia =>
      _isMedia &&
      message.text.isEmpty &&
      message.reactions.isEmpty &&
      message.forwardedFrom == null &&
      message.replyToId == null &&
      !_showName;

  bool get _showName =>
      !joinedAbove && !message.outgoing && chat.kind == ChatKind.group && message.senderName != null;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final out = m.outgoing;
    final size = context.store.textSize;
    final nameSize = (2 * size + 10) / 3;
    final textColor = out ? context.tg.bubbleOutText : context.tg.text;
    final accent = bubbleAccent(context, out);
    final quoted = m.replyToId == null
        ? null
        : chat.messages.where((x) => x.id == m.replyToId).firstOrNull;
    void changeTime() => actions.changeTime(m);
    final meta = _Meta(
        chat: chat, message: m, overMedia: _bareMedia, onTap: changeTime, boxKey: timeKey);

    Widget pad(Widget child) =>
        Padding(padding: const EdgeInsets.symmetric(horizontal: 11), child: child);

    final header = <Widget>[
      if (_showName)
        pad(Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Text(m.senderName!,
              style: TextStyle(
                  fontSize: nameSize,
                  fontWeight: FontWeight.w500,
                  color: senderColor(context, m.senderName!))),
        )),
      if (m.forwardedFrom != null)
        pad(Text('Forwarded from\n${m.forwardedFrom}',
            style: TextStyle(fontSize: nameSize, color: accent, fontWeight: FontWeight.w500))),
      if (m.replyToId != null)
        pad(_Quote(
          name: quoted == null ? 'Message' : authorName(chat, quoted),
          text: quoted?.preview ?? 'Deleted message',
          color: accent,
          textColor: textColor,
          size: nameSize,
          onTap: () => actions.jumpTo(m.replyToId!),
        )),
    ];

    final hasReactions = m.reactions.isNotEmpty;
    final reactions = [
      for (final r in m.reactions.entries)
        _ReactionChip(
            emoji: r.key,
            count: r.value,
            mine: m.myReaction == r.key,
            outgoing: out,
            onTap: () => actions.react(m, r.key)),
    ];
    // Stickers, and up to three emoji alone, float on the wallpaper.
    final emoji = m.type == MessageType.text ? loneEmoji(m.text) : 0;
    if (m.type == MessageType.sticker || emoji > 0) {
      return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: out ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (header.isNotEmpty)
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: out ? context.tg.bubbleOut : context.tg.bubbleIn,
                      borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: IntrinsicWidth(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start, children: header)),
                  ),
                ),
              ),
            if (emoji > 0)
              Text(m.text.trim(),
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(fontSize: const [84.0, 58.0, 46.0][emoji - 1], height: 1.2))
            else
              StickerArt(m.seed),
            if (hasReactions)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Wrap(spacing: 4, runSpacing: 4, children: reactions),
              ),
            _Meta(chat: chat, message: m, overMedia: true, onTap: changeTime, boxKey: timeKey),
          ]);
    }
    // Where the time goes when the content cannot flow around it.
    Widget metaRow() => pad(Align(alignment: Alignment.centerRight, child: meta));

    final body = <Widget>[...header];
    switch (m.type) {
      case MessageType.photo || MessageType.location || MessageType.video:
        var width = maxWidth.clamp(0, mediaWidth).toDouble();
        final missing = m.notDownloaded && m.type != MessageType.location;
        final aspect = switch (m.type) {
          _ when missing => 1.0,
          MessageType.photo => photoAspect(m),
          MessageType.video => 4 / 3,
          _ => 1.8,
        };
        Widget content = switch (m.type) {
          MessageType.photo => Hero(tag: 'photo-${m.id}', child: MessagePhoto(m)),
          MessageType.video => VideoThumb(m),
          _ => const MapArt(),
        };
        if (missing) {
          content = NotDownloaded(
              message: m,
              from: out ? '' : authorName(chat, m),
              onDownload: () => actions.download(m),
              child: content);
        }
        final height = (width / aspect).clamp(120, 330).toDouble();
        // A tall picture keeps its shape instead of losing its top and bottom.
        if (_bareMedia && width / aspect > height) width = (height * aspect).clamp(150, width);
        // Rounded like the bubble around it, less the frame.
        const round = Radius.circular(BubblePainter.radius - 2),
            joined = Radius.circular(BubblePainter.joinedRadius - 2);
        final top = header.isEmpty ? round : joined;
        final nearTop = joinedAbove || header.isNotEmpty ? joined : round;
        final bottom = _bareMedia ? round : joined;
        final nearBottom = _bareMedia && lastInGroup ? round : joined;
        final corners = BorderRadius.only(
          topLeft: out ? top : nearTop,
          topRight: out ? nearTop : top,
          bottomLeft: out ? bottom : nearBottom,
          bottomRight: out ? nearBottom : bottom,
        );
        Widget media = SizedBox(
          width: width,
          height: height,
          child: GestureDetector(
            key: ValueKey('media-${m.id}'),
            onTap: missing
                ? null
                : switch (m.type) {
                    MessageType.photo => () => actions.openPhoto(m),
                    MessageType.video => () => actions.openVideo(m),
                    _ => () => toast(context, 'Simulated location: no map service is connected'),
                  },
            child: ClipRRect(borderRadius: corners, child: content),
          ),
        );
        if (_bareMedia) {
          media = Stack(children: [media, Positioned(right: 0, bottom: 0, child: meta)]);
        }
        body.add(Padding(
          padding: EdgeInsets.fromLTRB(2, header.isEmpty ? 0 : 4, 2, 0),
          child: media,
        ));
        if (m.text.isNotEmpty) {
          body.add(pad(Padding(
            padding: const EdgeInsets.only(top: 5),
            // As wide as the picture, so that the time sits at its right edge.
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: width - 18),
              child: _FlowText(m.text,
                  size: size,
                  color: textColor,
                  link: out ? context.tg.linkOut : context.tg.linkIn,
                  meta: hasReactions ? null : meta),
            ),
          )));
        } else if (!_bareMedia && !hasReactions) {
          body.add(metaRow());
        }
      case MessageType.file:
        body.add(pad(_FileRow(
            message: m,
            accent: accent,
            textColor: textColor,
            size: size,
            meta: hasReactions ? null : meta,
            onDownload: () => actions.download(m))));
      case MessageType.voice:
        body.add(pad(_VoiceRow(
            key: ValueKey('voice-${m.id}'),
            message: m,
            accent: accent,
            meta: hasReactions ? null : meta)));
      case MessageType.contact:
        body.add(pad(_ContactRow(
            message: m, accent: accent, textColor: textColor, onTap: () => actions.openContact(m))));
        if (!hasReactions) body.add(metaRow());
      case MessageType.poll:
        body.add(pad(_Poll(
            chat: chat,
            message: m,
            accent: accent,
            textColor: textColor,
            size: size,
            width: maxWidth.clamp(0, 280).toDouble() - 18,
            onVote: (i) => actions.vote(m, i))));
        if (!hasReactions) body.add(metaRow());
      case MessageType.audio:
        body.add(pad(_VoiceRow(key: ValueKey('audio-${m.id}'), message: m, accent: accent)));
        if (m.text.isNotEmpty) {
          body.add(pad(Text(m.text, style: TextStyle(fontSize: size, color: textColor))));
        }
        if (!hasReactions) body.add(metaRow());
      case MessageType.text || MessageType.service || MessageType.sticker:
        body.add(pad(_FlowText(m.text,
            size: size,
            color: textColor,
            link: out ? context.tg.linkOut : context.tg.linkIn,
            meta: hasReactions ? null : meta)));
    }

    if (hasReactions) {
      body.add(pad(Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
          Flexible(
            child: Wrap(spacing: 4, runSpacing: 4, children: reactions),
          ),
          const SizedBox(width: 8),
          meta,
        ]),
      )));
    }

    final padding = _bareMedia
        ? const EdgeInsets.symmetric(vertical: 2)
        : EdgeInsets.fromLTRB(0, _isMedia && header.isEmpty ? 2 : 5, 0, 5);
    final column = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: body);

    return CustomPaint(
      painter: BubblePainter(
        color: out ? context.tg.bubbleOut : context.tg.bubbleIn,
        outgoing: out,
        joinedAbove: joinedAbove,
        joinedBelow: !lastInGroup,
        tail: lastInGroup && !_bareMedia,
      ),
      child: Padding(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              // Captions wrap to the media width.
              maxWidth: _isMedia ? maxWidth.clamp(0, mediaWidth) + 4 : maxWidth,
              minWidth: 60),
          child: IntrinsicWidth(child: column),
        ),
      ),
    );
  }
}

/// Edited flag, pin, channel views, time and delivery ticks.
class _Meta extends StatelessWidget {
  const _Meta(
      {required this.chat,
      required this.message,
      required this.onTap,
      this.boxKey,
      this.overMedia = false});
  final Chat chat;
  final Message message;
  final bool overMedia;

  /// Opens the date and time picker.
  final VoidCallback onTap;
  final GlobalKey? boxKey;

  static String label(Chat chat, Message m) => [
        if (m.edited) 'edited',
        clockTime(m.time),
      ].join(' ');

  static bool showViews(Chat chat, Message m) => chat.kind == ChatKind.channel && m.views > 0;

  static double width(BuildContext context, Chat chat, Message m) {
    final painter = TextPainter(
      text: TextSpan(text: label(chat, m), style: DefaultTextStyle.of(context).style.copyWith(fontSize: 12)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    var w = painter.width + 2;
    if (m.outgoing) w += 19;
    if (m.pinned) w += 14;
    if (showViews(chat, m)) w += 52;
    painter.dispose();
    return w;
  }

  @override
  Widget build(BuildContext context) {
    final m = message;
    final color = overMedia
        ? Colors.white
        : (m.outgoing ? context.tg.bubbleOutTime : context.tg.bubbleInTime);
    final ticks = overMedia ? Colors.white : (m.outgoing ? context.tg.bubbleCheck : color);
    final style = TextStyle(fontSize: 12, color: color, height: 1.2);
    final row = Row(mainAxisSize: MainAxisSize.min, children: [
      if (m.pinned) ...[Icon(Icons.push_pin, size: 12, color: color), const SizedBox(width: 2)],
      if (showViews(chat, m)) ...[
        Icon(Icons.visibility_outlined, size: 13, color: color),
        const SizedBox(width: 2),
        Text(compactCount(m.views), style: style),
        const SizedBox(width: 5),
      ],
      Text(label(chat, m), style: style),
      if (m.outgoing) ...[
        const SizedBox(width: 3),
        Icon(
          switch (m.status) {
            MessageStatus.sending => Icons.schedule,
            MessageStatus.sent => Icons.check,
            MessageStatus.read => Icons.done_all,
            MessageStatus.failed => Icons.error,
          },
          key: ValueKey('status-${m.id}-${m.status.name}'),
          size: m.status == MessageStatus.sending ? 13 : 16,
          color: m.status == MessageStatus.failed ? context.tg.destructive : ticks,
        ),
      ],
    ]);
    return GestureDetector(
      key: ValueKey('time-${m.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: !overMedia
          ? KeyedSubtree(key: boxKey, child: row)
          // Padded so the little time pill is easier to hit.
          : Padding(
              padding: const EdgeInsets.all(6),
              child: DecoratedBox(
                key: boxKey,
                decoration: BoxDecoration(
                    // The blurred placeholder is dark enough by itself.
                    color: m.notDownloaded ? null : const Color(0x66000000),
                    borderRadius: BorderRadius.circular(10)),
                child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), child: row),
              ),
            ),
    );
  }
}

/// Text whose last line leaves room for the time in the bottom-right corner.
class _FlowText extends StatelessWidget {
  const _FlowText(this.text,
      {required this.size, required this.color, required this.link, this.meta});
  final String text;
  final double size;
  final Color color, link;
  final _Meta? meta;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: size, color: color, height: 1.25);
    final content = linkSpans(text, TextStyle(color: link));
    if (meta == null) return Text.rich(TextSpan(style: style, children: content));
    return Stack(children: [
      Text.rich(TextSpan(style: style, children: [
        ...content,
        WidgetSpan(child: SizedBox(width: _Meta.width(context, meta!.chat, meta!.message) + 6, height: 12)),
      ])),
      // Sits a little below the text's baseline.
      Positioned(right: 0, bottom: -1, child: meta!),
    ]);
  }
}

class _Quote extends StatelessWidget {
  const _Quote({
    required this.name,
    required this.text,
    required this.color,
    required this.textColor,
    required this.size,
    required this.onTap,
  });
  final String name, text;
  final Color color, textColor;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4, top: 1),
        child: GestureDetector(
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                border: Border(left: BorderSide(color: color, width: 3)),
              ),
              padding: const EdgeInsets.fromLTRB(7, 3, 8, 3),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: size, color: color, fontWeight: FontWeight.w500)),
                Text(text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: size, color: textColor)),
              ]),
            ),
          ),
        ),
      );
}

/// A details line with the message's time at its right end.
class _LastLine extends StatelessWidget {
  const _LastLine({required this.text, this.meta, this.minWidth = 0});
  final Widget text;
  final Widget? meta;
  final double minWidth;

  @override
  Widget build(BuildContext context) => meta == null
      ? text
      // A second line when large text leaves no room beside it.
      : ConstrainedBox(
          constraints: BoxConstraints(minWidth: minWidth),
          child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 12,
              children: [text, meta!]),
        );
}

Widget _disc(Color color, Widget child) => Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: child,
    );

Color _onAccent(BuildContext context) =>
    isDark(context) ? const Color(0xFF2B4764) : Colors.white;

class _FileRow extends StatelessWidget {
  const _FileRow(
      {required this.message,
      required this.accent,
      required this.textColor,
      required this.size,
      this.meta,
      required this.onDownload});
  final Widget? meta;
  final VoidCallback onDownload;
  final Message message;
  final Color accent, textColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final length = m.media == null ? mediaSizeLabel(m) : sizeLabel(m.fileSize);
    final name = m.fileName ?? m.text;
    final ext = name.contains('.') ? name.split('.').last.toUpperCase() : 'FILE';
    Widget row(VoidCallback onTap, Widget disc) => InkWell(
          onTap: onTap,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            disc,
            const SizedBox(width: 10),
            Flexible(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: size, color: textColor, fontWeight: FontWeight.w500)),
                _LastLine(
                    text: Text('$length · $ext',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: accent)),
                    meta: meta,
                    minWidth: 176),
              ]),
            ),
          ]),
        );
    if (m.notDownloaded) {
      return DownloadButton(
        key: ValueKey('download-${m.id}'),
        color: context.tg.unread,
        done: onDownload,
        builder: row,
      );
    }
    return row(
        () => toast(
            context,
            m.media == null
                ? 'Simulated file: there is nothing to download'
                : Media.resolve(m.media) == null
                    ? 'This file is missing from the device'
                    : 'Stored in the app. Opening files is not supported.'),
        _disc(accent, Icon(Icons.insert_drive_file, color: _onAccent(context))));
  }
}

/// Voice or audio message. Plays the attached file; without one the waveform
/// advances silently.
class _VoiceRow extends StatefulWidget {
  const _VoiceRow({super.key, required this.message, required this.accent, this.meta});

  /// Time and ticks, shown on the line of the length.
  final Widget? meta;
  final Message message;
  final Color accent;

  @override
  State<_VoiceRow> createState() => _VoiceRowState();
}

class _VoiceRowState extends State<_VoiceRow> {
  /// The row that is playing, so starting another one pauses it.
  static _VoiceRowState? _active;

  Timer? _timer;
  AudioHandle? _audio;
  final List<StreamSubscription<Object?>> _listening = [];
  bool _playing = false;
  double _progress = 0;
  int _speed = 1;

  int get _total => widget.message.duration.clamp(1, 36000) * 1000;

  void _toggle() {
    if (_playing) return _pause();
    _active?._pause();
    _active = this;
    final file = Media.resolve(widget.message.media);
    if (file != null) {
      _playFile(file.path);
    } else {
      _simulate();
    }
  }

  Future<void> _playFile(String path) async {
    var audio = _audio;
    final resume = audio != null && _progress > 0;
    if (audio == null) {
      audio = _audio = ChatDevices.instance.audio();
      _listening.add(audio.position.listen((p) {
        if (mounted) setState(() => _progress = (p.inMilliseconds / _total).clamp(0, 1));
      }));
      _listening.add(audio.completed.listen((_) {
        if (mounted) {
          setState(() {
            _playing = false;
            _progress = 0;
          });
        }
      }));
    }
    setState(() => _playing = true);
    try {
      await (resume ? audio.resume() : audio.play(path, _speed.toDouble()));
    } catch (e) {
      debugPrint('Playback failed: $e');
      if (!mounted) return;
      setState(() => _playing = false);
      toast(context, 'This audio cannot be played');
    }
  }

  void _simulate() {
    if (_progress == 0) {
      toast(context,
          widget.message.media == null ? 'Simulated playback: no audio' : 'Audio file is missing');
    }
    setState(() {
      _playing = true;
      _timer = Timer.periodic(const Duration(milliseconds: 200), (t) {
        setState(() {
          _progress += 200 * _speed / _total;
          if (_progress >= 1) {
            _progress = 0;
            _playing = false;
            t.cancel();
          }
        });
      });
    });
  }

  void _pause() {
    if (!_playing || !mounted) return;
    _timer?.cancel();
    _audio?.pause().ignore();
    setState(() => _playing = false);
  }

  @override
  void dispose() {
    if (_active == this) _active = null;
    _timer?.cancel();
    for (final s in _listening) {
      s.cancel();
    }
    _audio?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.message;
    final track = m.type == MessageType.audio;
    final shown = _playing || _progress > 0 ? (m.duration * _progress).floor() : m.duration;
    final small = TextStyle(fontSize: 13, color: widget.accent);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      GestureDetector(
        key: ValueKey('play-${m.id}'),
        onTap: _toggle,
        child: _disc(widget.accent,
            Icon(_playing ? Icons.pause : Icons.play_arrow, color: _onAccent(context), size: 28)),
      ),
      const SizedBox(width: 10),
      Flexible(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (track)
            Text(m.fileName ?? 'Audio',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 15, color: widget.accent, fontWeight: FontWeight.w500)),
          CustomPaint(
            size: Size(widget.meta == null ? 128 : 176, 20),
            painter: WaveformPainter(
                m.seed, _progress, widget.accent, widget.accent.withValues(alpha: 0.35)),
          ),
          const SizedBox(height: 4),
          _LastLine(
              text: Text(
                  track && m.fileSize > 0
                      ? '${durationLabel(shown)} · ${sizeLabel(m.fileSize)}'
                      : durationLabel(shown),
                  maxLines: 1,
                  style: small),
              meta: widget.meta,
              minWidth: 176),
        ]),
      ),
      if (_playing || _progress > 0)
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(36, 36), padding: EdgeInsets.zero),
          onPressed: () {
            setState(() => _speed = _speed == 1 ? 2 : 1);
            _audio?.setRate(_speed.toDouble()).ignore();
          },
          child: Text('${_speed}X', style: TextStyle(color: widget.accent, fontSize: 12)),
        ),
    ]);
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.message, required this.accent, required this.textColor, required this.onTap});
  final Message message;
  final Color accent, textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lines = message.text.split('\n');
    return InkWell(
      onTap: onTap,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Avatar(id: lines.first, name: lines.first, size: 44),
        const SizedBox(width: 10),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(lines.first, style: TextStyle(fontSize: 15, color: accent, fontWeight: FontWeight.w500)),
            if (lines.length > 1) Text(lines[1], style: TextStyle(fontSize: 13, color: textColor)),
          ]),
        ),
        const SizedBox(width: 20),
      ]),
    );
  }
}

class _Poll extends StatelessWidget {
  const _Poll({
    required this.chat,
    required this.message,
    required this.accent,
    required this.textColor,
    required this.size,
    required this.width,
    required this.onVote,
  });
  final Chat chat;
  final Message message;
  final Color accent, textColor;
  final double size, width;
  final ValueChanged<int> onVote;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final total = m.votes.fold<int>(0, (a, b) => a + b);
    final voted = m.myVote != null;
    final faded = textColor.withValues(alpha: 0.55);
    return SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(m.text, style: TextStyle(fontSize: size, color: textColor, fontWeight: FontWeight.w500)),
        Text('Anonymous Poll', style: TextStyle(fontSize: 13, color: faded)),
        const SizedBox(height: 4),
        for (var i = 0; i < m.options.length; i++)
          InkWell(
            onTap: voted ? null : () => onVote(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 38,
                  child: voted
                      ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${total == 0 ? 0 : (m.votes[i] * 100 / total).round()}%',
                              style: TextStyle(fontSize: 13, color: textColor, fontWeight: FontWeight.w500)),
                          if (m.myVote == i) Icon(Icons.check_circle, size: 14, color: accent),
                        ])
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: Icon(Icons.radio_button_unchecked, size: 22, color: faded),
                        ),
                ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m.options[i], style: TextStyle(fontSize: size - 1, color: textColor)),
                    if (voted) ...[
                      const SizedBox(height: 4),
                      FractionallySizedBox(
                        widthFactor: total == 0 ? 0.02 : (m.votes[i] / total).clamp(0.02, 1),
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(2)),
                        ),
                      ),
                    ],
                  ]),
                ),
              ]),
            ),
          ),
        Center(
          child: Text(total == 0 ? 'No votes yet' : '$total vote${total == 1 ? '' : 's'}',
              style: TextStyle(fontSize: 13, color: faded)),
        ),
      ]),
    );
  }
}

class _ReactionChip extends StatelessWidget {
  const _ReactionChip({
    required this.emoji,
    required this.count,
    required this.mine,
    required this.outgoing,
    required this.onTap,
  });
  final String emoji;
  final int count;
  final bool mine, outgoing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = bubbleAccent(context, outgoing);
    return GestureDetector(
      key: ValueKey('reaction-$emoji'),
      onTap: onTap,
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: mine ? accent : accent.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 4),
          Text(compactCount(count),
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: mine ? _onAccent(context) : accent)),
        ]),
      ),
    );
  }
}
