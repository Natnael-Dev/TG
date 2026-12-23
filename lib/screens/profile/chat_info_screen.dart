import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import '../calls/call_screen.dart';
import '../chat/chat_screen.dart';
import 'edit_chat_screen.dart';
import 'my_profile_screen.dart';
import 'profile_header.dart';
import 'quick_edit.dart';
import 'shared_media.dart';

class ChatInfoScreen extends StatefulWidget {
  const ChatInfoScreen({super.key, required this.chatId});
  final String chatId;
  @override
  State<ChatInfoScreen> createState() => _ChatInfoScreenState();
}

class _ChatInfoScreenState extends State<ChatInfoScreen> {
  int _tab = 0;

  String _subtitle(Chat chat, Contact? contact) => switch (chat.kind) {
        ChatKind.saved => 'your personal cloud-style notes',
        ChatKind.bot => 'bot',
        ChatKind.group => '${compactCount(chat.memberCount)} member${chat.memberCount == 1 ? '' : 's'}'
            '${chat.onlineCount > 0 ? ', ${compactCount(chat.onlineCount)} online' : ''}',
        ChatKind.channel => '${compactCount(chat.memberCount)} subscriber${chat.memberCount == 1 ? '' : 's'}',
        ChatKind.private => context.store.blocked.contains(chat.contactId)
            ? 'blocked'
            : presenceText(contact, context.store.clock()),
      };

