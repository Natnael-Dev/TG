import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import 'settings_common.dart';

// Persisted as flags: `folder:<name>` and `folder:<name>|<kind>`.
const folderKinds = {
  ChatKind.private: 'Private chats',
  ChatKind.group: 'Groups',
  ChatKind.channel: 'Channels',
  ChatKind.bot: 'Bots',
};

List<String> chatFolders(AppStore store) => [
      for (final e in store.toggles.entries)
        if (e.value && e.key.startsWith('folder:') && !e.key.contains('|')) e.key.substring(7),
    ];

Set<ChatKind> folderIncludes(AppStore store, String name) => {
      for (final k in folderKinds.keys)
        if (store.toggle('folder:$name|${k.name}', fallback: false)) k,
    };

List<Chat> folderChats(AppStore store, String name) {
  final kinds = folderIncludes(store, name);
  return store.visibleChats().where((c) => kinds.contains(c.kind)).toList();
}

void saveFolder(AppStore store, String name, Set<ChatKind> kinds, {String? oldName}) {
  if (oldName != null) removeFolder(store, oldName);
  for (final k in kinds) {
    store.setToggle('folder:$name|${k.name}', true);
  }
  store.setToggle('folder:$name', true);
}

void removeFolder(AppStore store, String name) {
  store.toggles.removeWhere((k, _) => k == 'folder:$name' || k.startsWith('folder:$name|'));
  store.setToggle('folders.edited', true); // persist and notify
}

class ChatFoldersScreen extends StatelessWidget {
  const ChatFoldersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final folders = chatFolders(store);
    const recommended = {
      'Personal': {ChatKind.private},
      'Groups': {ChatKind.group},
      'Channels': {ChatKind.channel},
    };
    final suggestions = recommended.entries.where((e) => !folders.contains(e.key)).toList();
    return SettingsPage(title: 'Chat Folders', children: [
      const SectionGap(note: 'Create folders for groups of chats. Open a folder to choose what it includes and see its chats.'),
      const SectionHeader('Your folders'),
      for (final f in folders)
        SettingsRow(
          icon: Icons.folder_outlined,
          title: f,
          subtitle: '${folderChats(store, f).length} chats',
          onTap: () => push(context, FolderEditScreen(name: f)),
          trailing: Icon(Icons.chevron_right, color: context.tg.secondaryText),
        ),
      SettingsRow(
        icon: Icons.add_circle,
        color: context.tg.accent,
        title: 'Create new folder',
        onTap: () => push(context, const FolderEditScreen()),
      ),
      const SectionGap(),
      if (suggestions.isNotEmpty) ...[
        const SectionHeader('Recommended folders'),
        for (final s in suggestions)
          SettingsRow(
            title: s.key,
            subtitle: s.key == 'Personal' ? 'All private chats' : 'All ${s.key.toLowerCase()}',
            trailing: TextButton(onPressed: () => saveFolder(store, s.key, s.value), child: const Text('Add')),
          ),
      ],
    ]);
  }
}

class FolderEditScreen extends StatefulWidget {
  const FolderEditScreen({super.key, this.name});
  final String? name;
  @override
  State<FolderEditScreen> createState() => _FolderEditScreenState();
}

class _FolderEditScreenState extends State<FolderEditScreen> {
  late final _name = TextEditingController(text: widget.name ?? '');
  Set<ChatKind>? _kinds;
  String? _error, _kindError;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final store = context.store;
    final name = _name.text.trim();
    setState(() {
      _error = name.isEmpty
          ? 'Enter a folder name'
          : name.contains('|') || name.contains('=')
              ? 'The name cannot contain | or ='
              : name != widget.name && chatFolders(store).contains(name)
                  ? 'A folder with this name already exists'
                  : null;
      _kindError = _kinds!.isEmpty ? 'Include at least one type of chat' : null;
    });
    if (_error != null || _kindError != null) return;
    saveFolder(store, name, _kinds!, oldName: widget.name);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    _kinds ??= widget.name == null ? {} : folderIncludes(store, widget.name!);
    final included = store.visibleChats().where((c) => _kinds!.contains(c.kind)).toList();
    return SettingsPage(
      title: widget.name == null ? 'New Folder' : 'Edit Folder',
      actions: [IconButton(tooltip: 'Save', icon: const Icon(Icons.check), onPressed: _save)],
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 8),
          child: TextField(
            controller: _name,
            maxLength: 12,
            decoration: InputDecoration(labelText: 'Folder name', errorText: _error),
          ),
        ),
        const SectionGap(),
        const SectionHeader('Included chats'),
        for (final k in folderKinds.entries)
          SwitchRow(
            title: k.value,
            value: _kinds!.contains(k.key),
            onChanged: (v) => setState(() => v ? _kinds!.add(k.key) : _kinds!.remove(k.key)),
          ),
        SectionGap(note: _kindError),
        if (included.isNotEmpty) const SectionHeader('Chats in this folder'),
        for (final c in included)
          ListTile(leading: Avatar(id: c.id, name: c.title, size: 40), title: Text(c.title)),
        if (widget.name != null)
          SettingsRow(
            icon: Icons.delete_outline,
            color: context.tg.destructive,
            title: 'Delete folder',
            onTap: () async {
              final navigator = Navigator.of(context);
              if (await confirm(context, title: 'Delete folder', message: 'Your chats will not be deleted.')) {
                removeFolder(store, widget.name!);
                navigator.pop();
              }
            },
          ),
      ],
    );
  }
}
