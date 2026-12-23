import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../calls/call_screen.dart';
import '../chat/chat_screen.dart';
import '../profile/my_profile_screen.dart';
import '../profile/quick_edit.dart';
import 'add_contact_screen.dart';
import 'contact_widgets.dart';

const _invite = 'Join me on TG, a private demo messenger.';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key, this.controller});
  final ScrollController? controller;

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final _query = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _openChat(Contact c) => push(context, ChatScreen(chatId: context.store.chatWithContact(c.id).id));

  Future<void> _explain() async {
    final store = context.store;
    final allow = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Contacts access'),
        content: const Text(
            'A messenger uses your address book to show which people you know are already here. '
            'This app is a simulation: it never reads or uploads your device contacts, and the list '
            'shows fictional people and the ones you add yourself.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Allow (simulated)')),
        ],
      ),
    );
    if (allow == null) return;
    store.setToggle('contactsAsked', true);
    store.setToggle('contactsAllowed', allow);
  }

  Widget _permissionCard() {
    final asked = context.store.toggle('contactsAsked', fallback: false);
    if (context.store.toggle('contactsAllowed', fallback: false)) return const SizedBox();
    return Container(
      color: context.tg.sectionGap,
      padding: const EdgeInsets.fromLTRB(21, 10, 8, 10),
      child: Row(children: [
        Icon(Icons.contacts_outlined, color: context.tg.secondaryText),
        const SizedBox(width: 16),
        Expanded(
          child: Text(asked ? 'Contacts access is off' : 'Find people you know',
              style: const TextStyle(fontSize: 14)),
        ),
        TextButton(onPressed: _explain, child: Text(asked ? 'Turn on' : 'Continue')),
      ]),
    );
  }

  void _inviteSheet() => showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Invite Friends', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
              const SizedBox(height: 12),
              const Text(_invite),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('Copy invitation text'),
                onPressed: () {
                  Clipboard.setData(const ClipboardData(text: _invite));
                  Navigator.pop(ctx);
                  toast(context, 'Invitation copied');
                },
              ),
            ]),
          ),
        ),
      );

  Future<void> _delete(Contact c) async {
    final store = context.store;
    if (await confirm(context,
        title: 'Delete contact',
        message: 'Delete ${c.name}? Their private chat and call history are removed too.')) {
      store.deleteContact(c.id);
    }
  }

  void _actions(Contact c) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) {
          Widget row(IconData icon, String title, VoidCallback onTap) => SettingsRow(
              icon: icon,
              title: title,
              onTap: () {
                Navigator.pop(ctx);
                onTap();
              });
          return SafeArea(
            child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionHeader(c.name),
              row(Icons.chat_bubble_outline, 'Send message', () => _openChat(c)),
              row(Icons.call_outlined, 'Call', () => push(context, CallScreen(contactId: c.id))),
              row(Icons.videocam_outlined, 'Video call',
                  () => push(context, CallScreen(contactId: c.id, video: true))),
              row(Icons.bolt_outlined, 'Quick edit', () => showQuickEditPerson(context, c.id)),
              row(Icons.edit_outlined, 'Edit contact', () => push(context, EditProfileScreen(contactId: c.id))),
              row(Icons.delete_outline, 'Delete contact', () => _delete(c)),
            ]),
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final byName = store.toggle('contactsByName', fallback: false);
    final q = _searching ? _query.text.trim().toLowerCase() : '';
    final contacts = sortedContacts(store.contacts, byName: byName)
        .where((c) => c.name.toLowerCase().contains(q) || c.phone.contains(q))
        .toList();

    final rows = <Widget>[];
    var letter = '';
    for (final c in contacts) {
      if (byName && c.name.isNotEmpty) {
        final first = String.fromCharCode(c.name.runes.first).toUpperCase();
        if (first != letter) rows.add(SectionHeader(letter = first));
      }
      rows.add(ContactRow(c,
          onTap: () => _openChat(c),
          onLongPress: () => _actions(c),
          onAvatarLongPress: () => showQuickEditPerson(context, c.id)));
    }

    return PopScope(
      canPop: !_searching,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _searching = false);
      },
      child: Scaffold(
        appBar: _searching
            ? AppBar(
                leading: IconButton(
                    tooltip: 'Close search',
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => setState(() {
                          _searching = false;
                          _query.clear();
                        })),
                titleSpacing: 0,
                title: TextField(
                  controller: _query,
                  autofocus: true,
                  decoration: const InputDecoration(hintText: 'Search contacts', border: InputBorder.none),
                  onChanged: (_) => setState(() {}),
                ),
              )
            : AppBar(title: const Text('Contacts'), actions: [
                IconButton(
                    tooltip: 'Search contacts',
                    icon: const Icon(Icons.search),
                    onPressed: () => setState(() => _searching = true)),
                PopupMenuButton<bool>(
                  tooltip: 'Sort contacts',
                  icon: const Icon(Icons.sort),
                  onSelected: (v) => store.setToggle('contactsByName', v),
                  itemBuilder: (_) => [
                    CheckedPopupMenuItem(value: true, checked: byName, child: const Text('Sort by name')),
                    CheckedPopupMenuItem(value: false, checked: !byName, child: const Text('Sort by last seen')),
                  ],
                ),
              ]),
        body: ListView(
          controller: widget.controller,
          children: [
            if (q.isEmpty) ...[
              _permissionCard(),
              ActionRow(icon: Icons.person_add_alt, title: 'Invite Friends', onTap: _inviteSheet),
              const SectionGap(),
            ],
            ...rows,
            if (contacts.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: q.isEmpty
                    ? const EmptyState(
                        icon: Icons.people_outline,
                        title: 'No contacts yet',
                        message: 'Add one with the button below.')
                    : const EmptyState(icon: Icons.search_off, title: 'No results'),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + MediaQuery.paddingOf(context).bottom),
              child: FilledButton.icon(
                key: const ValueKey('add-contact'),
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46), foregroundColor: Colors.white),
                icon: const Icon(Icons.person_add),
                label: const Text('Add Contact'),
                onPressed: () => push(context, const AddContactScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
