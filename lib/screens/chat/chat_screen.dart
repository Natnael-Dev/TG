import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import '../calls/call_screen.dart';
import '../profile/chat_info_screen.dart';
import 'attach_sheet.dart';
import 'chat_common.dart';
import 'composer.dart';
import 'forward_sheet.dart';
import 'message_bubble.dart';
import 'message_menu.dart';
import 'painters.dart';
import 'photo_viewer.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.chatId});
  final String chatId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _search = TextEditingController();
  final Map<String, GlobalKey> _keys = {};
  final Set<String> _selected = {};
  late final AppLifecycleListener _lifecycle;

  late AppStore _store;
  Chat? _opened;
  bool _ready = false;
  String? _previousOpen;
  String? _replyTo, _editing, _highlight, _unreadFrom;
  String _draftBeforeEdit = '';
  bool _searching = false, _showDown = false;
  int _match = 0, _pin = 0, _newBelow = 0;
  String? _lastId;

  String get _id => widget.chatId;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // Save the draft if the app is backgrounded while the chat is open.
    _lifecycle = AppLifecycleListener(onInactive: _saveDraft);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store = context.store;
    if (_ready) return;
    _ready = true;
    _previousOpen = _store.openChatId;
    _store.openChatId = _id;
    final c = _opened = _store.chat(_id);
    if (c == null) return;
    _input.text = c.draft;
    _lastId = c.last?.id;
    if (c.unread > 0 && c.messages.isNotEmpty) {
      final incoming = c.messages.where((m) => !m.outgoing).toList();
      if (incoming.isNotEmpty) {
        _unreadFrom = incoming[(incoming.length - c.unread).clamp(0, incoming.length - 1)].id;
      }
    }
  }

  void _saveDraft() =>
      _store.setDraft(_id, _editing == null ? _input.text.trim() : _draftBeforeEdit);

  @override
  void dispose() {
    final store = _store;
    final draft = _editing == null ? _input.text.trim() : _draftBeforeEdit;
    if (store.openChatId == _id) store.openChatId = _previousOpen;
    // Listeners must not be notified while the tree is being torn down.
    // Skipped if the chat was replaced meanwhile (log out resets the data).
    final opened = _opened;
    Future.microtask(() {
      if (identical(store.chat(_id), opened)) store.setDraft(_id, draft);
    });
    _lifecycle.dispose();
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    final show = _scroll.offset > 200;
    if (show != _showDown || (!show && _newBelow > 0)) {
      setState(() {
        _showDown = show;
        if (!show) _newBelow = 0;
      });
    }
  }

  void _toBottom() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    setState(() => _newBelow = 0);
  }

  /// Scrolls to a message, paging towards older items until it is built.
  Future<void> _jumpTo(String id) async {
    final c = _store.chat(_id);
    if (c == null || !c.messages.any((m) => m.id == id)) {
      toast(context, 'That message is no longer available');
      return;
    }
    setState(() => _highlight = id);
    final target = c.messages.indexWhere((m) => m.id == id);
    for (var step = 0; step < 200 && mounted; step++) {
      final ctx = _keys[id]?.currentContext;
      if (ctx != null && ctx.mounted) {
        await Scrollable.ensureVisible(ctx,
            alignment: 0.5, duration: const Duration(milliseconds: 200));
        break;
      }
      final older = c.messages.indexWhere((m) => _keys[m.id]?.currentContext != null) > target;
      final p = _scroll.position;
      _scroll.jumpTo((p.pixels + (older ? 1 : -1) * p.viewportDimension * 0.8)
          .clamp(0, p.maxScrollExtent));
      await WidgetsBinding.instance.endOfFrame;
    }
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (mounted && _highlight == id && !_searching) setState(() => _highlight = null);
  }

  // Sending

  void _send() {
    final text = _input.text.trim();
    if (_editing != null) {
      final m = _store.chat(_id)!.messages.where((m) => m.id == _editing).firstOrNull;
      // Captions may be cleared; a text message may not become empty.
      if (m != null && text.isEmpty && m.type == MessageType.text) {
        toast(context, 'Message cannot be empty');
        return;
      }
      if (m != null && text != m.text) _store.editMessage(_id, m.id, text);
      _cancelHeader();
      return;
    }
    if (text.isEmpty) return;
    final reply = _replyTo;
    _input.clear();
    setState(() => _replyTo = null);
    _store.send(_id, text, replyToId: reply);
    _toBottom();
  }

  void _sendOther(MessageType type, {String text = '', int seed = 0, int duration = 0, List<String>? options}) {
    final draft = _store.chat(_id)!.draft;
    _store.send(_id, text,
        type: type, seed: seed, duration: duration, options: options, replyToId: _replyTo);
    // send() clears the stored draft, but the typed text is still in the field.
    _store.chat(_id)!.draft = draft;
    setState(() => _replyTo = null);
    _toBottom();
  }

  Future<void> _attach() async {
    _focus.unfocus();
    final items = await showAttachSheet(context);
    if (items == null || !mounted) return;
    for (final a in items) {
      _sendOther(a.type, text: a.text, seed: a.seed, options: a.options);
    }
  }

  // Message actions

  void _startReply(Message m) {
    if (_editing != null) _cancelHeader();
    setState(() => _replyTo = m.id);
    _focus.requestFocus();
  }

  void _startEdit(Message m) {
    setState(() {
      if (_editing == null) _draftBeforeEdit = _input.text;
      _editing = m.id;
      _replyTo = null;
    });
    _input.text = m.text;
    _focus.requestFocus();
  }

  void _cancelHeader() {
    if (_editing != null) _input.text = _draftBeforeEdit;
    setState(() {
      _editing = null;
      _replyTo = null;
    });
  }

  Future<void> _copy(Iterable<Message> messages) async {
    final text = messages.map((m) => m.text.isEmpty ? m.preview : m.text).join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) chatToast(context, Icons.copy, 'Copied to clipboard');
  }

  Future<void> _forward(BuildContext context, List<Message> messages) async {
    final source = _store.chat(_id)!;
    final target = await pickForwardTarget(context);
    if (target == null || !context.mounted) return;
    for (final m in messages) {
      _store.send(target.id, m.text,
          type: m.type,
          seed: m.seed,
          duration: m.duration,
          options: m.type == MessageType.poll ? [...m.options] : null,
          forwardedFrom: m.forwardedFrom ??
              (m.outgoing ? _store.me.name : m.senderName ?? source.title));
    }
    if (mounted) setState(_selected.clear);
    chatToast(context, Icons.shortcut, 'Forwarded to ${target.title}');
  }

  Future<void> _delete(Set<String> ids) async {
    final ok = await confirm(context,
        title: ids.length == 1 ? 'Delete message' : 'Delete ${ids.length} messages',
        message: 'Are you sure? Messages are removed from this device only (simulation).');
    if (!ok || !mounted) return;
    if (ids.contains(_editing) || ids.contains(_replyTo)) _cancelHeader();
    _store.deleteMessages(_id, ids);
    setState(_selected.clear);
  }

  Future<void> _menu(Message m, Offset anchor) async {
    final chat = _store.chat(_id)!;
    final writable = canPost(chat) && !_store.blocked.contains(chat.contactId);
    final service = m.type == MessageType.service;
    HapticFeedback.mediumImpact();
    final result = await showMessageMenu(context, anchor: anchor, reactions: !service, items: [
      if (!service && writable) (MessageAction.reply, Icons.reply, 'Reply'),
      if (!service) (MessageAction.copy, Icons.copy, 'Copy'),
      if (writable &&
          m.outgoing &&
          m.forwardedFrom == null &&
          (m.type == MessageType.text || m.type == MessageType.photo))
        (MessageAction.edit, Icons.edit_outlined, 'Edit'),
      if (!service && writable)
        (MessageAction.pin, Icons.push_pin_outlined, m.pinned ? 'Unpin' : 'Pin'),
      if (!service) (MessageAction.forward, Icons.shortcut, 'Forward'),
      (MessageAction.select, Icons.check_circle_outline, 'Select'),
      (MessageAction.delete, Icons.delete_outline, 'Delete'),
    ]);
    if (result == null || !mounted) return;
    if (result.reaction != null) return _store.react(_id, m.id, result.reaction!);
    switch (result.action!) {
      case MessageAction.reply:
        _startReply(m);
      case MessageAction.copy:
        await _copy([m]);
      case MessageAction.edit:
        _startEdit(m);
      case MessageAction.pin:
        _store.togglePinMessage(_id, m.id);
      case MessageAction.forward:
        await _forward(context, [m]);
      case MessageAction.select:
        _focus.unfocus();
        setState(() => _selected.add(m.id));
      case MessageAction.delete:
        await _delete({m.id});
    }
  }

  void _openContact(Message m) {
    final name = m.text.split('\n').first;
    final contact = _store.contacts.where((c) => c.name == name).firstOrNull;
    if (contact == null) return toast(context, '$name is not in your contacts');
    final chat = _store.chatWithContact(contact.id);
    if (chat.id != _id) push(context, ChatScreen(chatId: chat.id));
  }

  // Header

  String _subtitle(Chat c) {
    if (_store.typing.contains(c.id)) return 'typing…';
    switch (c.kind) {
      case ChatKind.private:
        if (_store.blocked.contains(c.contactId)) return 'last seen a long time ago';
        final contact = _store.contact(c.contactId);
        return contact?.online ?? false ? 'online' : lastSeen(contact?.lastSeen, _store.clock());
      case ChatKind.group:
        return '${c.memberCount} member${c.memberCount == 1 ? '' : 's'}';
      case ChatKind.channel:
        return '${compactCount(c.memberCount)} subscriber${c.memberCount == 1 ? '' : 's'}';
      case ChatKind.bot:
        return 'bot';
      case ChatKind.saved:
        return '';
    }
  }

  PreferredSizeWidget _appBar(Chat c) {
    if (_selected.isNotEmpty) {
      final picked = c.messages.where((m) => _selected.contains(m.id)).toList();
      return AppBar(
        leading: IconButton(
            tooltip: 'Cancel selection',
            icon: const Icon(Icons.close),
            onPressed: () => setState(_selected.clear)),
        title: Text('${picked.length}'),
        actions: [
          IconButton(
              tooltip: 'Copy',
              icon: const Icon(Icons.copy),
              onPressed: () async {
                await _copy(picked);
                if (mounted) setState(_selected.clear);
              }),
          IconButton(
              tooltip: 'Forward',
              icon: const Icon(Icons.shortcut),
              onPressed: () => _forward(context, picked)),
          IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete({..._selected})),
        ],
      );
    }
    if (_searching) {
      return AppBar(
        leading: IconButton(
            tooltip: 'Close search',
            icon: const Icon(Icons.arrow_back),
            onPressed: _closeSearch),
        title: TextField(
          controller: _search,
          autofocus: true,
          style: TextStyle(fontSize: 18, color: context.tg.actionBarText),
          decoration: const InputDecoration(hintText: 'Search', border: InputBorder.none),
          onChanged: (_) {
            setState(() => _match = 0);
            _showMatch();
          },
        ),
      );
    }
    final subtitle = _subtitle(c);
    final highlighted = subtitle == 'online' || subtitle == 'typing…';
    final saved = c.kind == ChatKind.saved;
    return AppBar(
      titleSpacing: 0,
      leadingWidth: 48,
      leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.maybePop(context)),
      title: InkWell(
        key: const ValueKey('chat-header'),
        onTap: () => push(context, ChatInfoScreen(chatId: _id)),
        child: Row(children: [
          Avatar(id: c.id, name: c.title, size: 42, icon: saved ? Icons.bookmark : null),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(c.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                ),
                if (c.verified) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.verified, size: 17, color: context.tg.accent),
                ],
                if (c.muted) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.volume_off, size: 16, color: context.tg.actionBarSubtitle),
                ],
              ]),
              if (subtitle.isNotEmpty)
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 14,
                        color: highlighted ? context.tg.accent : context.tg.actionBarSubtitle)),
            ]),
          ),
        ]),
      ),
      actions: [
        if (c.kind == ChatKind.private && c.contactId != null && !_store.blocked.contains(c.contactId))
          IconButton(
              tooltip: 'Call',
              icon: const Icon(Icons.call_outlined),
              onPressed: () => push(context, CallScreen(contactId: c.contactId!))),
        PopupMenuButton<String>(
          tooltip: 'More options',
          onSelected: (v) => _overflow(v, c),
          itemBuilder: (_) => [
            _menuItem('search', Icons.search, 'Search'),
            if (!saved)
              _menuItem('mute', c.muted ? Icons.volume_up_outlined : Icons.volume_off_outlined,
                  c.muted ? 'Unmute' : 'Mute'),
            _menuItem('clear', Icons.cleaning_services_outlined, 'Clear history'),
            _menuItem('delete', Icons.delete_outline,
                c.kind == ChatKind.group || c.kind == ChatKind.channel ? 'Leave and delete' : 'Delete chat'),
          ],
        ),
      ],
    );
  }

  PopupMenuItem<String> _menuItem(String value, IconData icon, String label) => PopupMenuItem(
        value: value,
        child: Row(children: [
          Icon(icon, color: context.tg.secondaryText),
          const SizedBox(width: 16),
          Text(label),
        ]),
      );

  Future<void> _overflow(String value, Chat c) async {
    switch (value) {
      case 'search':
        _focus.unfocus();
        setState(() => _searching = true);
      case 'mute':
        _store.updateChat(_id, muted: !c.muted);
        toast(context, c.muted ? 'Notifications muted' : 'Notifications unmuted');
      case 'clear':
        if (await confirm(context,
                title: 'Clear history',
                message: 'Delete all messages in ${c.title}?',
                action: 'Clear') &&
            mounted) {
          _cancelHeader();
          _store.clearHistory(_id);
        }
      case 'delete':
        if (await confirm(context, title: 'Delete chat', message: 'Delete ${c.title}?') && mounted) {
          // Not maybePop: an open emoji panel would swallow it.
          Navigator.pop(context);
          _store.deleteChat(_id);
        }
    }
  }

  // Search

  /// Matching message ids, newest first.
  List<String> _matches(Chat c) {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return [
      for (final m in c.messages.reversed)
        if (m.type != MessageType.service && m.text.toLowerCase().contains(q)) m.id
    ];
  }

  void _showMatch() {
    final found = _matches(_store.chat(_id)!);
    if (found.isEmpty) {
      setState(() => _highlight = null);
    } else {
      _jumpTo(found[_match.clamp(0, found.length - 1)]);
    }
  }

  void _closeSearch() => setState(() {
        _searching = false;
        _highlight = null;
        _search.clear();
      });

  Widget _searchBar(Chat c) {
    final found = _matches(c);
    void move(int by) {
      setState(() => _match = (_match + by).clamp(0, found.length - 1));
      _showMatch();
    }

    return Material(
      color: context.tg.surface,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 52,
          child: Row(children: [
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                  _search.text.trim().isEmpty
                      ? 'Type to search'
                      : found.isEmpty
                          ? 'No results'
                          : '${_match + 1} of ${found.length}',
                  style: TextStyle(color: context.tg.secondaryText, fontSize: 15)),
            ),
            IconButton(
                tooltip: 'Older result',
                icon: const Icon(Icons.keyboard_arrow_up),
                onPressed: _match < found.length - 1 ? () => move(1) : null),
            IconButton(
                tooltip: 'Newer result',
                icon: const Icon(Icons.keyboard_arrow_down),
                onPressed: _match > 0 && found.isNotEmpty ? () => move(-1) : null),
          ]),
        ),
      ),
    );
  }

  // Body pieces

  Widget _pinnedBar(Chat c) {
    final pins = c.messages.where((m) => m.pinned).toList().reversed.toList();
    if (pins.isEmpty) return const SizedBox.shrink();
    final i = _pin % pins.length;
    final m = pins[i];
    return Material(
      color: context.tg.surface,
      elevation: 1,
      child: InkWell(
        key: const ValueKey('pinned-bar'),
        onTap: () {
          _jumpTo(m.id);
          setState(() => _pin = i + 1);
        },
        // Grows with large text.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Row(children: [
            const SizedBox(width: 14),
            // One segment per pinned message.
            Column(mainAxisSize: MainAxisSize.min, children: [
              for (var k = pins.length - 1; k >= 0; k--)
                if (pins.length <= 4 || (k - i).abs() < 3)
                  Container(
                    width: 2.5,
                    height: 34 / pins.length.clamp(1, 4) - 1,
                    margin: const EdgeInsets.only(bottom: 1),
                    color: context.tg.accent.withValues(alpha: k == i ? 1 : 0.35),
                  ),
            ]),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pins.length == 1 ? 'Pinned Message' : 'Pinned Message #${pins.length - i}',
                        style: TextStyle(
                            color: context.tg.accent, fontSize: 14, fontWeight: FontWeight.w500)),
                    Text(m.preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: context.tg.text, fontSize: 14)),
                  ]),
            ),
            IconButton(
              tooltip: 'Unpin',
              icon: Icon(Icons.close, color: context.tg.secondaryText),
              onPressed: () async {
                if (await confirm(context,
                        title: 'Unpin message',
                        message: 'Do you want to unpin this message?',
                        action: 'Unpin') &&
                    mounted) {
                  _store.togglePinMessage(_id, m.id);
                }
              },
            ),
          ]),
        ),
      ),
    );
  }

  Widget _pill(String text) => Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 24),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: isDark(context) ? const Color(0x99354251) : const Color(0x664A6B3A),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
        ),
      );

  bool _sameGroup(Message a, Message b) =>
      a.type != MessageType.service &&
      b.type != MessageType.service &&
      a.outgoing == b.outgoing &&
      a.senderName == b.senderName &&
      DateUtils.isSameDay(a.time, b.time) &&
      b.time.difference(a.time).inMinutes.abs() < 10;

  Widget _row(Chat c, int index, double width) {
    final m = c.messages[index];
    final older = index > 0 ? c.messages[index - 1] : null;
    final newer = index + 1 < c.messages.length ? c.messages[index + 1] : null;
    final joinedAbove = older != null && _sameGroup(older, m);
    final last = newer == null || !_sameGroup(m, newer);
    final newDay = older == null || !DateUtils.isSameDay(older.time, m.time);
    final groupIncoming = c.kind == ChatKind.group && !m.outgoing;
    final selecting = _selected.isNotEmpty;
    final selected = _selected.contains(m.id);
    final writable = canPost(c) && !_store.blocked.contains(c.contactId);

    void toggle() => setState(() => selected ? _selected.remove(m.id) : _selected.add(m.id));

    Widget content;
    if (m.type == MessageType.service) {
      content = _pill(m.text);
    } else {
      final bubble = MessageBubble(
        chat: c,
        message: m,
        joinedAbove: joinedAbove,
        lastInGroup: last,
        maxWidth: width - 72 - (groupIncoming ? 46 : 0),
        actions: BubbleActions(
          openPhoto: (p) {
            _focus.unfocus();
            push(
                context,
                PhotoViewer(
                    chatId: _id, messageId: p.id, onForward: (ctx, photo) => _forward(ctx, [photo])));
          },
          openContact: _openContact,
          jumpTo: _jumpTo,
          react: (m, e) => _store.react(_id, m.id, e),
          vote: (m, i) => _store.vote(_id, m.id, i),
        ),
      );
      content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9),
        child: Row(
          mainAxisAlignment: m.outgoing ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (groupIncoming)
              SizedBox(
                width: 46,
                child: last && m.senderName != null
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: Avatar(id: m.senderName!, name: m.senderName!, size: 38))
                    : null,
              ),
            bubble,
          ],
        ),
      );
    }

    content = _SwipeToReply(
      enabled: !selecting && writable && m.type != MessageType.service,
      onReply: () => _startReply(m),
      child: content,
    );

    Offset anchor = Offset.zero;
    return Column(
      key: _keys.putIfAbsent(m.id, GlobalKey.new),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (newDay) _pill(dayLabel(m.time, _store.clock())),
        if (m.id == _unreadFrom)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(vertical: 4),
            color: context.tg.surface.withValues(alpha: 0.85),
            child: Text('Unread Messages',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.tg.accent, fontWeight: FontWeight.w500)),
          ),
        GestureDetector(
          key: ValueKey('message-${m.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: selecting ? toggle : null,
          onDoubleTap: !selecting && m.type != MessageType.service
              ? () {
                  HapticFeedback.lightImpact();
                  _store.react(_id, m.id, '❤️');
                }
              : null,
          onLongPressStart: (d) => anchor = d.globalPosition,
          onLongPress: selecting ? toggle : () => _menu(m, anchor),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            color: selected || _highlight == m.id
                ? context.tg.accent.withValues(alpha: 0.22)
                : context.tg.accent.withValues(alpha: 0),
            padding: EdgeInsets.only(top: 1, bottom: last ? 3 : 0),
            child: Row(children: [
              if (selecting)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    selected ? Icons.check_circle : Icons.circle_outlined,
                    color: selected ? context.tg.accent : Colors.white,
                  ),
                ),
              // While selecting, taps anywhere on the row toggle it.
              Expanded(child: IgnorePointer(ignoring: selecting, child: content)),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _empty(Chat c) {
    final saved = c.kind == ChatKind.saved;
    final writable = canPost(c) && !_store.blocked.contains(c.contactId);
    return Center(
      child: SingleChildScrollView(
        child: Container(
          width: 240,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark(context) ? const Color(0xCC354251) : const Color(0x804A6B3A),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(saved ? 'Your Saved Messages' : 'No messages here yet...',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Text(
                saved
                    ? 'Forward messages here to keep them. Stored only on this device.'
                    : writable
                        ? 'Send a message or tap the greeting below.'
                        : 'Nothing has been posted.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 14)),
            if (writable && !saved)
              IconButton(
                tooltip: 'Send greeting',
                onPressed: () => _sendOther(MessageType.text, text: '👋'),
                icon: const Text('👋', style: TextStyle(fontSize: 56)),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _bottomButton(String label, VoidCallback onPressed, {Color? color}) => Material(
        color: context.tg.surface,
        child: SafeArea(
          top: false,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              height: 52,
              width: double.infinity,
              child: Center(
                child: Text(label,
                    style: TextStyle(
                        color: color ?? context.tg.accent, fontSize: 15, fontWeight: FontWeight.w500)),
              ),
            ),
          ),
        ),
      );

  Widget _bottom(Chat c) {
    if (_selected.isNotEmpty) {
      final picked = c.messages.where((m) => _selected.contains(m.id)).toList();
      final single = picked.length == 1 && picked.first.type != MessageType.service;
      return _bottomButton(single && canPost(c) ? 'Reply' : 'Forward', () {
        if (single && canPost(c)) {
          setState(_selected.clear);
          _startReply(picked.first);
        } else {
          _forward(context, picked);
        }
      });
    }
    if (_searching) return _searchBar(c);
    if (_store.blocked.contains(c.contactId)) {
      return _bottomButton('UNBLOCK USER', () => _store.setBlocked(c.contactId!, false),
          color: context.tg.destructive);
    }
    if (!canPost(c)) {
      return _bottomButton(c.muted ? 'UNMUTE' : 'MUTE', () => _store.updateChat(_id, muted: !c.muted));
    }
    if (c.kind == ChatKind.bot && c.messages.isEmpty) {
      return _bottomButton('START', () => _sendOther(MessageType.text, text: '/start'));
    }
    final target = c.messages.where((m) => m.id == (_editing ?? _replyTo)).firstOrNull;
    return Composer(
      controller: _input,
      focusNode: _focus,
      editing: _editing != null,
      header: target == null
          ? null
          : _editing != null
              ? (icon: Icons.edit_outlined, title: 'Edit Message', text: target.preview)
              : (icon: Icons.reply, title: 'Reply to ${authorName(c, target)}', text: target.preview),
      onCancelHeader: _cancelHeader,
      onSend: _send,
      onAttach: _attach,
      onVoice: (s) => _sendOther(MessageType.voice, duration: s, seed: s * 7 + c.messages.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    _store = context.store;
    final c = _store.chat(_id);
    if (c == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.chat_bubble_outline, title: 'This chat no longer exists'),
      );
    }
    if (c.unread > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _store.markRead(_id);
      });
    }
    // Count arrivals while the user is reading older messages.
    if (c.last?.id != _lastId) {
      final known = c.messages.indexWhere((m) => m.id == _lastId);
      if (_showDown && known >= 0) {
        _newBelow += c.messages.skip(known + 1).where((m) => !m.outgoing).length;
      }
      _lastId = c.last?.id;
    }
    _selected.retainAll(c.messages.map((m) => m.id));
    final typing = _store.typing.contains(c.id);

    return PopScope(
      canPop: _selected.isEmpty && !_searching,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_selected.isNotEmpty) {
          setState(_selected.clear);
        } else if (_searching) {
          _closeSearch();
        }
      },
      child: EmojiText(
        child: Scaffold(
          appBar: _appBar(c),
          body: Stack(children: [
            const Positioned.fill(child: Wallpaper()),
            Column(children: [
              _pinnedBar(c),
              Expanded(
                child: Stack(children: [
                  if (c.messages.isEmpty && !typing)
                    _empty(c)
                  else
                    LayoutBuilder(
                      builder: (context, box) => Align(
                        alignment: Alignment.topCenter,
                        child: ListView.builder(
                          controller: _scroll,
                          reverse: true,
                          // A short history sits at the bottom, above the composer.
                          padding: const EdgeInsets.only(top: 4, bottom: 2),
                          itemCount: c.messages.length + (typing ? 1 : 0),
                          itemBuilder: (_, i) {
                            if (typing && i == 0) return const TypingBubble();
                            final index = c.messages.length - 1 - i + (typing ? 1 : 0);
                            return _row(c, index, box.maxWidth);
                          },
                        ),
                      ),
                    ),
                  if (_showDown)
                    Positioned(
                      right: 8,
                      bottom: 6,
                      child: Badge(
                        isLabelVisible: _newBelow > 0,
                        backgroundColor: context.tg.accent,
                        label: Text('$_newBelow'),
                        child: FloatingActionButton.small(
                          heroTag: null,
                          tooltip: 'Scroll to bottom',
                          shape: const CircleBorder(),
                          backgroundColor: context.tg.surface,
                          foregroundColor: context.tg.secondaryText,
                          onPressed: _toBottom,
                          child: const Icon(Icons.keyboard_arrow_down, size: 28),
                        ),
                      ),
                    ),
                ]),
              ),
              _bottom(c),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Drag a message to the left to reply to it.
class _SwipeToReply extends StatefulWidget {
  const _SwipeToReply({required this.enabled, required this.onReply, required this.child});
  final bool enabled;
  final VoidCallback onReply;
  final Widget child;

  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply> {
  static const _trigger = 48.0, _max = 72.0;
  double _dx = 0;
  bool _dragging = false;

  void _end() {
    if (_dx <= -_trigger) widget.onReply();
    setState(() {
      _dx = 0;
      _dragging = false;
    });
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onHorizontalDragStart: widget.enabled ? (_) => setState(() => _dragging = true) : null,
        onHorizontalDragUpdate: widget.enabled
            ? (d) {
                final next = (_dx + d.delta.dx).clamp(-_max, 0).toDouble();
                if (next <= -_trigger && _dx > -_trigger) HapticFeedback.lightImpact();
                setState(() => _dx = next);
              }
            : null,
        onHorizontalDragEnd: widget.enabled ? (_) => _end() : null,
        onHorizontalDragCancel: widget.enabled ? _end : null,
        child: Stack(alignment: Alignment.centerRight, children: [
          if (_dx < 0)
            Positioned(
              right: 12,
              child: Opacity(
                opacity: (-_dx / _trigger).clamp(0, 1),
                child: const CircleAvatar(
                  radius: 16,
                  backgroundColor: Color(0x66000000),
                  child: Icon(Icons.reply, size: 18, color: Colors.white),
                ),
              ),
            ),
          AnimatedContainer(
            duration: Duration(milliseconds: _dragging ? 0 : 200),
            transform: Matrix4.translationValues(_dx, 0, 0),
            child: widget.child,
          ),
        ]),
      );
}
