import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import 'chat_common.dart';
import 'painters.dart';

/// Actions a bubble's content can trigger.
class BubbleActions {
  const BubbleActions({
    required this.openPhoto,
    required this.openContact,
    required this.jumpTo,
    required this.react,
    required this.vote,
  });
  final ValueChanged<Message> openPhoto, openContact;
  final ValueChanged<String> jumpTo;
  final void Function(Message, String) react;
  final void Function(Message, int) vote;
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
  });
  final Chat chat;
  final Message message;
  final bool joinedAbove, lastInGroup;
  final BubbleActions actions;
  final double maxWidth;

  bool get _isMedia =>
      message.type == MessageType.photo || message.type == MessageType.location;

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
    final meta = _Meta(chat: chat, message: m, overMedia: _bareMedia);

    Widget pad(Widget child) =>
        Padding(padding: const EdgeInsets.symmetric(horizontal: 9), child: child);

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
    // Where the time goes when the content cannot flow around it.
    Widget metaRow() => pad(Align(alignment: Alignment.centerRight, child: meta));

    final body = <Widget>[...header];
    switch (m.type) {
      case MessageType.photo || MessageType.location:
        final isPhoto = m.type == MessageType.photo;
        final width = maxWidth.clamp(0, 270).toDouble();
        final aspect = isPhoto ? PhotoArt.aspectFor(m.seed) : 1.8;
        Widget media = SizedBox(
          width: width,
          height: (width / aspect).clamp(120, 330),
          child: GestureDetector(
            key: ValueKey('media-${m.id}'),
            onTap: isPhoto
                ? () => actions.openPhoto(m)
                : () => toast(context, 'Simulated location: no map service is connected'),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: isPhoto
                  ? Hero(tag: 'photo-${m.id}', child: PhotoArt(seed: m.seed))
                  : const MapArt(),
            ),
          ),
        );
        if (_bareMedia) {
          media = Stack(children: [media, Positioned(right: 6, bottom: 6, child: meta)]);
        }
        body.add(Padding(
          padding: EdgeInsets.fromLTRB(2, header.isEmpty ? 0 : 4, 2, 0),
          child: media,
        ));
        if (m.text.isNotEmpty) {
          body.add(pad(Padding(
            padding: const EdgeInsets.only(top: 5),
            child: _FlowText(m.text, size: size, color: textColor, meta: hasReactions ? null : meta),
          )));
        }
      case MessageType.file:
        body.add(pad(_FileRow(message: m, accent: accent, textColor: textColor, size: size)));
        if (!hasReactions) body.add(metaRow());
      case MessageType.voice:
        body.add(pad(_VoiceRow(key: ValueKey('voice-${m.id}'), message: m, accent: accent)));
        if (!hasReactions) body.add(metaRow());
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
      // Placeholders until each type has its own layout.
      case MessageType.text || MessageType.service || MessageType.video || MessageType.sticker || MessageType.audio:
        body.add(pad(_FlowText(m.text, size: size, color: textColor, meta: hasReactions ? null : meta)));
    }

    if (hasReactions) {
      body.add(pad(Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
          Flexible(
            child: Wrap(spacing: 4, runSpacing: 4, children: [
              for (final r in m.reactions.entries)
                _ReactionChip(
                    emoji: r.key,
                    count: r.value,
                    mine: m.myReaction == r.key,
                    outgoing: out,
                    onTap: () => actions.react(m, r.key)),
            ]),
          ),
          const SizedBox(width: 8),
          meta,
        ]),
      )));
    }

    final padding = _bareMedia
        ? const EdgeInsets.all(2)
        : EdgeInsets.fromLTRB(0, _isMedia && header.isEmpty ? 2 : 6, 0, 6);
    final column = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: body);

    return CustomPaint(
      painter: BubblePainter(
        color: out ? context.tg.bubbleOut : context.tg.bubbleIn,
        outgoing: out,
        joinedAbove: joinedAbove,
        tail: lastInGroup && !_bareMedia,
      ),
      child: Padding(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              // Captions wrap to the media width.
              maxWidth: _isMedia ? maxWidth.clamp(0, 270) + (_bareMedia ? 0 : 4) : maxWidth,
              minWidth: 60),
          child: IntrinsicWidth(child: column),
        ),
      ),
    );
  }
}

