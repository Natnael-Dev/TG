import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import 'chat_common.dart';
import 'sim.dart';

/// Changes anything about one message, from either side.
class MessageEditor extends StatefulWidget {
  const MessageEditor({super.key, required this.chatId, required this.messageId});
  final String chatId, messageId;

  @override
  State<MessageEditor> createState() => _MessageEditorState();
}

class _MessageEditorState extends State<MessageEditor> {
  final _text = TextEditingController();
  final _forwarded = TextEditingController();
  final _views = TextEditingController();
  final _duration = TextEditingController();

  bool _loaded = false, _edited = false, _senderChanged = false, _notDownloaded = false;
  String? _sender, _replyTo;
  late DateTime _time;
  late MessageStatus _status;
  late Map<String, int> _reactions;

  Message? get _message =>
      context.store.chat(widget.chatId)?.messages.where((m) => m.id == widget.messageId).firstOrNull;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final m = _message;
    if (_loaded || m == null) return;
    _loaded = true;
    final chat = context.store.chat(widget.chatId)!;
    _text.text = m.text;
    _forwarded.text = m.forwardedFrom ?? '';
    _views.text = '${m.views}';
    _duration.text = '${m.duration}';
    _edited = m.edited;
    _notDownloaded = m.notDownloaded;
    _sender = m.outgoing ? null : (m.senderId ?? chat.contactId ?? '');
    _replyTo = m.replyToId;
    _time = m.time;
    _status = m.status;
    _reactions = {...m.reactions};
  }

  @override
  void dispose() {
    for (final c in [_text, _forwarded, _views, _duration]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final store = context.store;
    final m = _message;
    if (m == null) return Navigator.pop(context);
    final text = _text.text.trim();
    if (text.isEmpty && (m.type == MessageType.text || m.type == MessageType.service)) {
      return toast(context, 'Message cannot be empty');
    }
    final forwarded = _forwarded.text.trim();
    store.updateMessage(widget.chatId, m.id, (m) {
      m.text = text;
      // Seconds are kept unless the time was changed.
      m.time = _time;
      if (_senderChanged) {
        m.senderId = _sender;
        m.outgoing = _sender == null;
      }
      if (m.outgoing) m.status = _status;
      m.edited = _edited;
      m.notDownloaded = _notDownloaded;
      m.forwardedFrom = forwarded.isEmpty ? null : forwarded;
      m.replyToId = _replyTo;
      m.views = int.tryParse(_views.text) ?? m.views;
      m.duration = int.tryParse(_duration.text) ?? m.duration;
      m.reactions
        ..clear()
        ..addAll(_reactions);
      if (m.myReaction != null && !_reactions.containsKey(m.myReaction)) m.myReaction = null;
    });
    Navigator.pop(context);
  }

  Widget _field(String key, TextEditingController c, String label, {bool number = false, int? lines = 1}) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(21, 4, 21, 4),
        child: TextField(
          key: ValueKey(key),
          controller: c,
          minLines: 1,
          maxLines: lines,
          keyboardType: number ? TextInputType.number : TextInputType.multiline,
          decoration: InputDecoration(labelText: label),
        ),
      );

  Future<void> _pickSender(Chat chat) async {
    final picked = await pickSide(context, chat, current: _sender);
    if (picked == null || !mounted) return;
    setState(() {
      _sender = picked.isEmpty ? null : picked;
      _senderChanged = true;
    });
  }

  void _react(String emoji, int by) => setState(() {
        final n = (_reactions[emoji] ?? 0) + by;
        n <= 0 ? _reactions.remove(emoji) : _reactions[emoji] = n;
      });

  Future<void> _setCount(String emoji) async {
    final count = await showDialog<int>(
        context: context, builder: (_) => _CountDialog(initial: _reactions[emoji] ?? 0));
    if (count != null && mounted) _react(emoji, count - (_reactions[emoji] ?? 0));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final chat = store.chat(widget.chatId);
    final m = _message;
    if (chat == null || m == null) {
      return Scaffold(
          appBar: AppBar(),
          body: const EmptyState(icon: Icons.search_off, title: 'This message no longer exists'));
    }
    final service = m.type == MessageType.service;
    final quoted = chat.messages.where((x) => x.id == _replyTo).firstOrNull;
    final sender = _sender == null ? 'You' : (store.contact(_sender)?.name ?? m.senderName ?? chat.title);
    return EmojiText(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit message'),
          actions: [
            IconButton(tooltip: 'Save message', icon: const Icon(Icons.check), onPressed: _save),
          ],
        ),
        body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
          _field('edit-text', _text,
              switch (m.type) {
                MessageType.text || MessageType.service => 'Text',
                MessageType.poll => 'Question',
                MessageType.location => 'Place name',
                MessageType.file => 'File name',
                MessageType.sticker => 'Emoji',
                MessageType.contact => 'Name and phone',
                _ => 'Caption',
              },
              lines: null),
          SettingsRow(
            icon: Icons.event,
            title: 'Date and time',
            subtitle: whenLabel(_time, store.clock()),
            onTap: () async {
              final picked = await pickDateTime(context, _time);
              if (picked != null && mounted) setState(() => _time = picked);
            },
          ),
          if (const [MessageType.photo, MessageType.video, MessageType.file].contains(m.type))
            SwitchRow(
              title: 'Not downloaded yet',
              subtitle: 'Blurred with a download button; tapping it downloads',
              value: _notDownloaded,
              onChanged: (v) => setState(() => _notDownloaded = v),
            ),
          if (!service) ...[
            if (hasSides(store, chat))
              SettingsRow(
                icon: Icons.person_outline,
                title: 'Sender',
                subtitle: sender,
                onTap: () => _pickSender(chat),
              ),
            if (_sender == null) ...[
              const SectionHeader('Status'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 21),
                child: Wrap(spacing: 8, children: [
                  for (final s in MessageStatus.values)
                    ChoiceChip(
                      label: Text(s.name),
                      selected: _status == s,
                      onSelected: (_) => setState(() => _status = s),
                    ),
                ]),
              ),
            ],
            SwitchRow(title: 'Marked as edited', value: _edited, onChanged: (v) => setState(() => _edited = v)),
            _field('edit-forwarded', _forwarded, 'Forwarded from'),
            if (_replyTo != null)
              SettingsRow(
                icon: Icons.reply,
                title: 'Reply to',
                subtitle: quoted?.preview ?? 'Deleted message',
                trailing: IconButton(
                  tooltip: 'Remove reply',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _replyTo = null),
                ),
              ),
            if (chat.kind == ChatKind.channel) _field('edit-views', _views, 'Views', number: true),
            if (const [MessageType.voice, MessageType.audio, MessageType.video].contains(m.type))
              _field('edit-duration', _duration, 'Duration in seconds', number: true),
            const SectionHeader('Reactions'),
            for (final r in _reactions.entries)
              SettingsRow(
                title: m.myReaction == r.key ? '${r.key}  (includes yours)' : r.key,
                onTap: () => _setCount(r.key),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                      tooltip: 'Fewer ${r.key}',
                      icon: const Icon(Icons.remove),
                      onPressed: () => _react(r.key, -1)),
                  Text('${r.value}', style: TextStyle(fontSize: 16, color: context.tg.accent)),
                  IconButton(
                      tooltip: 'More ${r.key}',
                      icon: const Icon(Icons.add),
                      onPressed: () => _react(r.key, 1)),
                ]),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 17),
              child: Wrap(children: [
                for (final e in quickReactions)
                  IconButton(
                    key: ValueKey('add-reaction-$e'),
                    tooltip: 'Add $e',
                    icon: Text(e, style: const TextStyle(fontSize: 24)),
                    onPressed: () => _react(e, 1),
                  ),
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}

class _CountDialog extends StatefulWidget {
  const _CountDialog({required this.initial});
  final int initial;

  @override
  State<_CountDialog> createState() => _CountDialogState();
}

class _CountDialogState extends State<_CountDialog> {
  late final _count = TextEditingController(text: '${widget.initial}');

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Reaction count'),
        content: TextField(controller: _count, autofocus: true, keyboardType: TextInputType.number),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, int.tryParse(_count.text)),
              child: const Text('OK')),
        ],
      );
}
