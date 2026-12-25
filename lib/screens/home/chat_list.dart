import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../chat/chat_screen.dart';
import '../compose/new_message_screen.dart';
import '../pickers.dart';
import '../profile/edit_chat_screen.dart';
import '../profile/quick_edit.dart';
import '../calls/calls_screen.dart';
import '../settings/passcode.dart';
import '../search/search_screen.dart';
import '../stories/stories.dart';
import 'chat_cell.dart';
import 'drawer.dart';
import '../settings/chat_folders_screen.dart';

enum ChatFolder {
  all('All'),
  personal('Personal'),
  groups('Groups'),
  channels('Channels'),
  unread('Unread');

  const ChatFolder(this.label);
  final String label;

  bool includes(Chat c) => switch (this) {
        all => true,
        unread => c.unread > 0,
        personal => c.kind == ChatKind.private || c.kind == ChatKind.saved,
        groups => c.kind == ChatKind.group,
        channels => c.kind == ChatKind.channel,
      };
}

/// Chats tab: header, search, stories, folders, list, selection mode and compose button.
class ChatsTab extends StatelessWidget {
  const ChatsTab({super.key, this.controller, required this.onTab});
  final ScrollController? controller;

  /// Selects another bottom tab (used by the side menu).
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) =>
      _ChatList(archived: false, controller: controller, onTab: onTab);
}

/// The archived chats, reached from the row at the top of the main list.
class ArchiveScreen extends StatelessWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context) => const _ChatList(archived: true);
}

class _ChatList extends StatefulWidget {
  const _ChatList({required this.archived, this.controller, this.onTab});
  final bool archived;
  final ScrollController? controller;
  final ValueChanged<int>? onTab;

  @override
  State<_ChatList> createState() => _ChatListState();
}

class _ChatListState extends State<_ChatList> {
  ChatFolder _folder = ChatFolder.all;

  /// A folder made in Settings; overrides [_folder] while it exists.
  String? _custom;
  final Set<String> _selected = {};

  /// The compose button leaves while the list scrolls down.
  bool _composeHidden = false;

  bool _onScroll(UserScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final hidden = switch (n.direction) {
      ScrollDirection.reverse => true,
      ScrollDirection.forward => false,
      ScrollDirection.idle => _composeHidden && n.metrics.pixels > 0,
    };
    if (hidden != _composeHidden) setState(() => _composeHidden = hidden);
    return false;
  }

  void _toggle(String id) => setState(() => _selected.remove(id) || _selected.add(id));

