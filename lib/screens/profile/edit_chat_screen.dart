import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../compose/member_picker.dart';
import '../pickers.dart';
import '../settings/chat_settings_screen.dart';
import 'my_profile_screen.dart';
import 'quick_edit.dart';

/// Confirms, leaves every screen that shows the chat, then deletes it.
Future<void> confirmDeleteChat(BuildContext context, Chat chat,
    {String title = 'Delete chat', String? message, String action = 'Delete'}) async {
  final store = context.store;
  final navigator = Navigator.of(context);
  if (!await confirm(context,
      title: title, message: message ?? 'Delete the chat "${chat.title}"?', action: action)) {
    return;
  }
  navigator.popUntil((r) => r.isFirst);
  store.deleteChat(chat.id);
}

/// Everything about one conversation.
class EditChatScreen extends StatefulWidget {
  const EditChatScreen({super.key, required this.chatId});
  final String chatId;

  @override
  State<EditChatScreen> createState() => _EditChatScreenState();
}

class _EditChatScreenState extends State<EditChatScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _count = TextEditingController();
  final _online = TextEditingController();

  Chat? _chat;
  String? _photo;
  late bool _verified, _muted, _secret, _autoReply, _admin;
  int? _wallpaper;
  List<String> _members = [];

  /// A private chat that is the only one with its contact: its name and photo
  /// are the contact's.
  Contact? _person(AppStore store) {
    final c = _chat!;
    if (store.chats.where((o) => o.contactId == c.contactId).length > 1) return null;
    return store.contact(c.contactId);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_chat != null) return;
    final c = context.store.chat(widget.chatId);
    if (c == null) return;
    _chat = c;
    _load();
    _description.text = c.description;
    _verified = c.verified;
    _muted = c.muted;
    _secret = c.secret;
    _autoReply = c.autoReply;
    _admin = c.isAdmin;
    _wallpaper = c.wallpaper;
    _members = [...c.memberIds];
    _count.text = '${c.memberCount}';
    _online.text = '${c.onlineCount}';
    _initial = _values;
  }

  /// The form as it was opened, to notice edits that leaving would lose.
  List<Object?> _initial = const [];

  List<Object?> get _values => [
        _title.text, _description.text, _count.text, _online.text, _photo, _verified, _muted,
        _secret, _autoReply, _admin, _wallpaper, _members.join(',')
      ];

  /// Name and photo, which the contact editor may also have changed.
  void _load() {
    _title.text = _chat!.title;
    _photo = _chat!.photo ?? _person(context.store)?.photo;
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _count, _online]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final store = context.store;
    final c = _chat!;
    if (!store.chats.contains(c)) return Navigator.pop(context);
    final title = _title.text.trim();
    final person = _person(store);
    c
      ..title = title
      ..description = _description.text.trim()
      ..verified = _verified
      ..muted = _muted
      ..secret = _secret
      ..autoReply = _autoReply
      ..wallpaper = _wallpaper;
    if (c.kind == ChatKind.group) {
      c.memberIds
        ..clear()
        ..addAll(_members.where((id) => store.contact(id) != null));
    }
    if (c.kind == ChatKind.group || c.kind == ChatKind.channel) {
      c.memberCount = int.tryParse(_count.text) ?? c.memberCount;
      final online = int.tryParse(_online.text) ?? 0;
      c.onlineCount = online > c.memberCount ? c.memberCount : online;
    }
    if (c.kind == ChatKind.channel) c.isAdmin = _admin;
    if (person != null) {
      person
        ..name = title
        ..photo = _photo;
      c.photo = null;
      store.saveContact(person);
    } else {
      // The same picture as the contact's needs no copy on the chat.
      final shared = c.contactId != null && _photo == store.contact(c.contactId)?.photo;
      c.photo = shared ? null : _photo;
    }
    store.saveChat(c);
    Navigator.pop(context);
  }

  void _setMembers(List<String> ids) => setState(() {
        final delta = ids.length - _members.length;
        final count = (int.tryParse(_count.text) ?? 0) + delta;
        _count.text = '${count < 0 ? 0 : count}';
        _members = ids;
      });

  Future<void> _addExisting() async {
    final chosen = {..._members};
    final done = await push<bool>(context, _AddMembersScreen(selected: chosen));
    if (done == true && mounted) {
      _setMembers([
        ..._members.where(chosen.contains),
        ...chosen.where((id) => !_members.contains(id)),
      ]);
    }
  }

  Future<void> _addNew() async {
    final store = context.store;
    final name = (await askText(context, title: 'New participant', label: 'Name', action: 'Add'))?.trim();
    if (name == null || name.isEmpty || !mounted) return;
    final person = store.addContact(name, '');
    _setMembers([..._members, person.id]);
  }

  Widget _field(TextEditingController c, String label,
          {Key? key, bool number = false, int maxLines = 1, String? Function(String?)? validator}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 4),
        child: TextFormField(
          key: key,
          controller: c,
          minLines: 1,
          maxLines: maxLines,
          keyboardType: number ? TextInputType.number : null,
          inputFormatters: number
              ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)]
              : null,
          validator: validator,
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final chat = _chat;
    if (chat == null || !store.chats.contains(chat)) {
      return Scaffold(
          appBar: AppBar(),
          body: const EmptyState(icon: Icons.delete_outline, title: 'This chat is no longer available'));
    }
    final group = chat.kind == ChatKind.group, channel = chat.kind == ChatKind.channel;
    final saved = chat.kind == ChatKind.saved;
    final contact = store.contact(chat.contactId);
    return UnsavedGuard(
      dirty: !listEquals(_initial, _values),
      onSave: _save,
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Edit Chat'),
        actions: [IconButton(tooltip: 'Save', icon: const Icon(Icons.check), onPressed: _save)],
      ),
      body: Form(
        key: _form,
        onChanged: () => setState(() {}),
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!saved) ...[
              PhotoField(
                  id: chat.id,
                  name: _title.text,
                  photo: _photo,
                  onChanged: (v) => setState(() => _photo = v)),
              _field(_title, 'Title',
                  key: const ValueKey('chat-title'),
                  validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a title' : null),
              _field(_description, 'Description', key: const ValueKey('chat-description'), maxLines: 4),
              if (contact != null)
                SettingsRow(
                  icon: Icons.person_outline,
                  title: 'Edit profile',
                  subtitle: 'Name, status, bio, phone',
                  onTap: () async {
                    await push(context, EditProfileScreen(contactId: contact.id));
                    if (!mounted || !store.chats.contains(chat)) return;
                    // What the profile editor saved is not an unsaved change here.
                    final clean = listEquals(_initial, _values);
                    setState(_load);
                    if (clean) _initial = _values;
                  },
                ),
              const SectionGap(),
              SwitchRow(title: 'Verified', value: _verified, onChanged: (v) => setState(() => _verified = v)),
              SwitchRow(title: 'Muted', value: _muted, onChanged: (v) => setState(() => _muted = v)),
              SwitchRow(title: 'Secret chat', value: _secret, onChanged: (v) => setState(() => _secret = v)),
              SwitchRow(
                  title: 'Auto-reply',
                  subtitle: 'The other side answers on its own',
                  value: _autoReply,
                  onChanged: (v) => setState(() => _autoReply = v)),
            ],
            if (group || channel) ...[
              const SectionGap(),
              _field(_count, group ? 'Member count' : 'Subscriber count',
                  key: const ValueKey('chat-count'), number: true),
              if (group) _field(_online, 'Members online', key: const ValueKey('chat-online'), number: true),
              if (channel)
                SwitchRow(
                    title: 'I am an admin',
                    subtitle: _admin ? 'You can post' : 'Read only',
                    value: _admin,
                    onChanged: (v) => setState(() => _admin = v)),
            ],
            if (group) ...[
              const SectionGap(),
              const SectionHeader('Participants'),
              SettingsRow(
                  icon: Icons.group_add_outlined,
                  color: context.tg.accent,
                  title: 'Add from contacts',
                  onTap: _addExisting),
              SettingsRow(
                  icon: Icons.person_add_alt,
                  color: context.tg.accent,
                  title: 'Create participant',
                  onTap: _addNew),
              for (final id in _members)
                if (store.contact(id) case final member?)
                  ListTile(
                    leading: Avatar(id: member.id, name: member.name, size: 40),
                    title: Text(member.name),
                    onTap: () => push(context, EditProfileScreen(contactId: member.id)),
                    trailing: IconButton(
                      tooltip: 'Remove ${member.name}',
                      icon: Icon(Icons.close, color: context.tg.secondaryText),
                      onPressed: () => _setMembers([..._members]..remove(id)),
                    ),
                    onLongPress: () => showQuickEditPerson(context, id),
                  ),
            ],
            const SectionGap(),
            const SectionHeader('Chat background'),
            Padding(
              padding: const EdgeInsets.fromLTRB(21, 4, 21, 14),
              child: Wrap(spacing: 14, runSpacing: 10, children: [
                for (final w in ChatSettingsScreen.wallpapers.entries)
                  Semantics(
                    button: true,
                    selected: _wallpaper == w.value,
                    label: '${w.key} background',
                    child: InkWell(
                      key: ValueKey('wallpaper-${w.key}'),
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => _wallpaper = w.value),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: w.value == null ? context.tg.chatBackground : Color(w.value!),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: _wallpaper == w.value ? context.tg.accent : context.tg.unreadMuted,
                              width: _wallpaper == w.value ? 3 : 1),
                        ),
                        child: _wallpaper == w.value ? Icon(Icons.check, color: context.tg.accent) : null,
                      ),
                    ),
                  ),
              ]),
            ),
            if (chat.messages.isNotEmpty) ...[
              const SectionGap(),
              SettingsRow(
                icon: Icons.calendar_month_outlined,
                title: 'Change dates',
                subtitle: 'Move the whole conversation',
                onTap: () => changeChatDates(context, chat),
              ),
            ],
            if (!saved) ...[
              const SectionGap(),
              SettingsRow(
                icon: Icons.copy_outlined,
                title: 'Duplicate chat',
                onTap: () {
                  store.duplicateChat(chat.id);
                  toast(context, 'Chat duplicated');
                },
              ),
              SettingsRow(
                icon: Icons.delete_outline,
                color: context.tg.destructive,
                title: 'Delete chat',
                onTap: () => confirmDeleteChat(context, chat),
              ),
            ],
          ]),
        ),
      ),
    ));
  }
}

