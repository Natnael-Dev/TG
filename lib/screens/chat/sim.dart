import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
export '../pickers.dart' show pickDateTime;
import 'chat_common.dart';

/// Controls for playing both sides of a conversation.

/// Whether messages in this chat can come from somebody other than the user.
bool hasSides(AppStore store, Chat c) =>
    (c.kind == ChatKind.private || c.kind == ChatKind.group) && store.othersIn(c).isNotEmpty;

/// The contact the composer currently writes as; null is the local user.
String? sideOf(AppStore store, Chat c) => hasSides(store, c)
    ? store.othersIn(c).where((p) => p.id == c.asSenderId).firstOrNull?.id
    : null;

String controlsHiddenKey(String chatId) => 'sim.hideControls.$chatId';

String whenLabel(DateTime t, DateTime now) => '${dayLabel(t, now)}, ${clockTime(t)}';

Future<T?> _sheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.tg.surface,
      builder: (ctx) => EmojiText(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8),
          child: SafeArea(child: child),
        ),
      ),
    );

/// Chooses who writes next. Returns the contact id, or '' for the local user.
Future<String?> pickSide(BuildContext context, Chat c, {String? current}) {
  final store = context.store;
  return _sheet<String>(
    context,
    ListView(shrinkWrap: true, children: [
      const SectionHeader('Send messages as'),
      for (final p in [store.me, ...store.othersIn(c)])
        ListTile(
          leading: Avatar(id: p.id, name: p.name, size: 40),
          title: Text(p.id == store.me.id ? '${p.name} (you)' : p.name),
          trailing: (current ?? store.me.id) == p.id ? const Icon(Icons.check) : null,
          onTap: () => Navigator.pop(context, p.id == store.me.id ? '' : p.id),
        ),
    ]),
  );
}

/// The row above the composer: who is writing, and at what time.
class SimBar extends StatelessWidget {
  const SimBar({
    super.key,
    required this.chat,
    required this.onSide,
    required this.onTime,
    required this.onResetTime,
  });
  final Chat chat;
  final VoidCallback onSide, onTime, onResetTime;

  Widget _pill(BuildContext context, {required Key key, required VoidCallback onTap, required List<Widget> children}) =>
      // Same soft shadow as the composer.
      DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 3, offset: Offset(0, 1))],
        ),
        child: Material(
          color: context.tg.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(5, 3, 8, 3),
              child: Row(mainAxisSize: MainAxisSize.min, children: children),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final sides = hasSides(store, chat);
    final cursor = chat.timeCursor;
    if (!sides && cursor == null) return const SizedBox.shrink();
    final id = sideOf(store, chat);
    final name = id == null ? 'You' : store.contact(id)!.name.split(' ').first;
    final style = TextStyle(fontSize: 13, color: context.tg.text);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(spacing: 6, runSpacing: 4, children: [
          if (sides)
            _pill(context, key: const ValueKey('sim-side'), onTap: onSide, children: [
              Avatar(id: id ?? store.me.id, name: id == null ? store.me.name : name, size: 20),
              const SizedBox(width: 6),
              Text('Sending as $name', style: style),
              const SizedBox(width: 4),
              Icon(Icons.swap_horiz, size: 16, color: context.tg.accent),
            ]),
          if (cursor != null)
            _pill(context, key: const ValueKey('sim-time'), onTap: onTime, children: [
              Icon(Icons.schedule, size: 20, color: context.tg.accent),
              const SizedBox(width: 6),
              Text(whenLabel(cursor, store.clock()), style: style),
              const SizedBox(width: 2),
              Semantics(
                button: true,
                label: 'Use current time',
                child: InkResponse(
                  key: const ValueKey('sim-time-reset'),
                  onTap: onResetTime,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Icon(Icons.close, size: 17, color: context.tg.secondaryText),
                  ),
                ),
              ),
            ]),
        ]),
      ),
    );
  }
}

enum SimAction { play, time, notice, markRead }

const playbackSpeeds = <double>[0.5, 1, 2, 4];

const _wallpapers = <int>[0xFFB7D3EA, 0xFFC8E6C9, 0xFFF8D7DA, 0xFFFFE0B2, 0xFFD1C4E9, 0xFF263238];

typedef SimChoice = ({SimAction action, double speed});

/// The simulator sheet of a chat. Switches apply at once; the returned action
/// is carried out by the chat screen.
Future<SimChoice?> showSimSheet(BuildContext context, String chatId) =>
    _sheet<SimChoice>(context, _SimSheet(chatId: chatId));

class _SimSheet extends StatefulWidget {
  const _SimSheet({required this.chatId});
  final String chatId;

  @override
  State<_SimSheet> createState() => _SimSheetState();
}

class _SimSheetState extends State<_SimSheet> {
  double _speed = 1;
  String? _actor;

  void _done(SimAction a) => Navigator.pop<SimChoice>(context, (action: a, speed: _speed));

