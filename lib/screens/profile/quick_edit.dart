import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/format.dart';
import '../pickers.dart';
import 'edit_chat_screen.dart';
import 'my_profile_screen.dart';

/// Which field of the sheet takes the keyboard as it opens.
enum QuickField { name, username }

/// Bottom sheet for changing who a chat is with: name, photo, username and
/// online status, without leaving the current screen. Every change is saved as
/// it is made.
Future<void> showQuickEdit(BuildContext context, String chatId) async {
  final store = context.store;
  final chat = store.chat(chatId);
  if (chat == null) return;
  if (chat.kind == ChatKind.saved) return showQuickEditPerson(context, store.me.id);
  // A group, channel or bot without a profile is edited as a chat.
  final asChat = chat.kind == ChatKind.group ||
      chat.kind == ChatKind.channel ||
      store.contact(chat.contactId) == null;
  await _show(
      context,
      (_) => asChat
          ? _ChatSheet(chatId: chatId)
          : _PersonSheet(contactId: chat.contactId!, chatId: chatId));
}

/// The same sheet for one person (a group member, or the local user).
Future<void> showQuickEditPerson(BuildContext context, String contactId, {QuickField? focus}) async {
  final store = context.store;
  if (contactId != store.me.id && store.contact(contactId) == null) return;
  await _show(context, (_) => _PersonSheet(contactId: contactId, focus: focus));
}

Future<void> _show(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.tg.surface,
      builder: builder,
    );

/// Scrolls above the keyboard, under a title with a way to the full editor.
class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.title, required this.more, required this.onMore, required this.children});
  final String title, more;
  final VoidCallback onMore;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.paddingOf(context).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  TextButton(key: const ValueKey('quick-more'), onPressed: onMore, child: Text(more)),
                ]),
            ...children,
          ]),
        ),
      );
}

InputDecoration _boxed(String label, {String? error}) => InputDecoration(
    labelText: label, errorText: error, errorMaxLines: 2, isDense: true, border: const OutlineInputBorder());

/// Closes the sheet, then opens [page] where the sheet was opened from.
void _leave(BuildContext context, Widget page) {
  final navigator = Navigator.of(context)..pop();
  navigator.push(MaterialPageRoute<void>(builder: (_) => page));
}

class _PersonSheet extends StatefulWidget {
  const _PersonSheet({required this.contactId, this.chatId, this.focus});
  final String contactId;

  /// The chat the sheet was opened for, which may carry its own picture.
  final String? chatId;
  final QuickField? focus;

  @override
  State<_PersonSheet> createState() => _PersonSheetState();
}