/// Moves a whole conversation so that its latest message falls on a chosen day,
/// keeping times of day and the gaps between days. Offers to undo.
Future<void> changeChatDates(BuildContext context, Chat chat) async {
  final store = context.store;
  final messenger = ScaffoldMessenger.of(context);
  final last = chat.last;
  if (last == null) return;
  final first = DateTime(2000), end = DateTime(2100);
  final picked = await showDatePicker(
    context: context,
    helpText: 'Date of the latest message',
    initialDate: last.time.isBefore(first) ? first : (last.time.isAfter(end) ? end : last.time),
    firstDate: first,
    lastDate: end,
  );
  if (picked == null || store.chat(chat.id) == null) return;
  final days = daysBetween(last.time, picked);
  if (days == 0) return;
  store.shiftChat(chat.id, days);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text('Conversation moved to ${dateTimeLabel(picked).split(' at ').first}'),
      behavior: SnackBarBehavior.floating,
      persist: false,
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () {
          if (store.chat(chat.id) != null) store.shiftChat(chat.id, -days);
        },
      ),
    ));
}

class _AddMembersScreen extends StatefulWidget {
  const _AddMembersScreen({required this.selected});
  final Set<String> selected;

  @override
  State<_AddMembersScreen> createState() => _AddMembersScreenState();
}

class _AddMembersScreenState extends State<_AddMembersScreen> {
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Add Members'), actions: [
          IconButton(
              tooltip: 'Done', icon: const Icon(Icons.check), onPressed: () => Navigator.pop(context, true)),
        ]),
        body: MemberPicker(selected: widget.selected, onChanged: () => setState(() {})),
      );
}
