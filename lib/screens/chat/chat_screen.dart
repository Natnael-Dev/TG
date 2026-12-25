import 'dart:async';

import 'package:flutter/foundation.dart' show mergeSort;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/media.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import '../calls/call_screen.dart';
import '../profile/chat_info_screen.dart';
import '../profile/quick_edit.dart';
import 'attach_sheet.dart';
import 'chat_common.dart';
import 'composer.dart';
import 'date_sheet.dart';
import 'forward_sheet.dart';
import 'header.dart';
import 'media_widgets.dart';
import 'message_bubble.dart';
import 'message_editor.dart';
import 'message_menu.dart';
import 'painters.dart';
import 'photo_viewer.dart';
import 'sim.dart';
import 'stickers.dart';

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
  final Map<String, GlobalKey> _keys = {}, _timeKeys = {};

  /// Height of the floating header, which the history scrolls under.
  final _headerSpace = ValueNotifier<double>(0);
  final Set<String> _selected = {};

  /// Day of the topmost message, floating under the header while scrolling.
  final _floatingDay = ValueNotifier<DateTime?>(null);
  final _floatingShown = ValueNotifier<bool>(false);
  Timer? _floatingTimer;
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

  // Playback: the first [_shown] of [_replay] are on screen. Nothing is stored.
  List<Message>? _replay;
  int _shown = 0;
  double _speed = 1;
  bool _replayActing = false;
  Timer? _replayTimer;
  final _blank = TextEditingController();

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
    _replayTimer?.cancel();
    _blank.dispose();
    _lifecycle.dispose();
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    _search.dispose();
    _headerSpace.dispose();
    _floatingTimer?.cancel();
    _floatingDay.dispose();
    _floatingShown.dispose();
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

  /// Shows the day being read at the top of the history, as Telegram does while
  /// it moves, unless that day's own date is already there.
  bool _onHistoryScroll(ScrollNotification n) {
    if (n is ScrollUpdateNotification) {
      final c = _store.chat(_id);
      final area = n.context?.findRenderObject();
      if (c == null || area is! RenderBox || !area.attached) return false;
      final line = area.localToGlobal(Offset(0, _headerSpace.value)).dy;
      Message? top;
      var y = 0.0;
      for (final m in (_replay?.take(_shown) ?? c.messages)) {
        final box = _keys[m.id]?.currentContext?.findRenderObject();
        if (box is! RenderBox || !box.attached || !box.hasSize) continue;
        y = box.localToGlobal(Offset.zero).dy;
        if (y + box.size.height <= line) continue;
        top = m;
        break;
      }
      final i = top == null ? -1 : c.messages.indexOf(top);
      final startsDay =
          i == 0 || (i > 0 && !DateUtils.isSameDay(c.messages[i - 1].time, c.messages[i].time));
      _floatingDay.value = top == null ? null : DateUtils.dateOnly(top.time);
      _floatingShown.value = top != null && !(startsDay && y > line - 14);
      _floatingTimer?.cancel();
    } else if (n is ScrollEndNotification) {
      _floatingTimer?.cancel();
      _floatingTimer = Timer(const Duration(milliseconds: 1000), () => _floatingShown.value = false);
    }
    return false;
  }

  Widget _floatingDate() => Positioned(
        left: 0,
        right: 0,
        top: 0,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: ListenableBuilder(
              listenable: Listenable.merge([_floatingDay, _floatingShown, _headerSpace]),
              builder: (context, _) => Padding(
                padding: EdgeInsets.only(top: _headerSpace.value + 6),
                child: AnimatedOpacity(
                  opacity: _floatingShown.value ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: Center(
                    child: _floatingDay.value == null || !_floatingShown.value
                        ? null
                        : _pillBody(separatorLabel(_floatingDay.value!, _store.clock())),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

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
    final chat = _store.chat(_id)!;
    final side = sideOf(_store, chat);
    final m = _store.send(_id, text, replyToId: reply, senderId: side);
    // Only the local side's messages clear the stored draft on their own.
    if (side != null) _store.setDraft(_id, '');
    _reveal(m);
  }

  /// Scrolls to a new message, which a chosen time may place mid-history.
  void _reveal(Message m) {
    if (_store.chat(_id)!.last?.id == m.id) return _toBottom();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _jumpTo(m.id);
    });
  }

  void _sendOther(MessageType type,
      {String text = '',
      int seed = 0,
      int duration = 0,
      List<String>? options,
      String? media,
      String? fileName,
      int fileSize = 0}) {
    final chat = _store.chat(_id)!;
    final draft = chat.draft;
    final m = _store.send(_id, text,
        type: type,
        seed: seed,
        duration: duration,
        options: options,
        media: media,
        fileName: fileName,
        fileSize: fileSize,
        senderId: sideOf(_store, chat),
        replyToId: _replyTo);
    // send() clears the stored draft, but the typed text is still in the field.
    chat.draft = draft;
    setState(() => _replyTo = null);
    _reveal(m);
  }

  Future<void> _attach() async {
    _focus.unfocus();
    final items = await showAttachSheet(context, _id);
    if (items == null || !mounted) return;
    for (final a in items) {
      _sendOther(a.type,
          text: a.text,
          seed: a.seed,
          duration: a.duration,
          options: a.options,
          media: a.media,
          fileName: a.fileName,
          fileSize: a.fileSize);
    }
  }

  // Simulator

  void _switchSide(String? id) {
    final c = _store.chat(_id)!;
    if (c.asSenderId == id) return;
    HapticFeedback.selectionClick();
    c.asSenderId = id;
    _store.saveChat(c);
  }

  /// Asks who writes next; the row above the composer is usually hidden.
  Future<void> _chooseSide() async {
    final c = _store.chat(_id)!;
    HapticFeedback.mediumImpact();
    final picked = await pickSide(context, c, current: sideOf(_store, c));
    if (picked == null || !mounted) return;
    _switchSide(picked.isEmpty ? null : picked);
    final name = picked.isEmpty ? 'yourself' : _store.contact(picked)?.name ?? c.title;
    chatToast(context, Icons.edit_outlined, 'Writing as $name');
  }

  Future<void> _setTime() async {
    final c = _store.chat(_id)!;
    final picked = await pickDateTime(context, c.timeCursor ?? _store.clock());
    if (picked == null || !mounted) return;
    c.timeCursor = picked;
    _store.saveChat(c);
  }

  void _resetTime() {
    final c = _store.chat(_id)!..timeCursor = null;
    _store.saveChat(c);
  }

  Future<void> _insertNotice() async {
    final c = _store.chat(_id)!;
    final side = sideOf(_store, c) ?? _store.othersIn(c).firstOrNull?.id;
    final text = await askNotice(context, _store.contact(side)?.name ?? c.title);
    if (text == null || !mounted) return;
    final draft = c.draft;
    // A status given up front keeps it from being "delivered" or answered.
    final m = _store.send(_id, text, type: MessageType.service, status: MessageStatus.read);
    c.draft = draft;
    _store.updateMessage(_id, m.id, (m) => m.outgoing = false);
    _reveal(m);
  }

  Future<void> _simulator() async {
    _focus.unfocus();
    final choice = await showSimSheet(context, _id);
    if (choice == null || !mounted) return;
    switch (choice.action) {
      case SimAction.play:
        _startReplay(choice.speed);
      case SimAction.time:
        await _setTime();
      case SimAction.dates:
        final last = _store.chat(_id)?.last;
        if (last != null) await _dates(last.time);
      case SimAction.notice:
        await _insertNotice();
      case SimAction.markRead:
        _store.markSeenByPeer(_id);
    }
  }

  // Dates

  /// Asks for a new date and time for one message.
  Future<void> _changeTime(Message m) async {
    _focus.unfocus();
    final picked = await pickDateTime(context, m.time);
    if (picked == null || !mounted) return;
    final c = _store.chat(_id);
    if (c == null || !c.messages.contains(m)) return;
    final before = m.time;
    // The pickers work in minutes; keep the seconds of an unchanged time.
    if (picked == DateTime(before.year, before.month, before.day, before.hour, before.minute)) {
      return;
    }
    _store.updateMessage(_id, m.id, (m) => m.time = picked);
    _datesChanged();
    unawaited(_jumpTo(m.id));
  }

  /// Dates moved: markers tied to the old order no longer mean anything.
  void _datesChanged() => setState(() {
        _unreadFrom = null;
        _newBelow = 0;
        _lastId = _store.chat(_id)?.last?.id;
      });

  Future<void> _dates(DateTime day) async {
    _focus.unfocus();
    var c = _store.chat(_id)!;
    final choice = await showDateSheet(context, c, day);
    if (choice == null || !mounted) return;
    c = _store.chat(_id)!;
    if (c.messages.isEmpty) return;
    switch (choice.action) {
      case DateAction.move:
        final to = await pickDay(context, day);
        if (to == null || !mounted || daysBetween(day, to) == 0) return;
        _withUndo('Messages moved to ${separatorLabel(to, _store.clock())}',
            () => _store.moveDay(_id, day, to));
      case DateAction.endOn:
        final end = c.last!.time;
        final to = await pickDay(context, end);
        if (to == null || !mounted || daysBetween(end, to) == 0) return;
        _withUndo('Conversation now ends ${separatorLabel(to, _store.clock())}',
            () => _store.shiftChat(_id, daysBetween(end, to)));
      case DateAction.shift:
        final n = choice.days.abs();
        _withUndo(
            'Conversation moved $n day${n == 1 ? '' : 's'} ${choice.days < 0 ? 'earlier' : 'later'}',
            () => _store.shiftChat(_id, choice.days));
      case DateAction.writeHere:
        final latest = c.messages.lastWhere((m) => daysBetween(day, m.time) == 0).time;
        c.timeCursor = latest.add(const Duration(minutes: 1));
        _store.saveChat(c);
        chatToast(context, Icons.schedule,
            'New messages start at ${whenLabel(c.timeCursor!, _store.clock())}');
    }
  }

  /// Runs a bulk date change, offering to put the old dates back.
  void _withUndo(String message, VoidCallback change) {
    final c = _store.chat(_id)!;
    final order = [...c.messages];
    final times = {for (final m in order) m.id: m.time};
    final cursor = c.timeCursor;
    change();
    _datesChanged();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 100),
        duration: const Duration(seconds: 4),
        persist: false,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            if (!mounted || _store.chat(_id) != c) return;
            for (final m in c.messages) {
              m.time = times[m.id] ?? m.time;
            }
            // Equal times go back to their old order; newer messages stay last.
            final place = {for (var i = 0; i < order.length; i++) order[i].id: i};
            mergeSort<Message>(c.messages, compare: (a, b) {
              final byTime = a.time.compareTo(b.time);
              return byTime != 0
                  ? byTime
                  : (place[a.id] ?? order.length).compareTo(place[b.id] ?? order.length);
            });
            c.timeCursor = cursor;
            _store.saveChat(c);
            _datesChanged();
          },
        ),
      ));
  }

  /// Moves the selected messages to one date, keeping their times of day.
  Future<void> _redate(List<Message> picked) async {
    final to = await pickDay(context, picked.first.time);
    if (to == null || !mounted) return;
    _withUndo('Messages moved to ${separatorLabel(to, _store.clock())}', () {
      for (final m in picked) {
        _store.updateMessage(
            _id, m.id, (m) => m.time = addDays(m.time, daysBetween(m.time, to)));
      }
    });
    setState(_selected.clear);
  }

  // Playback

  void _startReplay(double speed) {
    _focus.unfocus();
    _cancelHeader();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _replay = [..._store.chat(_id)!.messages];
      _shown = 0;
      _speed = speed;
      _showDown = false;
    });
    _queue();
  }

  void _stopReplay() {
    _replayTimer?.cancel();
    setState(() {
      _replay = null;
      _replayActing = false;
    });
  }

  Duration _scaled(int ms) => Duration(milliseconds: (ms / _speed).round());

  /// How long the other side appears busy, or the pause before our own reply.
  int _delayFor(Message m) => (600 + m.text.length * 45 + m.duration * 60).clamp(800, 4500);

  void _queue() {
    _replayTimer?.cancel();
    final all = _replay!;
    if (_shown >= all.length) {
      _replayTimer = Timer(_scaled(1500), _stopReplay);
      return;
    }
    final next = all[_shown];
    final acting = !next.outgoing &&
        next.type != MessageType.service &&
        _store.chat(_id)?.kind != ChatKind.channel;
    _replayTimer = Timer(_scaled(_shown == 0 ? 400 : 500), () {
      setState(() => _replayActing = acting);
      _replayTimer = Timer(_scaled(next.type == MessageType.service ? 300 : _delayFor(next)), _step);
    });
  }

  void _step() {
    setState(() {
      _shown++;
      _replayActing = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _queue();
  }

  /// Tapping during playback shows the next message now.
  void _skip() {
    if (_replay != null && _shown < _replay!.length) _step();
  }

  ActivityKind? get _replayKind {
    if (!_replayActing) return null;
    return switch (_replay![_shown].type) {
      MessageType.voice => ActivityKind.recordingVoice,
      MessageType.photo => ActivityKind.sendingPhoto,
      MessageType.video => ActivityKind.sendingVideo,
      MessageType.file || MessageType.audio => ActivityKind.sendingFile,
      MessageType.sticker => ActivityKind.choosingSticker,
      _ => ActivityKind.typing,
    };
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
          senderId: sideOf(_store, target),
          type: m.type,
          seed: m.seed,
          duration: m.duration,
          media: m.media,
          fileName: m.fileName,
          fileSize: m.fileSize,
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
          m.forwardedFrom == null &&
          (m.type == MessageType.text || m.type == MessageType.photo || m.type == MessageType.video))
        (MessageAction.edit, Icons.edit_outlined, 'Edit'),
      (MessageAction.time, Icons.schedule, 'Change time'),
      (MessageAction.customize, Icons.tune, 'Customize'),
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
      case MessageAction.time:
        await _changeTime(m);
      case MessageAction.customize:
        _focus.unfocus();
        if (_editing != null) _cancelHeader();
        await push(context, MessageEditor(chatId: _id, messageId: m.id));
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
    final activity = _replay != null
        ? (_replayKind == null ? null : '${_replayKind!.label}…')
        : _store.activityLabel(c.id);
    if (activity != null) return activity;
    switch (c.kind) {
      case ChatKind.private:
        if (_store.blocked.contains(c.contactId)) return 'last seen a long time ago';
        return presenceText(_store.contact(c.contactId), _store.clock());
      case ChatKind.group:
        final online = c.onlineCount > 0 ? ', ${c.onlineCount} online' : '';
        return '${c.memberCount} member${c.memberCount == 1 ? '' : 's'}$online';
      case ChatKind.channel:
        return '${compactCount(c.memberCount)} subscriber${c.memberCount == 1 ? '' : 's'}';
      case ChatKind.bot:
        return 'bot';
      case ChatKind.saved:
        return '';
    }
  }

  void _editProfile(Chat c) {
    _focus.unfocus();
    if (c.kind == ChatKind.saved) {
      push(context, ChatInfoScreen(chatId: _id));
    } else {
      showQuickEdit(context, _id);
    }
  }

  List<Widget> _headerRow(Chat c) {
    Widget button(String tooltip, IconData icon, VoidCallback? onPressed) =>
        IconButton(tooltip: tooltip, icon: Icon(icon, size: 24), onPressed: onPressed);
    const gap = SizedBox(width: 6);

    if (_selected.isNotEmpty) {
      final picked = c.messages.where((m) => _selected.contains(m.id)).toList();
      return [
        HeaderButtons(children: [
          button('Cancel selection', Icons.close, () => setState(_selected.clear)),
        ]),
        gap,
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: HeaderButtons(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('${picked.length}',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: context.tg.actionBarText)),
              ),
            ]),
          ),
        ),
        HeaderButtons(children: [
          button('Change date', Icons.edit_calendar_outlined, () => _redate(picked)),
          button('Copy', Icons.copy, () async {
            await _copy(picked);
            if (mounted) setState(_selected.clear);
          }),
          button('Forward', Icons.shortcut, () => _forward(context, picked)),
          button('Delete', Icons.delete_outline, () => _delete({..._selected})),
        ]),
      ];
    }
    if (_searching) {
      return [
        HeaderButtons(children: [button('Close search', Icons.arrow_back, _closeSearch)]),
        gap,
        Expanded(
          child: FloatingPill(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: TextField(
                  controller: _search,
                  autofocus: true,
                  style: TextStyle(fontSize: 17, color: context.tg.actionBarText),
                  decoration: const InputDecoration(
                      isDense: true, hintText: 'Search', border: InputBorder.none),
                  onChanged: (_) {
                    setState(() => _match = 0);
                    _showMatch();
                  },
                ),
              ),
            ),
          ),
        ),
      ];
    }
    final blocked = _store.blocked.contains(c.contactId);
    return [
      HeaderButtons(children: [
        button('Back', Icons.arrow_back, () => Navigator.maybePop(context)),
      ]),
      gap,
      Expanded(child: _titlePill(c)),
      gap,
      HeaderButtons(
        children: _replay != null
            ? [
                TextButton(
                  onPressed: () {
                    final i = playbackSpeeds.indexOf(_speed);
                    setState(() => _speed = playbackSpeeds[(i + 1) % playbackSpeeds.length]);
                    _queue();
                    setState(() => _replayActing = false);
                  },
                  child: Text('${_speed == _speed.round() ? _speed.round() : _speed}x'),
                ),
                button('Stop playback', Icons.stop_circle_outlined, _stopReplay),
              ]
            : [
                button('Search', Icons.search, () {
                  _focus.unfocus();
                  setState(() => _searching = true);
                }),
                PopupMenuButton<String>(
                  tooltip: 'More options',
                  icon: const Icon(Icons.more_vert, size: 24),
                  onSelected: (v) => _overflow(v, c),
                  itemBuilder: (_) => [
                    if (c.kind != ChatKind.saved)
                      _menuItem('edit', Icons.manage_accounts_outlined, 'Edit name, photo & status'),
                    if (c.kind == ChatKind.private && c.contactId != null && !blocked)
                      _menuItem('call', Icons.call_outlined, 'Call'),
                    if (hasSides(_store, c) && canPost(c) && !blocked)
                      _menuItem('side', Icons.swap_horiz, 'Write as…'),
                    _menuItem('sim', Icons.theater_comedy_outlined, 'Simulator'),
                    if (c.kind != ChatKind.saved)
                      _menuItem(
                          'mute',
                          c.muted ? Icons.volume_up_outlined : Icons.volume_off_outlined,
                          c.muted ? 'Unmute' : 'Mute'),
                    _menuItem('clear', Icons.cleaning_services_outlined, 'Clear history'),
                    _menuItem(
                        'delete',
                        Icons.delete_outline,
                        c.kind == ChatKind.group || c.kind == ChatKind.channel
                            ? 'Leave and delete'
                            : 'Delete chat'),
                  ],
                ),
              ],
      ),
    ];
  }

  /// Avatar (quick edit) and name with status (chat details).
  Widget _titlePill(Chat c) {
    final subtitle = _subtitle(c);
    final highlighted = subtitle == 'online' || subtitle.endsWith('…');
    final secretColor = isDark(context) ? const Color(0xFF6FD06F) : const Color(0xFF2E9A3A);
    final saved = c.kind == ChatKind.saved;
    return FloatingPill(
      child: Row(children: [
        Semantics(
          button: true,
          label: saved ? 'Chat details' : 'Edit name, photo and status',
          child: InkWell(
            key: const ValueKey('header-avatar'),
            customBorder: const CircleBorder(),
            onTap: () => _editProfile(c),
            child: SizedBox(
              width: 44,
              height: headerHeight,
              child: Center(
                child: Avatar(
                    id: c.id,
                    // A chat titled by phone number keeps the person's initials.
                    name: c.title.startsWith('+')
                        ? _store.contact(c.contactId)?.name ?? c.title
                        : c.title,
                    size: 38,
                    icon: saved ? Icons.bookmark : null),
              ),
            ),
          ),
        ),
        Expanded(
          child: InkWell(
            key: const ValueKey('chat-header'),
            onTap: () => push(context, ChatInfoScreen(chatId: _id)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: headerHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(5, 2, 12, 2),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        if (c.secret) ...[
                          Icon(Icons.lock, size: 15, color: secretColor, semanticLabel: 'Secret chat'),
                          const SizedBox(width: 3),
                        ],
                        Flexible(
                          child: Text(c.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 17.5,
                                  height: 1.2,
                                  fontWeight: FontWeight.w500,
                                  color: c.secret ? secretColor : context.tg.actionBarText)),
                        ),
                        if (c.verified) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.verified, size: 16, color: context.tg.accent),
                        ],
                        if (c.muted) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.volume_off, size: 14, color: context.tg.actionBarSubtitle),
                        ],
                      ]),
                      if (subtitle.isNotEmpty)
                        Row(children: [
                          if (subtitle.endsWith('…')) ...[
                            const TypingDots(),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(subtitle.replaceFirst(RegExp(r'…$'), ''),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.25,
                                    color: highlighted
                                        ? context.tg.accent
                                        : context.tg.actionBarSubtitle)),
                          ),
                        ]),
                    ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _addContactBar(Chat c) {
    final name = (_store.contact(c.contactId)?.name ?? c.title).split(' ').first;
    void close() {
      c.addContactBar = false;
      _store.saveChat(c);
    }

    return HeaderBar(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 41),
        child: Row(children: [
          const SizedBox(width: 44),
          Expanded(
            child: InkWell(
              onTap: () {
                close();
                toast(context, '$name added to contacts');
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 41),
                child: Center(
                  heightFactor: 1,
                  child: Text('Add $name to Contacts',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500, color: context.tg.accent)),
                ),
              ),
            ),
          ),
          IconButton(
              tooltip: 'Dismiss',
              style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              constraints: const BoxConstraints.tightFor(width: 44, height: 40),
              padding: EdgeInsets.zero,
              icon: Icon(Icons.close, size: 22, color: context.tg.secondaryText),
              onPressed: close),
        ]),
      ),
    );
  }

  PopupMenuItem<String> _menuItem(String value, IconData icon, String label) => PopupMenuItem(
        value: value,
        child: Row(children: [
          Icon(icon, color: context.tg.secondaryText),
          const SizedBox(width: 16),
          Flexible(child: Text(label)),
        ]),
      );

  Future<void> _overflow(String value, Chat c) async {
    switch (value) {
      case 'sim':
        await _simulator();
      case 'side':
        await _chooseSide();
      case 'edit':
        _editProfile(c);
      case 'call':
        await push(context, CallScreen(contactId: c.contactId!));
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

    return _bottomPill(Row(children: [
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
    ]));
  }

  // Body pieces

  Widget? _pinnedBar(Chat c, List<Message> visible) {
    final pins = visible.where((m) => m.pinned).toList().reversed.toList();
    if (pins.isEmpty) return null;
    final i = _pin % pins.length;
    final m = pins[i];
    return HeaderBar(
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

  Widget _pillBody(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: isDark(context) ? const Color(0xB3293542) : const Color(0x664A6B3A),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.white, fontSize: 13.5, height: 1.2, fontWeight: FontWeight.w500)),
      );

  Widget _pill(String text) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 24),
          child: _pillBody(text),
        ),
      );

  /// The date above a day's messages; tapping it changes dates.
  Widget _datePill(DateTime day) {
    final enabled = _selected.isEmpty && _replay == null;
    return Center(
      child: Semantics(
        button: enabled,
        hint: enabled ? 'Change dates' : null,
        child: GestureDetector(
          key: ValueKey('date-${day.year}-${day.month}-${day.day}'),
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => _dates(day) : null,
          // Padded to a 40 dp target.
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 11, 24, 7),
            child: _pillBody(separatorLabel(day, _store.clock())),
          ),
        ),
      ),
    );
  }

  bool _sameGroup(Message a, Message b) =>
      a.type != MessageType.service &&
      b.type != MessageType.service &&
      a.outgoing == b.outgoing &&
      // Only groups have more than one person on the incoming side.
      (_store.chat(_id)?.kind != ChatKind.group || a.senderName == b.senderName) &&
      DateUtils.isSameDay(a.time, b.time) &&
      b.time.difference(a.time).inMinutes.abs() < 10;

  /// A group member's picture; holding it edits that person.
  Widget _senderAvatar(Message m) {
    final person = _store.contact(m.senderId);
    final avatar = Avatar(
        // By id when that finds a chosen picture.
        id: person?.photo != null ? m.senderId! : m.senderName!,
        name: m.senderName!,
        size: 38);
    if (person == null) return avatar;
    return Semantics(
      label: 'Hold to edit ${person.name}',
      child: GestureDetector(
        key: ValueKey('avatar-${m.id}'),
        onLongPress: () {
          HapticFeedback.mediumImpact();
          _focus.unfocus();
          showQuickEditPerson(context, person.id);
        },
        child: avatar,
      ),
    );
  }

  /// Taps just beside a message's time count as taps on it.
  void _tapNearTime(Message m, Offset at) {
    final box = _timeKeys[m.id]?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    final target = Rect.fromCenter(
        center: rect.center,
        width: rect.width < 32 ? 40 : rect.width + 8,
        height: 40);
    if (target.contains(at)) _changeTime(m);
  }

  Widget _row(Chat c, List<Message> messages, int index, double width) {
    final m = messages[index];
    final older = index > 0 ? messages[index - 1] : null;
    final newer = index + 1 < messages.length ? messages[index + 1] : null;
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
        maxWidth: width - 58 - (groupIncoming ? 44 : 0),
        timeKey: _timeKeys.putIfAbsent(m.id, GlobalKey.new),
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
          openVideo: (v) {
            final file = Media.resolve(v.media);
            if (file == null) return toast(context, 'This video is missing from the device');
            _focus.unfocus();
            push(context, VideoScreen(file: file, title: authorName(c, v)));
          },
          react: (m, e) => _store.react(_id, m.id, e),
          vote: (m, i) => _store.vote(_id, m.id, i),
          changeTime: (m) => unawaited(_changeTime(m)),
          download: (m) => _store.updateMessage(_id, m.id, (m) => m.notDownloaded = false),
        ),
      );
      content = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11),
        child: Row(
          mainAxisAlignment: m.outgoing ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (groupIncoming)
              SizedBox(
                width: 44,
                child: last && m.senderName != null
                    ? Align(alignment: Alignment.centerLeft, child: _senderAvatar(m))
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
        if (newDay) _datePill(DateUtils.dateOnly(m.time)),
        if (m.id == _unreadFrom && _replay == null)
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
          onTapUp: selecting || m.type == MessageType.service
              ? null
              : (d) => _tapNearTime(m, d.globalPosition),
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
            padding: EdgeInsets.only(top: 1, bottom: last ? 5 : 1),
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

  /// What stands in for the composer: a single floating pill.
  Widget _bottomPill(Widget child) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(7, 4, 7, 8),
          child: FloatingPill(
            child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 44), child: child),
          ),
        ),
      );

  Widget _bottomButton(String label, VoidCallback onPressed, {Color? color}) =>
      _bottomPill(InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: 44,
          width: double.infinity,
          child: Center(
            child: Text(label,
                style: TextStyle(
                    color: color ?? context.tg.accent, fontSize: 15, fontWeight: FontWeight.w500)),
          ),
        ),
      ));

  Widget _bottom(Chat c) {
    // The composer stays on screen for recordings, but does nothing.
    if (_replay != null && canPost(c)) {
      return IgnorePointer(
        child: Composer(
          controller: _blank,
          focusNode: _focus,
          editing: false,
          header: null,
          onCancelHeader: () {},
          onSend: () {},
          onAttach: () {},
          onVoice: (_, _) {},
          onSticker: (_) {},
        ),
      );
    }
    if (_replay != null) return const SizedBox.shrink();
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
    final controls = _store.toggle(controlsShownKey(c.id), fallback: false);
    return Composer(
      above: controls
          ? SimBar(chat: c, onSide: _switchSide, onTime: _setTime, onResetTime: _resetTime)
          : null,
      onSticker: (i) => _sendOther(MessageType.sticker, text: stickers[i].$1, seed: i),
      onLongSend: hasSides(_store, c) && _editing == null ? _chooseSide : null,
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
      onVoice: (s, media) => _sendOther(MessageType.voice,
          duration: s,
          seed: s * 7 + c.messages.length,
          media: media,
          fileSize: Media.resolve(media)?.lengthSync() ?? 0),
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
    final messages = _replay?.sublist(0, _shown) ?? c.messages;

    final plain = _selected.isEmpty && !_searching;
    final pinned = _pinnedBar(c, messages);

    return PopScope(
      canPop: _selected.isEmpty && !_searching && _replay == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_replay != null) {
          _stopReplay();
        } else if (_selected.isNotEmpty) {
          setState(_selected.clear);
        } else if (_searching) {
          _closeSearch();
        }
      },
      child: EmojiText(
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: navigationBarStyle(wallpaperEdge(context, c.wallpaper), dark: isDark(context)),
          child: Scaffold(
          body: Stack(children: [
            Positioned.fill(child: Wallpaper(color: c.wallpaper)),
            Column(children: [
              Expanded(
                child: Stack(children: [
                  if (messages.isEmpty && _replay == null)
                    _empty(c)
                  else
                    LayoutBuilder(
                      builder: (context, box) => Align(
                        alignment: Alignment.topCenter,
                        child: ValueListenableBuilder<double>(
                          valueListenable: _headerSpace,
                          builder: (context, space, _) => NotificationListener<ScrollNotification>(
                            onNotification: _onHistoryScroll,
                            child: ListView.builder(
                            controller: _scroll,
                            reverse: true,
                            // A short history sits at the bottom, above the composer.
                            padding: EdgeInsets.only(top: space + 2, bottom: 2),
                            itemCount: messages.length,
                            itemBuilder: (_, i) {
                              final index = messages.length - 1 - i;
                              final row = _row(c, messages, index, box.maxWidth);
                              return _replay == null ? row : IgnorePointer(child: row);
                            },
                          )),
                        ),
                      ),
                    ),
                  if (messages.isNotEmpty) _floatingDate(),
                  if (_replay != null)
                    Positioned.fill(
                      child: GestureDetector(
                        key: const ValueKey('replay-skip'),
                        behavior: HitTestBehavior.translucent,
                        onTap: _skip,
                      ),
                    ),
                  if (_showDown && _replay == null)
                    Positioned(
                      right: 8,
                      bottom: 6,
                      child: Badge(
                        alignment: Alignment.topCenter,
                        offset: const Offset(0, -4),
                        isLabelVisible: _newBelow > 0,
                        backgroundColor: context.tg.button,
                        label: Text('$_newBelow'),
                        child: FloatingActionButton.small(
                          heroTag: null,
                          tooltip: 'Scroll to bottom',
                          shape: const CircleBorder(),
                          backgroundColor: pillColor(context),
                          foregroundColor: context.tg.secondaryText,
                          onPressed: _toBottom,
                          child: const Icon(Icons.keyboard_arrow_down, size: 28),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    child: MeasureHeight(
                      onChange: (h) {
                        if (mounted) _headerSpace.value = h;
                      },
                      child: ChatHeader(row: _headerRow(c), bars: [
                        if (plain && _replay == null && c.addContactBar) _addContactBar(c),
                        ?pinned,
                      ]),
                    ),
                  ),
                ]),
              ),
              _bottom(c),
            ]),
          ])),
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