  Widget _action(IconData icon, String label, VoidCallback onTap) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Material(
            color: context.tg.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(children: [
                  Icon(icon, color: context.tg.accent),
                  const SizedBox(height: 3),
                  Text(label, style: TextStyle(fontSize: 12, color: context.tg.accent)),
                ]),
              ),
            ),
          ),
        ),
      );

  Widget _copyRow(String value, String label) => SettingsRow(
        title: value,
        subtitle: label,
        onTap: () {
          Clipboard.setData(ClipboardData(text: value));
          toast(context, '$label copied');
        },
      );

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final chat = store.chat(widget.chatId);
    if (chat == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.delete_outline, title: 'This chat is no longer available'),
      );
    }
    final contact = store.contact(chat.contactId);
    final kind = chat.kind;
    final group = kind == ChatKind.group, channel = kind == ChatKind.channel;
    final blocked = contact != null && store.blocked.contains(contact.id);
    final about = contact?.bio ?? '';
    final tabs = [if (group) 'Members', 'Media', 'Files', 'Links', 'Voice'];
    final tab = _tab.clamp(0, tabs.length - 1);
    void select(int i) => setState(() => _tab = i.clamp(0, tabs.length - 1));

    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: ProfileHeader(
            id: chat.id,
            name: chat.title,
            subtitle: _subtitle(chat, contact),
            verified: chat.verified,
            premium: contact?.premium ?? false,
            actions: [
              if (contact != null)
                IconButton(
                    tooltip: 'Edit contact',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => push(context, EditProfileScreen(contactId: contact.id))),
              IconButton(
                  tooltip: 'Edit chat',
                  icon: const Icon(Icons.tune),
                  onPressed: () => push(context, EditChatScreen(chatId: chat.id))),
            ],
            icon: kind == ChatKind.saved ? Icons.bookmark : null,
            topPadding: MediaQuery.paddingOf(context).top,
            onAvatarTap: kind == ChatKind.saved ? null : () => showQuickEdit(context, chat.id),
          ),
        ),
        SliverList.list(children: [
          ColoredBox(
            color: context.tg.actionBar,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
              child: Row(children: [
                _action(Icons.chat_bubble, 'Message', () => push(context, ChatScreen(chatId: chat.id))),
                if (kind != ChatKind.saved)
                  _action(chat.muted ? Icons.notifications_off : Icons.notifications, chat.muted ? 'Unmute' : 'Mute',
                      () => store.updateChat(chat.id, muted: !chat.muted)),
                if (contact != null) ...[
                  _action(Icons.call, 'Call', () => push(context, CallScreen(contactId: contact.id))),
                  _action(Icons.videocam, 'Video', () => push(context, CallScreen(contactId: contact.id, video: true))),
                ],
              ]),
            ),
          ),
          const SectionGap(),
          if (contact != null && contact.phone.isNotEmpty) _copyRow(contact.phone, 'Phone'),
          if (contact != null && contact.username.isNotEmpty) _copyRow('@${contact.username}', 'Username'),
          if (about.isNotEmpty) _copyRow(about, 'Bio'),
          if (chat.description.isNotEmpty) _copyRow(chat.description, group || channel ? 'Description' : 'About'),
          if (kind != ChatKind.saved)
            SwitchRow(
              title: 'Notifications',
              subtitle: chat.muted ? 'Off' : 'On',
              value: !chat.muted,
              onChanged: (v) => store.updateChat(chat.id, muted: !v),
            ),
          if (contact != null)
            SettingsRow(
              icon: Icons.block,
              color: blocked ? context.tg.accent : context.tg.destructive,
              title: blocked ? 'Unblock user' : 'Block user',
              onTap: () async {
                if (blocked) return store.setBlocked(contact.id, false);
                if (await confirm(context, title: 'Block user', message: 'Block ${contact.name}?', action: 'Block')) {
                  store.setBlocked(contact.id, true);
                }
              },
            ),
          if (kind == ChatKind.bot)
            SettingsRow(
              icon: Icons.block,
              color: context.tg.destructive,
              title: 'Block bot',
              onTap: () => confirmDeleteChat(context, chat,
                  title: 'Block bot', message: 'Stop ${chat.title} and delete this chat?', action: 'Block'),
            ),
          if (kind == ChatKind.saved)
            SettingsRow(
              icon: Icons.cleaning_services_outlined,
              color: context.tg.destructive,
              title: 'Clear history',
              onTap: () async {
                if (await confirm(context, title: 'Clear history', message: 'Delete all saved messages?', action: 'Clear')) {
                  store.clearHistory(chat.id);
                }
              },
            )
          else
            SettingsRow(
              icon: group || channel ? Icons.logout : Icons.delete_outline,
              color: context.tg.destructive,
              title: group ? 'Leave group' : channel ? 'Leave channel' : 'Delete chat',
              onTap: () => group || channel
                  ? confirmDeleteChat(context, chat,
                      title: group ? 'Leave group' : 'Leave channel',
                      message: 'Leave ${chat.title}? The chat will be removed from your list.',
                      action: 'Leave')
                  : confirmDeleteChat(context, chat, message: 'Delete the chat with ${chat.title}?'),
            ),
          const SectionGap(),
        ]),
        SliverPersistentHeader(pinned: true, delegate: MediaTabs(tabs, tab, select)),
        SliverToBoxAdapter(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v.abs() > 200) select(tab + (v < 0 ? 1 : -1));
            },
            child: ConstrainedBox(
              // Keeps the tabs in place when switching to a short list.
              constraints: BoxConstraints(minHeight: MediaQuery.sizeOf(context).height * 0.6),
              child: Align(
                alignment: Alignment.topCenter,
                child: tabs[tab] == 'Members'
                    ? _memberList(chat)
                    : SharedMedia(chat: chat, tab: tabs[tab]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _memberList(Chat chat) {
    final store = context.store;
    final me = store.me;
    final people = store.othersIn(chat);
    // Histories can quote people who were never added as participants.
    final ids = {for (final p in people) p.id};
    final names = <String>{
      for (final m in chat.messages)
        if (!m.outgoing &&
            m.senderName != null &&
            // Deleted contacts are no longer members.
            (m.senderId == null || store.contact(m.senderId) != null) &&
            !ids.contains(m.senderId) &&
            !people.any((p) => p.name == m.senderName))
          m.senderName!,
    };
    Widget member(String id, String name, String status, VoidCallback? onTap) => ListTile(
          onLongPress: id == me.id || store.contact(id) != null ? () => showQuickEditPerson(context, id) : null,
          leading: Avatar(id: id, name: name, size: 42),
          title: Text(name),
          subtitle: Text(status),
          onTap: onTap,
        );
    final hidden = chat.memberCount - people.length - names.length - 1;
    return Column(children: [
      member(me.id, me.name, 'online', null),
      for (final p in people) member(p.id, p.name, presenceText(p, store.clock()), () => _openMember(p)),
      for (final n in names)
        member(n, n, 'member', () => toast(context, 'No profile available for $n')),
      if (hidden > 0)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text('and ${compactCount(hidden)} more member${hidden == 1 ? '' : 's'}',
              textAlign: TextAlign.center, style: TextStyle(color: context.tg.secondaryText)),
        ),
    ]);
  }

  void _openMember(Contact contact) =>
      push(context, ChatInfoScreen(chatId: context.store.chatWithContact(contact.id).id));
}
