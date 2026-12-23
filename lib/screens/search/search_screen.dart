import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import '../chat/chat_screen.dart';
import '../home/chat_cell.dart';

/// Global search over chats, contacts and message text on this device.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  String _recentKey(String chatId) => 'recentSearch:$chatId';

  void _open(String chatId) {
    context.store.setToggle(_recentKey(chatId), true);
    push(context, ChatScreen(chatId: chatId));
  }

  Widget _header(String title, {VoidCallback? onClear}) => Container(
        color: context.tg.sectionGap,
        padding: const EdgeInsets.fromLTRB(21, 7, 21, 7),
        child: Row(children: [
          Expanded(
              child: Text(title,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: context.tg.secondaryText))),
          if (onClear != null)
            InkWell(onTap: onClear, child: Text('Clear', style: TextStyle(color: context.tg.accent))),
        ]),
      );

  /// [text] with the first occurrence of the query tinted.
  Widget _highlight(String text, String q, {TextStyle? style}) {
    final i = text.toLowerCase().indexOf(q);
    return Text.rich(
      i < 0 || q.isEmpty
          ? TextSpan(text: text)
          : TextSpan(children: [
              TextSpan(text: text.substring(0, i)),
              TextSpan(text: text.substring(i, i + q.length), style: TextStyle(color: context.tg.accent)),
              TextSpan(text: text.substring(i + q.length)),
            ]),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }

  Widget _tile({required Widget avatar, required Widget title, required Widget subtitle, String? time, required VoidCallback onTap}) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          child: Row(children: [
            avatar,
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: title),
                  if (time != null) Text(time, style: TextStyle(fontSize: 12, color: context.tg.secondaryText)),
                ]),
                const SizedBox(height: 3),
                subtitle,
              ]),
            ),
          ]),
        ),
      );

  static const _name = TextStyle(fontSize: 16, fontWeight: FontWeight.w500);

  String _chatSubtitle(Chat c) => switch (c.kind) {
        ChatKind.group => '${c.memberCount} members',
        ChatKind.channel => '${compactCount(c.memberCount)} subscribers',
        ChatKind.bot => 'bot',
        ChatKind.saved => 'your cloud notes (stored on this device)',
        ChatKind.private => context.store.contact(c.contactId)?.phone ?? '',
      };

  Widget _chatTile(Chat c, String q) => _tile(
        avatar: ChatAvatar(c, size: 46),
        title: _highlight(c.title, q, style: _name),
        subtitle: Text(_chatSubtitle(c), style: TextStyle(fontSize: 14, color: context.tg.secondaryText)),
        onTap: () => _open(c.id),
      );

  List<Widget> _suggestions() {
    final store = context.store;
    final frequent = store.visibleChats().where((c) => c.kind == ChatKind.private).take(8).toList();
    final recent = store.chats.where((c) => store.toggle(_recentKey(c.id), fallback: false)).toList();
    return [
      if (frequent.isNotEmpty)
        SizedBox(
          height: 96,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final c in frequent)
              InkWell(
                onTap: () => _open(c.id),
                child: SizedBox(
                  width: 76,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    ChatAvatar(c, size: 52),
                    const SizedBox(height: 6),
                    Text(c.title.split(' ').first,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                  ]),
                ),
              ),
          ]),
        ),
      if (recent.isNotEmpty) ...[
        _header('Recent', onClear: () {
          for (final c in recent) {
            store.setToggle(_recentKey(c.id), false);
          }
        }),
        for (final c in recent) _chatTile(c, ''),
      ] else
        Padding(
          padding: const EdgeInsets.all(32),
          child: Text('Search your chats, contacts and messages.',
              textAlign: TextAlign.center, style: TextStyle(color: context.tg.secondaryText)),
        ),
    ];
  }

  List<Widget> _results(String q) {
    final store = context.store;
    bool has(String s) => s.toLowerCase().contains(q);
    final chats = store.chats.where((c) => has(c.title)).toList();
    final shown = {for (final c in chats) c.contactId};
    final contacts = store.contacts
        .where((c) => !shown.contains(c.id) && (has(c.name) || has(c.username) || has(c.phone)))
        .toList();
    final messages = [
      for (final c in store.chats)
        for (final m in c.messages)
          if (m.type != MessageType.service && has(m.text)) (chat: c, message: m),
    ]..sort((a, b) => b.message.time.compareTo(a.message.time));
    return [
      if (chats.isNotEmpty) _header('Chats'),
      for (final c in chats) _chatTile(c, q),
      if (contacts.isNotEmpty) _header('Contacts'),
      for (final c in contacts)
        _tile(
          avatar: Avatar(id: c.id, name: c.name, size: 46),
          title: _highlight(c.name, q, style: _name),
          subtitle: _highlight(c.phone, q, style: TextStyle(fontSize: 14, color: context.tg.secondaryText)),
          onTap: () => _open(store.chatWithContact(c.id).id),
        ),
      if (messages.isNotEmpty) _header('Messages'),
      for (final r in messages)
        _tile(
          avatar: ChatAvatar(r.chat, size: 46),
          title: Text(r.chat.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: _name),
          time: listTime(r.message.time, store.clock()),
          subtitle: _highlight(_snippet(r.message.text, q), q,
              style: TextStyle(fontSize: 14, color: context.tg.secondaryText)),
          onTap: () => _open(r.chat.id),
        ),
    ];
  }

  /// Keeps the match visible on one line.
  String _snippet(String text, String q) {
    final flat = text.replaceAll('\n', ' ');
    final i = flat.toLowerCase().indexOf(q);
    if (i <= 24) return flat;
    var start = i - 16;
    // Never cut an emoji in half: half of one is not valid text.
    if (flat.codeUnitAt(start) & 0xFC00 == 0xDC00) start++;
    return '…${flat.substring(start)}';
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.text.trim().toLowerCase();
    final items = q.isEmpty ? _suggestions() : _results(q);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _query,
          autofocus: true,
          textInputAction: TextInputAction.search,
          style: const TextStyle(fontSize: 18),
          decoration: const InputDecoration(hintText: 'Search', border: InputBorder.none),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          if (_query.text.isNotEmpty)
            IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close),
                onPressed: () => setState(_query.clear)),
        ],
      ),
      body: items.isEmpty
          ? EmptyState(
              icon: Icons.search_off, title: 'No results', message: 'Nothing found for "${_query.text.trim()}".')
          : ListView(children: items),
    );
  }
}
