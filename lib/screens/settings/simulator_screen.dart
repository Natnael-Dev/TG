import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../calls/call_editor.dart';
import '../stories/story_data.dart';
import 'settings_common.dart';

/// Conversations, profiles, calls and posted stories as text. Attached files
/// are not included.
String exportBackup(AppStore store) => jsonEncode({
      ...jsonDecode(store.exportJson()) as Map<String, dynamic>,
      'stories': storyKeys(store).toList(),
      'likes': store.toggles.keys.where(isLikeKey).toList(),
    });

/// Replaces everything with a backup; false, changing nothing, if it is not one.
bool importBackup(AppStore store, String text) {
  if (!store.importJson(text)) return false;
  final j = jsonDecode(text) as Map<String, dynamic>;
  removeStories(store);
  for (final (list, wanted) in [(j['stories'], isStoryKey), (j['likes'], isLikeKey)]) {
    if (list is! List) continue;
    for (final key in list.whereType<String>().where(wanted)) {
      store.setToggle(key, true);
    }
  }
  return true;
}

class SimulatorScreen extends StatelessWidget {
  const SimulatorScreen({super.key});

  static const howTo = <(String, String)>[
    (
      'Writing as either side',
      'In a chat, tap “Sending as” above the message box to choose who the next message comes from: '
          'you, the other person, or a group member. The time next to it sets when it was sent.'
    ),
    (
      'People and chats',
      'Start one from New Message or the side menu. Open a chat’s header to edit the person or the chat, '
          'including their status and picture. Long-press a chat for more.'
    ),
    (
      'Calls and stories',
      'The menu on the Calls screen adds log entries or rings an incoming call. '
          'When posting a story you can choose whose it is.'
    ),
  ];

  Future<void> _removeSamples(BuildContext context) async {
    final store = context.store;
    if (!await confirm(context,
        title: 'Remove sample data',
        message: 'Delete all chats, contacts, calls and stories, including any you made? '
            'Your own profile and settings stay. Export a backup first if you want to keep anything.',
        action: 'Remove')) {
      return;
    }
    cancelPendingCall();
    removeStories(store);
    store.seenStories.clear();
    store.removeAllData();
    if (context.mounted) toast(context, 'All data removed');
  }

  Future<void> _export(BuildContext context) async {
    try {
      await Clipboard.setData(ClipboardData(text: exportBackup(context.store)));
    } catch (e) {
      debugPrint('Export failed: $e');
      if (context.mounted) toast(context, 'The backup is too large for the clipboard');
      return;
    }
    if (context.mounted) toast(context, 'Backup copied. Attached files are not included.');
  }

  Future<void> _import(BuildContext context) async {
    final store = context.store;
    final text = await showDialog<String>(context: context, builder: (_) => const _ImportDialog());
    if (text == null || !context.mounted) return;
    if (!importBackup(store, text.trim())) return toast(context, 'That is not a backup');
    cancelPendingCall();
    toast(context, 'Backup restored');
  }

  @override
  Widget build(BuildContext context) => SettingsPage(title: 'Simulator', children: [
        const SectionHeader('Controlling both sides'),
        for (final (title, text) in howTo) SettingsRow(title: title, subtitle: text),
        const SectionGap(),
        const SectionHeader('Backup'),
        SettingsRow(icon: Icons.copy_all_outlined, title: 'Export backup', onTap: () => _export(context)),
        SettingsRow(
            icon: Icons.content_paste_go_outlined, title: 'Import backup', onTap: () => _import(context)),
        const SectionGap(
            note: 'A backup is text holding your chats, people, calls and stories. '
                'Photos, videos, voice messages and files are not included.'),
        SettingsRow(
          icon: Icons.delete_forever_outlined,
          color: context.tg.destructive,
          title: 'Remove sample data',
          subtitle: 'Start from an empty app',
          onTap: () => _removeSamples(context),
        ),
      ]);
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog();
  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (mounted && data?.text != null) _text.text = data!.text!;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Import backup'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('This replaces all current chats, people and calls.'),
          TextField(
            key: const ValueKey('import-text'),
            controller: _text,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(hintText: 'Paste the backup text'),
          ),
          TextButton(onPressed: _paste, child: const Text('Paste from clipboard')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, _text.text), child: const Text('Replace')),
        ],
      );
}