class _PersonSheetState extends State<_PersonSheet> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  String? _nameError, _usernameError;
  bool _loaded = false;

  Contact? _person(AppStore store) =>
      widget.contactId == store.me.id ? store.me : store.contact(widget.contactId);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    final p = _person(context.store);
    if (p == null) return;
    _loaded = true;
    _name.text = p.name;
    _username.text = p.username;
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  void _setName(String text) {
    final store = context.store;
    final p = _person(store);
    if (p == null) return;
    final name = text.trim();
    setState(() => _nameError = validateName(name));
    if (_nameError != null || name == p.name) return;
    final previous = p.name;
    store.saveContact(p..name = name, previousName: previous);
  }

  void _setUsername(String text) {
    final store = context.store;
    final p = _person(store);
    if (p == null) return;
    final username = text.trim();
    setState(() => _usernameError = username == p.username
        ? null
        : validateUsername(username,
            taken: store.contacts.where((c) => c != p).map((c) => c.username)));
    if (_usernameError == null && username != p.username) store.saveContact(p..username = username);
  }

  void _setPhoto(String? photo) {
    if (!mounted) return;
    final store = context.store;
    final p = _person(store);
    if (p == null) return;
    final chat = widget.chatId == null ? null : store.chat(widget.chatId!);
    // With several chats, one that has its own picture keeps its own.
    if (chat?.photo != null && store.chats.where((c) => c.contactId == p.id).length > 1) {
      store.saveChat(chat!..photo = photo);
      return;
    }
    chat?.photo = null;
    store.saveContact(p..photo = photo);
  }

  void _setPresence(Presence presence, [DateTime? seen]) {
    if (!mounted) return;
    final store = context.store;
    final p = _person(store);
    if (p == null) return;
    p.presence = presence;
    // Also marks the local user's status as chosen.
    p.lastSeen = seen ?? p.lastSeen ?? (p == store.me ? store.clock() : null);
    store.saveContact(p);
  }

  Future<void> _pickLastSeen(Contact p) async {
    final picked = await pickDateTime(context, p.lastSeen ?? context.store.clock());
    if (picked != null) _setPresence(Presence.lastSeen, picked);
  }

  Widget _chips(Contact p) {
    const options = {
      Presence.online: 'Online',
      Presence.lastSeen: 'Exact time…',
      Presence.recently: 'Recently',
      Presence.withinWeek: 'Within a week',
      Presence.withinMonth: 'Within a month',
      Presence.longAgo: 'Long ago',
    };
    final store = context.store;
    final current = p == store.me && isStatusUnset(p) ? Presence.online : p.presence;
    return Wrap(spacing: 8, runSpacing: 4, children: [
      for (final o in options.entries)
        ChoiceChip(
          key: ValueKey('status-${o.key.name}'),
          label: Text(o.value),
          selected: current == o.key,
          showCheckmark: false,
          visualDensity: VisualDensity.compact,
          onSelected: (_) => o.key == Presence.lastSeen ? _pickLastSeen(p) : _setPresence(o.key),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final p = _person(store);
    if (p == null) return const SizedBox(height: 80, child: Center(child: Text('This contact was deleted')));
    final me = p == store.me;
    final chat = widget.chatId == null ? null : store.chat(widget.chatId!);
    final grey = TextStyle(fontSize: 13, color: context.tg.secondaryText);
    final status = me ? myPresenceText(p, store.clock()) : presenceText(p, store.clock());
    return _SheetBody(
      title: me ? 'Your profile' : 'Edit contact',
      more: 'Full profile',
      onMore: () => _leave(context, EditProfileScreen(contactId: p.id)),
      children: [
        PhotoField(id: p.id, name: p.name, photo: chat?.photo ?? p.photo, onChanged: _setPhoto),
        TextField(
          key: const ValueKey('quick-name'),
          controller: _name,
          autofocus: widget.focus == QuickField.name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          inputFormatters: [LengthLimitingTextInputFormatter(64)],
          decoration: _boxed('Name', error: _nameError),
          onChanged: _setName,
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('quick-username'),
          controller: _username,
          autofocus: widget.focus == QuickField.username,
          autocorrect: false,
          decoration: _boxed('Username', error: _usernameError),
          onChanged: _setUsername,
        ),
        const SizedBox(height: 12),
        Text('Status: $status', style: grey),
        const SizedBox(height: 4),
        _chips(p),
        if (p.presence == Presence.lastSeen && p.lastSeen != null)
          Text(dateTimeLabel(p.lastSeen!), style: grey),
      ],
    );
  }
}

/// Title, picture and counts of a group, channel or bot.
class _ChatSheet extends StatefulWidget {
  const _ChatSheet({required this.chatId});
  final String chatId;

  @override
  State<_ChatSheet> createState() => _ChatSheetState();
}

class _ChatSheetState extends State<_ChatSheet> {
  final _title = TextEditingController();
  final _count = TextEditingController();
  final _online = TextEditingController();
  String? _titleError;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final c = context.store.chat(widget.chatId);
    if (_loaded || c == null) return;
    _loaded = true;
    _title.text = c.title;
    _count.text = '${c.memberCount}';
    _online.text = '${c.onlineCount}';
  }

  @override
  void dispose() {
    _title.dispose();
    _count.dispose();
    _online.dispose();
    super.dispose();
  }

  void _change(void Function(Chat c) change) {
    if (!mounted) return;
    final store = context.store;
    final c = store.chat(widget.chatId);
    if (c == null) return;
    change(c);
    store.saveChat(c);
  }

  void _setTitle(String text) {
    final title = text.trim();
    setState(() => _titleError = title.isEmpty ? 'Enter a title' : null);
    if (title.isNotEmpty) _change((c) => c.title = title);
  }

  void _setCounts(String _) => _change((c) {
        c.memberCount = int.tryParse(_count.text) ?? c.memberCount;
        if (c.kind != ChatKind.group) return;
        final online = int.tryParse(_online.text) ?? 0;
        c.onlineCount = online > c.memberCount ? c.memberCount : online;
      });

  Widget _number(TextEditingController controller, String label, String key) => Expanded(
        child: TextField(
          key: ValueKey(key),
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
          decoration: _boxed(label),
          onChanged: _setCounts,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.store.chat(widget.chatId);
    if (c == null) return const SizedBox(height: 80, child: Center(child: Text('This chat was deleted')));
    final group = c.kind == ChatKind.group, channel = c.kind == ChatKind.channel;
    return _SheetBody(
      title: group ? 'Edit group' : channel ? 'Edit channel' : 'Edit chat',
      more: 'All settings',
      onMore: () => _leave(context, EditChatScreen(chatId: c.id)),
      children: [
        PhotoField(
            id: c.id, name: c.title, photo: c.photo, onChanged: (v) => _change((c) => c.photo = v)),
        TextField(
          key: const ValueKey('quick-title'),
          controller: _title,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: [LengthLimitingTextInputFormatter(128)],
          decoration: _boxed('Title', error: _titleError),
          onChanged: _setTitle,
        ),
        if (group || channel) ...[
          const SizedBox(height: 12),
          Row(children: [
            _number(_count, group ? 'Members' : 'Subscribers', 'quick-count'),
            if (group) ...[const SizedBox(width: 12), _number(_online, 'Online', 'quick-online')],
          ]),
        ],
      ],
    );
  }
}
