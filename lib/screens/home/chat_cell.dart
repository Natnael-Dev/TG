import 'package:flutter/material.dart';

import '../../data/media.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import '../chat/media_widgets.dart' show MessagePhoto;

/// Avatar for a chat row, with the special Saved Messages and bot glyphs.
class ChatAvatar extends StatelessWidget {
  const ChatAvatar(this.chat, {super.key, this.size = 52});
  final Chat chat;
  final double size;

  @override
  Widget build(BuildContext context) => Avatar(
        // A picture set on the chat itself wins over the contact's.
        id: chat.photo != null ? chat.id : chat.contactId ?? chat.id,
        name: chat.title,
        size: size,
        icon: chat.kind == ChatKind.saved ? Icons.bookmark_rounded : null,
        online: context.store.contact(chat.contactId)?.online ?? false,
      );
}

class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key, this.muted = false});
  final int count;
  final bool muted;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 21, minHeight: 21),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: muted ? context.tg.unreadMuted : context.tg.unread,
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        width: count < 10 ? 21 : null,
        child: Text(compactCount(count),
            textScaler: TextScaler.noScaling,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
      );
}

class ChatCell extends StatelessWidget {
  const ChatCell({super.key, required this.chat, this.selected = false, this.onTap, this.onLongPress, this.onAvatarLongPress});
  final Chat chat;
  final bool selected;
  final VoidCallback? onTap, onLongPress, onAvatarLongPress;

  Widget _preview(BuildContext context) {
    final c = context.tg;
    final grey = TextStyle(fontSize: 16, height: 1.3, color: c.listMessage);
    Widget line(InlineSpan span) =>
        Text.rich(span, maxLines: 1, overflow: TextOverflow.ellipsis, style: grey);
    final activity = context.store.activityLabel(chat.id);
    if (activity != null) {
      return line(TextSpan(text: activity, style: TextStyle(color: c.accent)));
    }
    if (chat.draft.isNotEmpty) {
      return line(TextSpan(children: [
        TextSpan(text: 'Draft: ', style: TextStyle(color: c.destructive)),
        TextSpan(text: chat.draft.replaceAll('\n', ' ')),
      ]));
    }
    final m = chat.last;
    if (m == null) return line(const TextSpan(text: 'No messages yet'));
    if (m.type == MessageType.service) {
      return line(TextSpan(text: m.text, style: TextStyle(color: c.accent)));
    }
    final sender = chat.kind == ChatKind.group
        ? (m.outgoing ? 'You' : m.senderName?.split(' ').first)
        : null;
    final photo = m.type == MessageType.photo &&
        !m.notDownloaded &&
        (m.media == null || Media.resolve(m.media) != null);
    // What stands for an attachment is tinted; a caption or text is not.
    final labelled = switch (m.type) {
      MessageType.text => false,
      MessageType.photo || MessageType.video => m.text.isEmpty,
      _ => true,
    };
    return line(TextSpan(children: [
      if (sender != null) TextSpan(text: '$sender: ', style: TextStyle(color: c.listSender)),
      if (photo)
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.only(right: 5),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox.square(dimension: 18, child: MessagePhoto(m, cacheWidth: 72)),
            ),
          ),
        ),
      TextSpan(
          text: (photo && m.text.isNotEmpty ? m.text : m.preview).replaceAll('\n', ' '),
          style: labelled ? TextStyle(color: c.listAttachment) : null),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tg;
    final m = chat.last;
    return Material(
      color: selected
          ? c.accent.withValues(alpha: 0.12)
          : chat.pinned
              ? Color.alphaBlend(c.text.withValues(alpha: 0.03), c.background)
              : c.background,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Row(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 9, 13, 9),
            child: Stack(children: [
              GestureDetector(
                key: ValueKey('avatar-${chat.id}'),
                onLongPress: onAvatarLongPress,
                child: ChatAvatar(chat),
              ),
              if (selected)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    decoration: BoxDecoration(
                        color: c.check, shape: BoxShape.circle, border: Border.all(color: c.background, width: 2)),
                    child: const Icon(Icons.check, size: 16, color: Colors.white),
                  ),
                ),
            ]),
          ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 71),
              padding: const EdgeInsets.fromLTRB(0, 9, 14, 7),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.divider, width: 0.5))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Row(children: [
                      Flexible(
                        child: Text(chat.title,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.fade,
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w500, color: c.listName)),
                      ),
                      if (context.store.contact(chat.contactId)?.premium ?? false)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Icon(Icons.star_rounded, size: 17, color: c.accent, semanticLabel: 'Premium'),
                        ),
                      if (chat.verified)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Icon(Icons.verified, size: 17, color: c.accent, semanticLabel: 'Verified'),
                        ),
                      if (chat.muted)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Icon(Icons.volume_off, size: 16, color: c.muteIcon, semanticLabel: 'Muted'),
                        ),
                    ]),
                  ),
                  if (m != null) ...[
                    const SizedBox(width: 6),
                    if (m.outgoing && m.type != MessageType.service) ...[
                      Icon(
                        switch (m.status) {
                          MessageStatus.sending => Icons.access_time,
                          MessageStatus.sent => Icons.check,
                          MessageStatus.read => Icons.done_all,
                          MessageStatus.failed => Icons.error,
                        },
                        size: 17,
                        color: c.check,
                        semanticLabel: m.status.name,
                      ),
                      const SizedBox(width: 3),
                    ],
                    Text(listTime(m.time, context.store.clock()),
                        style: TextStyle(fontSize: 12, color: c.secondaryText)),
                  ],
                ]),
                const SizedBox(height: 3),
                Row(children: [
                  Expanded(child: _preview(context)),
                  if (chat.unread > 0) ...[
                    const SizedBox(width: 8),
                    CountBadge(chat.unread, muted: chat.muted),
                  ] else if (chat.pinned) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.push_pin, size: 18, color: c.pinnedIcon, semanticLabel: 'Pinned'),
                  ] else
                    const SizedBox(height: 21),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
