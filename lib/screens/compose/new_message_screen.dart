import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../chat/chat_screen.dart';
import '../contacts/add_contact_screen.dart';
import '../contacts/contact_widgets.dart';
import '../pickers.dart';
import 'member_picker.dart';
import 'new_person_screen.dart';

/// Leaves the creation flow and opens [chatId] on top of the home screen.
void _openChat(BuildContext context, String chatId) => Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => ChatScreen(chatId: chatId)), (r) => r.isFirst);

Widget _nextButton(BuildContext context, String tooltip, IconData icon, VoidCallback onPressed) =>
    FloatingActionButton(
      heroTag: null,
      tooltip: tooltip,
      shape: const CircleBorder(),
      backgroundColor: context.tg.accent,
      foregroundColor: Colors.white,
      onPressed: onPressed,
      child: Icon(icon),
    );

Widget _twoLineTitle(BuildContext context, String title, String subtitle) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
      Text(subtitle, style: TextStyle(fontSize: 14, color: context.tg.actionBarSubtitle)),
    ]);

class NewMessageScreen extends StatelessWidget {
  const NewMessageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final contacts = sortedContacts(store.contacts, byName: true);
    return Scaffold(
      appBar: AppBar(title: const Text('New Message')),
      body: ListView(children: [
        ActionRow(
            icon: Icons.add_comment_outlined,
            title: 'New chat with a new person',
            onTap: () => push(context, const NewPersonScreen())),
        ActionRow(icon: Icons.group_outlined, title: 'New Group', onTap: () => push(context, const NewGroupScreen())),
        ActionRow(
            icon: Icons.person_add_alt,
            title: 'New Contact',
            onTap: () => push(context, const AddContactScreen())),
        ActionRow(
            icon: Icons.campaign_outlined,
            title: 'New Channel',
            onTap: () => push(context, const NewChannelScreen())),
        const SectionGap(),
        for (final c in contacts)
          ContactRow(c, onTap: () {
            // Not inside the route builder: creating a chat notifies listeners.
            final chatId = store.chatWithContact(c.id).id;
            Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => ChatScreen(chatId: chatId)));
          }),
        if (contacts.isEmpty) const EmptyState(icon: Icons.people_outline, title: 'No contacts yet'),
      ]),
    );
  }
}

class NewGroupScreen extends StatefulWidget {
  const NewGroupScreen({super.key});
  @override
  State<NewGroupScreen> createState() => _NewGroupScreenState();
}

class _NewGroupScreenState extends State<NewGroupScreen> {
  final Set<String> _members = {};

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: _twoLineTitle(
              context,
              'New Group',
              _members.isEmpty
                  ? 'Add members'
                  : '${_members.length} member${_members.length == 1 ? '' : 's'} selected'),
        ),
        floatingActionButton: _nextButton(context, 'Next', Icons.arrow_forward, () {
          if (_members.isEmpty) {
            toast(context, 'Select at least one member');
          } else {
            push(context, GroupDetailsScreen(members: _members.toList()));
          }
        }),
        body: MemberPicker(selected: _members, onChanged: () => setState(() {})),
      );
}

class GroupDetailsScreen extends StatefulWidget {
  const GroupDetailsScreen({super.key, required this.members});
  final List<String> members;
  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  String? _photo;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _create() {
    if (!_form.currentState!.validate()) return;
    final chat = context.store.createGroup(_name.text.trim(),
        kind: ChatKind.group, members: widget.members.length + 1, memberIds: widget.members, photo: _photo);
    _openChat(context, chat.id);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('New Group')),
      floatingActionButton: _nextButton(context, 'Create group', Icons.check, _create),
      body: ListView(children: [
        PhotoField(name: _name.text, photo: _photo, onChanged: (v) => setState(() => _photo = v)),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Form(
            key: _form,
            child: TextFormField(
              key: const ValueKey('group-name'),
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(128)],
              onFieldSubmitted: (_) => _create(),
              decoration: const InputDecoration(labelText: 'Group name', border: OutlineInputBorder()),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a group name' : null,
            ),
          ),
        ),
        const SectionGap(),
        SectionHeader('${widget.members.length + 1} members'),
        ContactRow(Contact(id: store.me.id, name: store.me.name, online: true)),
        for (final id in widget.members)
          if (store.contact(id) case final c?) ContactRow(c),
      ]),
    );
  }
}

class NewChannelScreen extends StatefulWidget {
  const NewChannelScreen({super.key});
  @override
  State<NewChannelScreen> createState() => _NewChannelScreenState();
}

class _NewChannelScreenState extends State<NewChannelScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  String? _photo;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _next() {
    if (!_form.currentState!.validate()) return;
    push(context,
        ChannelSubscribersScreen(name: _name.text.trim(), description: _description.text.trim(), photo: _photo));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('New Channel')),
        floatingActionButton: _nextButton(context, 'Next', Icons.arrow_forward, _next),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(18), children: [
            PhotoField(name: _name.text, photo: _photo, onChanged: (v) => setState(() => _photo = v)),
            TextFormField(
              key: const ValueKey('channel-name'),
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              inputFormatters: [LengthLimitingTextInputFormatter(128)],
              decoration: const InputDecoration(labelText: 'Channel name', border: OutlineInputBorder()),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a channel name' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('channel-description'),
              controller: _description,
              maxLength: 255,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Description (optional)', border: OutlineInputBorder()),
            ),
            Text('You can provide an optional description for your channel.',
                style: TextStyle(fontSize: 14, color: context.tg.secondaryText)),
          ]),
        ),
      );
}

class ChannelSubscribersScreen extends StatefulWidget {
  const ChannelSubscribersScreen({super.key, required this.name, required this.description, this.photo});
  final String name, description;
  final String? photo;
  @override
  State<ChannelSubscribersScreen> createState() => _ChannelSubscribersScreenState();
}

class _ChannelSubscribersScreenState extends State<ChannelSubscribersScreen> {
  final Set<String> _members = {};

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: _twoLineTitle(context, 'Add Subscribers', '${_members.length} selected (optional)')),
        floatingActionButton: _nextButton(context, 'Create channel', Icons.check, () {
          final chat = context.store.createGroup(widget.name,
              kind: ChatKind.channel,
              members: _members.length + 1,
              description: widget.description,
              memberIds: _members.toList(),
              photo: widget.photo);
          _openChat(context, chat.id);
        }),
        body: MemberPicker(selected: _members, onChanged: () => setState(() {})),
      );
}