  Widget _chips(List<Widget> children) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 21),
        child: Wrap(spacing: 8, runSpacing: 4, children: children),
      );

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final c = store.chat(widget.chatId);
    if (c == null) return const SizedBox.shrink();
    final others = hasSides(store, c) ? store.othersIn(c) : <Contact>[];
    final actor = others.any((p) => p.id == _actor)
        ? _actor
        : (sideOf(store, c) ?? others.firstOrNull?.id);
    final activity = store.activities[c.id]?.kind;
    final hidden = store.toggle(controlsHiddenKey(c.id), fallback: false);
    void save(VoidCallback change) {
      change();
      store.saveChat(c);
    }

    return ListView(shrinkWrap: true, children: [
      const SectionHeader('Playback'),
      SettingsRow(
        icon: Icons.play_circle_outline,
        title: 'Play conversation',
        subtitle: 'Replays from the start. Tap the chat to skip ahead.',
        onTap: c.messages.isEmpty ? null : () => _done(SimAction.play),
      ),
      _chips([
        for (final s in playbackSpeeds)
          ChoiceChip(
            label: Text('${s == s.round() ? s.round() : s}x'),
            selected: _speed == s,
            onSelected: (_) => setState(() => _speed = s),
          ),
      ]),
      const SectionHeader('Messages'),
      SettingsRow(
        icon: Icons.schedule,
        title: 'Set time for new messages',
        subtitle: c.timeCursor == null ? 'Now' : whenLabel(c.timeCursor!, store.clock()),
        onTap: () => _done(SimAction.time),
      ),
      SettingsRow(
        icon: Icons.info_outline,
        title: 'Insert service message',
        subtitle: 'Date, "joined", "missed call" and other notices',
        onTap: () => _done(SimAction.notice),
      ),
      if (others.isNotEmpty) ...[
        SettingsRow(
          icon: Icons.done_all,
          title: 'Mark as read by them',
          onTap: () => _done(SimAction.markRead),
        ),
        const SectionHeader('Show activity'),
        if (c.kind == ChatKind.group) ...[
          _chips([
            for (final p in others)
              ChoiceChip(
                label: Text(p.name.split(' ').first),
                selected: actor == p.id,
                onSelected: (_) => setState(() => _actor = p.id),
              ),
          ]),
          const Divider(),
        ],
        _chips([
          for (final kind in ActivityKind.values)
            ChoiceChip(
              label: Text(kind.label),
              selected: activity == kind,
              onSelected: (_) {
                store.setActivity(c.id, kind, senderId: actor);
                Navigator.pop(context);
              },
            ),
          ActionChip(
            label: const Text('Stop'),
            onPressed: activity == null
                ? null
                : () {
                    store.setActivity(c.id, null);
                    Navigator.pop(context);
                  },
          ),
        ]),
        SwitchRow(
          title: 'Auto-reply',
          subtitle: 'The other side answers your messages by itself',
          value: c.autoReply,
          onChanged: (v) => save(() => c.autoReply = v),
        ),
      ],
      const SectionHeader('Appearance'),
      SwitchRow(
        title: 'Hide simulator controls',
        subtitle: 'For clean screenshots. Long-press Send or use the chat menu to show them.',
        value: hidden,
        onChanged: (v) => store.setToggle(controlsHiddenKey(c.id), v),
      ),
      if (c.kind == ChatKind.private)
        SwitchRow(
          title: 'Secret chat style',
          value: c.secret,
          onChanged: (v) => save(() => c.secret = v),
        ),
      const SectionHeader('Wallpaper of this chat'),
      _chips([
        for (final color in <int?>[null, ..._wallpapers])
          Semantics(
            button: true,
            selected: c.wallpaper == color,
            label: color == null ? 'Default wallpaper' : 'Wallpaper colour',
            child: InkWell(
              key: ValueKey('wallpaper-$color'),
              customBorder: const CircleBorder(),
              onTap: () => save(() => c.wallpaper = color),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color == null ? context.tg.sectionGap : Color(color),
                  border: Border.all(
                      color: c.wallpaper == color ? context.tg.accent : context.tg.divider,
                      width: c.wallpaper == color ? 3 : 1),
                ),
                child: color == null ? Icon(Icons.block, size: 20, color: context.tg.secondaryText) : null,
              ),
            ),
          ),
      ]),
      const SizedBox(height: 16),
    ]);
  }
}

/// Text for a new service message, or null if cancelled.
Future<String?> askNotice(BuildContext context, String name) =>
    showDialog<String>(context: context, builder: (_) => EmojiText(child: _Notice(name: name)));

class _Notice extends StatefulWidget {
  const _Notice({required this.name});
  final String name;

  @override
  State<_Notice> createState() => _NoticeState();
}

class _NoticeState extends State<_Notice> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Service message'),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            key: const ValueKey('notice-text'),
            controller: _text,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'Notice shown in the chat'),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 6, children: [
            for (final preset in [
              '${widget.name} joined the group',
              '${widget.name} left the group',
              'Missed call from ${widget.name}',
              '${widget.name} pinned a message',
              'Today',
            ])
              ActionChip(
                  label: Text(preset),
                  onPressed: () => setState(() => _text.text = preset)),
          ]),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: _text.text.trim().isEmpty
                ? null
                : () => Navigator.pop(context, _text.text.trim()),
            child: const Text('Insert'),
          ),
        ],
      );
}
