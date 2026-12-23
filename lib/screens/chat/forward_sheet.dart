import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import 'chat_common.dart';

/// Chat picker for forwarding. Returns the chosen chat.
Future<Chat?> pickForwardTarget(BuildContext context) => showModalBottomSheet<Chat>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.tg.surface,
      builder: (_) => const FractionallySizedBox(heightFactor: 0.75, child: EmojiText(child: _Picker())),
    );

class _Picker extends StatefulWidget {
  const _Picker();
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final chats = [...store.visibleChats(), ...store.visibleChats(archived: true)]
        .where((c) => canPost(c) && !store.blocked.contains(c.contactId))
        .where((c) => c.title.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: const InputDecoration(
                hintText: 'Forward to...', prefixIcon: Icon(Icons.search), border: InputBorder.none),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: chats.isEmpty
              ? const EmptyState(icon: Icons.search_off, title: 'No chats found')
              : ListView(children: [
                  for (final c in chats)
                    ListTile(
                      leading: Avatar(
                          id: c.id,
                          name: c.title,
                          size: 44,
                          icon: c.kind == ChatKind.saved ? Icons.bookmark : null),
                      title: Text(c.title),
                      onTap: () => Navigator.pop(context, c),
                    ),
                ]),
        ),
      ]),
    );
  }
}