/// Edited flag, pin, channel views, time and delivery ticks.
class _Meta extends StatelessWidget {
  const _Meta({required this.chat, required this.message, this.overMedia = false});
  final Chat chat;
  final Message message;
  final bool overMedia;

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
    final ticks = overMedia ? Colors.white : (m.outgoing ? context.tg.check : color);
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
          color: ticks,
        ),
      ],
    ]);
    if (!overMedia) return row;
    return DecoratedBox(
      decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(10)),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), child: row),
    );
  }
}

/// Text whose last line leaves room for the time in the bottom-right corner.
class _FlowText extends StatelessWidget {
  const _FlowText(this.text, {required this.size, required this.color, this.meta});
  final String text;
  final double size;
  final Color color;
  final _Meta? meta;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: size, color: color, height: 1.25);
    if (meta == null) return Text(text, style: style);
    return Stack(children: [
      Text.rich(TextSpan(style: style, children: [
        TextSpan(text: text),
        WidgetSpan(child: SizedBox(width: _Meta.width(context, meta!.chat, meta!.message) + 6, height: 12)),
      ])),
      Positioned(right: 0, bottom: 0, child: meta!),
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
  const _FileRow({required this.message, required this.accent, required this.textColor, required this.size});
  final Message message;
  final Color accent, textColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final kb = 120 + message.text.length * 37;
    final ext = message.text.contains('.') ? message.text.split('.').last.toUpperCase() : 'FILE';
    return InkWell(
      onTap: () => toast(context, 'Simulated file: there is nothing to download'),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _disc(accent, Icon(Icons.insert_drive_file, color: _onAccent(context))),
        const SizedBox(width: 10),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(message.text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: size, color: textColor, fontWeight: FontWeight.w500)),
            Text('$kb KB · $ext', style: TextStyle(fontSize: 13, color: accent)),
          ]),
        ),
      ]),
    );
  }
}

/// Voice message with simulated playback (no audio exists).
class _VoiceRow extends StatefulWidget {
  const _VoiceRow({super.key, required this.message, required this.accent});
  final Message message;
  final Color accent;

  @override
  State<_VoiceRow> createState() => _VoiceRowState();
}

class _VoiceRowState extends State<_VoiceRow> {
  Timer? _timer;
  double _progress = 0;
  int _speed = 1;

  void _toggle() {
    if (_timer != null) {
      setState(() {
        _timer!.cancel();
        _timer = null;
      });
      return;
    }
    if (_progress == 0) toast(context, 'Simulated playback: no audio');
    final total = widget.message.duration.clamp(1, 3600) * 1000;
    setState(() {
      _timer = Timer.periodic(const Duration(milliseconds: 200), (t) {
        setState(() {
          _progress += 200 * _speed / total;
          if (_progress >= 1) {
            _progress = 0;
            t.cancel();
            _timer = null;
          }
        });
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.message;
    final playing = _timer != null;
    final shown = playing || _progress > 0 ? (m.duration * _progress).floor() : m.duration;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      GestureDetector(
        onTap: _toggle,
        child: _disc(widget.accent,
            Icon(playing ? Icons.pause : Icons.play_arrow, color: _onAccent(context), size: 28)),
      ),
      const SizedBox(width: 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CustomPaint(
          size: const Size(128, 20),
          painter: WaveformPainter(
              m.seed, _progress, widget.accent, widget.accent.withValues(alpha: 0.35)),
        ),
        const SizedBox(height: 4),
        Text(durationLabel(shown), style: TextStyle(fontSize: 13, color: widget.accent)),
      ]),
      if (playing || _progress > 0)
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(36, 36), padding: EdgeInsets.zero),
          onPressed: () => setState(() => _speed = _speed == 1 ? 2 : 1),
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