  /// Archives or unarchives, offering to undo.
  void _move(List<String> ids) {
    final store = context.store;
    final archive = !widget.archived;
    for (final id in ids) {
      store.updateChat(id, archived: archive);
    }
    final what = ids.length == 1 ? 'Chat' : '${ids.length} chats';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('$what ${archive ? 'archived' : 'unarchived'}'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        persist: false,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            for (final id in ids) {
              if (store.chat(id) != null) store.updateChat(id, archived: !archive);
            }
          },
        ),
      ));
  }

  Future<void> _chatAction(String action, Chat chat) async {
    final store = context.store;
    setState(_selected.clear);
    switch (action) {
      case 'quick':
        await showQuickEdit(context, chat.id);
      case 'dates':
        await changeChatDates(context, chat);
      case 'edit':
        await push(context, EditChatScreen(chatId: chat.id));
      case 'duplicate':
        store.duplicateChat(chat.id);
        toast(context, 'Chat duplicated');
      case 'unread':
        final text = await askText(context,
            title: 'Unread count', initial: '${chat.unread}', keyboard: TextInputType.number);
        final n = int.tryParse(text?.trim() ?? '');
        if (n != null && n >= 0 && store.chat(chat.id) != null) store.updateChat(chat.id, unread: n);
    }
  }

  PreferredSizeWidget _selectionBar(List<Chat> chosen) {
    final store = context.store;
    final allPinned = chosen.every((c) => c.pinned);
    final allMuted = chosen.every((c) => c.muted);
    final anyUnread = chosen.any((c) => c.unread > 0);
    void apply(void Function(Chat) f) {
      for (final c in chosen) {
        f(c);
      }
      setState(_selected.clear);
    }

    return AppBar(
      leading: IconButton(
          tooltip: 'Cancel selection',
          icon: const Icon(Icons.close),
          onPressed: () => setState(_selected.clear)),
      title: Text('${chosen.length}'),
      actions: [
        IconButton(
            tooltip: allPinned ? 'Unpin' : 'Pin',
            icon: Icon(allPinned ? Icons.push_pin : Icons.push_pin_outlined),
            onPressed: () => apply((c) => store.updateChat(c.id, pinned: !allPinned))),
        IconButton(
            tooltip: allMuted ? 'Unmute' : 'Mute',
            icon: Icon(allMuted ? Icons.volume_up_outlined : Icons.volume_off_outlined),
            onPressed: () => apply((c) => store.updateChat(c.id, muted: !allMuted))),
        IconButton(
            tooltip: widget.archived ? 'Unarchive' : 'Archive',
            icon: Icon(widget.archived ? Icons.unarchive_outlined : Icons.archive_outlined),
            onPressed: () {
              final ids = [for (final c in chosen) c.id];
              setState(_selected.clear);
              _move(ids);
            }),
        IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final ok = await confirm(context,
                  title: chosen.length == 1 ? 'Delete chat' : 'Delete ${chosen.length} chats',
                  message: chosen.length == 1
                      ? 'Delete the chat "${chosen.first.title}" from this device?'
                      : 'Delete the selected chats from this device?');
              if (ok && mounted) apply((c) => store.deleteChat(c.id));
            }),
        IconButton(
            tooltip: anyUnread ? 'Mark as read' : 'Mark as unread',
            icon: Icon(anyUnread ? Icons.mark_chat_read_outlined : Icons.mark_chat_unread_outlined),
            onPressed: () => apply((c) => store.updateChat(c.id,
                unread: anyUnread ? 0 : 1))),
        if (chosen.length == 1)
          PopupMenuButton<String>(
            tooltip: 'Chat actions',
            onSelected: (v) => _chatAction(v, chosen.first),
            itemBuilder: (_) => [
              if (chosen.first.kind != ChatKind.saved)
                const PopupMenuItem(value: 'quick', child: Text('Name and photo')),
              if (chosen.first.messages.isNotEmpty)
                const PopupMenuItem(value: 'dates', child: Text('Change dates')),
              const PopupMenuItem(value: 'edit', child: Text('Edit chat')),
              const PopupMenuItem(value: 'duplicate', child: Text('Duplicate chat')),
              const PopupMenuItem(value: 'unread', child: Text('Set unread count')),
            ],
          ),
      ],
    );
  }

  /// Locks the app, first offering to set a passcode if there is none.
  Future<void> _lock() async {
    if (passcodeEnabled(context.store)) {
      ScaffoldMessenger.of(context).clearSnackBars();
      return push(context, const PasscodeLockScreen());
    }
    final set = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Passcode Lock'),
        content: const Text('Set a passcode to lock the app with this button.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Set passcode')),
        ],
      ),
    );
    if (set == true && mounted) await setUpPasscode(context);
  }

  void _more(String action) {
    switch (action) {
      case 'calls':
        push(context, const CallsScreen());
      case 'night':
        toggleNightMode(context);
      case 'read':
        final store = context.store;
        for (final c in store.chats.where((c) => !c.archived && c.unread > 0).toList()) {
          store.markRead(c.id);
        }
    }
  }

  PreferredSizeWidget _mainBar() {
    if (widget.archived) return AppBar(title: const Text('Archived Chats'));
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget action(String tooltip, IconData icon, VoidCallback onPressed) => SizedBox(
        width: 45, child: IconButton(tooltip: tooltip, icon: Icon(icon, size: 25), onPressed: onPressed));
    final folder = _custom ?? (_folder == ChatFolder.all ? 'Telegram' : _folder.label);
    return AppBar(
      leadingWidth: 52,
      leading: IconButton(
          tooltip: 'Open menu',
          icon: const Icon(Icons.menu, size: 24),
          onPressed: () => showHomeDrawer(context, widget.onTab!)),
      titleSpacing: 20,
      title: Text(folder,
          key: const ValueKey('home-title')),
      actions: [
        action('Lock app', Icons.lock_open_outlined, _lock),
        action('Chat folders', Icons.folder_outlined, () => push(context, const ChatFoldersScreen())),
        SizedBox(
          width: 45,
          child: PopupMenuButton<String>(
            tooltip: 'More options',
            icon: const Icon(Icons.more_vert, size: 25),
            onSelected: _more,
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'calls', child: Text('Calls')),
              PopupMenuItem(value: 'night', child: Text(dark ? 'Day Mode' : 'Night Mode')),
              if (context.store.chats.any((c) => !c.archived && c.unread > 0))
                const PopupMenuItem(value: 'read', child: Text('Mark all as read')),
            ],
          ),
        ),
        const SizedBox(width: 5),
      ],
    );
  }

  Widget _searchField() {
    final grey = context.tg.secondaryText;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
      child: Material(
        color: context.tg.text.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          key: const ValueKey('search-field'),
          borderRadius: BorderRadius.circular(22),
          onTap: () => push(context, const SearchScreen()),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42),
            child: Row(children: [
              const SizedBox(width: 14),
              Icon(Icons.search, size: 20, color: grey),
              const SizedBox(width: 8),
              Text('Search', style: TextStyle(fontSize: 15, color: grey)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _folderTabs() {
    final chats = context.store.chats.where((c) => !c.archived);
    return Container(
      width: double.infinity,
      // Opaque, because rows scroll beneath it.
      decoration: BoxDecoration(
          color: context.tg.background,
          border: Border(bottom: BorderSide(color: context.tg.divider, width: 0.5))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
        child: Row(children: [
          for (final f in ChatFolder.values)
            _folderPill(
                f, f == ChatFolder.all ? 0 : chats.where((c) => f.includes(c) && c.unread > 0).length),
          // Folders named like a built-in one would only duplicate its pill.
          for (final name in chatFolders(context.store))
            if (!ChatFolder.values.any((f) => f.label == name)) _customPill(name),
        ]),
      ),
    );
  }

  Widget _folderPill(ChatFolder f, int count) {
    final active = _custom == null && f == _folder;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = active ? (dark ? Colors.white : context.tg.accent) : context.tg.secondaryText;
    return Padding(
      padding: const EdgeInsets.only(right: 1),
      child: Semantics(
        selected: active,
        button: true,
        child: Material(
          color: active ? context.tg.accent.withValues(alpha: dark ? 0.3 : 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            key: ValueKey('folder-${f.name}'),
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() {
              _composeHidden = false;
              _folder = f;
              _custom = null;
              _selected.clear();
            }),
            child: Container(
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(children: [
                Text(f.label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: color)),
                if (count > 0) ...[
                  const SizedBox(width: 4),
                  Container(
                    constraints: const BoxConstraints(minWidth: 17),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration:
                        BoxDecoration(color: context.tg.accent, borderRadius: BorderRadius.circular(9)),
                    child: Text('$count',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _customPill(String name) => Padding(
        padding: const EdgeInsets.only(right: 1),
        child: ChoiceChip(
          key: ValueKey('custom-folder-$name'),
          label: Text(name),
          selected: _custom == name,
          showCheckmark: false,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          onSelected: (_) => setState(() {
            _composeHidden = false;
            _custom = name;
            _selected.clear();
          }),
        ),
      );

  Widget _archiveRow(List<Chat> archived) {
    final c = context.tg;
    final unread = archived.where((c) => c.unread > 0).length;
    return InkWell(
      key: const ValueKey('archive-row'),
      onTap: () => push(context, const ArchiveScreen()),
      child: Row(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(11, 9, 13, 9),
          child: CircleAvatar(
              radius: 26,
              backgroundColor: c.archive,
              child: const Icon(Icons.archive_rounded, color: Colors.white)),
        ),
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 71),
            padding: const EdgeInsets.fromLTRB(0, 9, 14, 7),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.divider, width: 0.5))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Archived Chats',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: c.listName)),
              const SizedBox(height: 3),
              Row(children: [
                Expanded(
                  // Chats with something new stand out.
                  child: Text.rich(
                      TextSpan(children: [
                        for (final (i, chat) in archived.indexed)
                          TextSpan(
                              text: i == 0 ? chat.title : ', ${chat.title}',
                              style: chat.unread > 0 ? TextStyle(color: c.listName) : null),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 16, height: 1.3, color: c.listMessage)),
                ),
                if (unread > 0) CountBadge(unread, muted: true),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _row(Chat chat) {
    final selecting = _selected.isNotEmpty;
    final cell = ChatCell(
      chat: chat,
      selected: _selected.contains(chat.id),
      onTap: () => selecting ? _toggle(chat.id) : push(context, ChatScreen(chatId: chat.id)),
      onLongPress: () => _toggle(chat.id),
      // Holding the picture edits who it shows; holding the row selects.
      onAvatarLongPress: selecting || chat.kind == ChatKind.saved
          ? null
          : () => showQuickEdit(context, chat.id),
    );
    return Dismissible(
      key: ValueKey('chat-${chat.id}'),
      direction: selecting ? DismissDirection.none : DismissDirection.endToStart,
      background: const SizedBox(),
      secondaryBackground: Container(
        color: context.tg.accent,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(widget.archived ? Icons.unarchive_rounded : Icons.archive_rounded, color: Colors.white),
          Text(widget.archived ? 'Unarchive' : 'Archive',
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
        ]),
      ),
      onDismissed: (_) => _move([chat.id]),
      child: cell,
    );
  }

  Widget _empty() {
    if (widget.archived) {
      return const EmptyState(
          icon: Icons.archive_outlined,
          title: 'No archived chats',
          message: 'Swipe a chat left in the chat list to archive it.');
    }
    if (_custom == null && _folder == ChatFolder.all) {
      return const EmptyState(
          icon: Icons.forum_outlined,
          title: 'No chats yet',
          message: 'Tap the pencil button to write your first message.');
    }
    return EmptyState(
        icon: Icons.folder_open,
        title: 'No chats in ${_custom ?? _folder.label}',
        message: 'Chats that match this folder will appear here.');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    if (_custom != null && !chatFolders(store).contains(_custom)) _custom = null;
    final custom = widget.archived ? null : _custom;
    final chats = custom != null
        ? folderChats(store, custom)
        : store
            .visibleChats(archived: widget.archived)
            .where((c) => widget.archived || _folder.includes(c))
            .toList();
    _selected.retainAll({for (final c in chats) c.id});
    final chosen = chats.where((c) => _selected.contains(c.id)).toList();
    final archived = !widget.archived && custom == null && _folder == ChatFolder.all
        ? store.visibleChats(archived: true)
        : const <Chat>[];
    final header = archived.isEmpty ? 0 : 1;

    return PopScope(
      canPop: _selected.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(_selected.clear);
      },
      child: Scaffold(
        appBar: chosen.isEmpty ? _mainBar() : _selectionBar(chosen),
        floatingActionButton: widget.archived || chosen.isNotEmpty
            ? null
            : AnimatedSlide(
                offset: Offset(0, _composeHidden ? 2.5 : 0),
                duration: const Duration(milliseconds: 380),
                curve: const Cubic(0.23, 1, 0.32, 1),
                child: FloatingActionButton(
                heroTag: null,
                tooltip: 'New message',
                shape: const CircleBorder(),
                backgroundColor: context.tg.button,
                foregroundColor: Colors.white,
                onPressed: () => push(context, const NewMessageScreen()),
                child: const Icon(Icons.edit),
              )),
        // Search and stories scroll away; the folders stay.
        body: NotificationListener<UserScrollNotification>(
          onNotification: _onScroll,
          child: CustomScrollView(
            controller: widget.controller,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (!widget.archived) ...[
                SliverToBoxAdapter(child: _searchField()),
                const SliverToBoxAdapter(child: StoriesRow()),
                PinnedHeaderSliver(child: _folderTabs()),
              ],
              if (chats.isEmpty && header == 0)
                SliverFillRemaining(hasScrollBody: false, child: _empty())
              else
                SliverSafeArea(
                  top: false,
                  sliver: SliverList.builder(
                    itemCount: chats.length + header,
                    itemBuilder: (_, i) =>
                        i < header ? _archiveRow(archived) : _row(chats[i - header]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
