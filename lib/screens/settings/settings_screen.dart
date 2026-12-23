import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../calls/calls_screen.dart';
import '../chat/chat_screen.dart';
import '../profile/my_profile_screen.dart';
import 'chat_folders_screen.dart';
import 'chat_settings_screen.dart';
import 'general_screens.dart';
import 'privacy_screen.dart';
import 'simulator_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _Entry {
  const _Entry(this.icon, this.color, this.title, this.subtitle, this.open);
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final VoidCallback open;
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _query;

  void _openSaved() {
    final store = context.store;
    var saved = store.chats.where((c) => c.kind == ChatKind.saved).firstOrNull;
    if (saved == null) {
      saved = Chat(id: 'saved', title: 'Saved Messages', kind: ChatKind.saved);
      store.chats.add(saved);
      store.updateChat(saved.id); // persist and notify
    }
    push(context, ChatScreen(chatId: saved.id));
  }

  Future<void> _logOut() async {
    final store = context.store;
    final ok = await confirm(context,
        title: 'Log out',
        message: 'Log out of this demo? Your local chats, contacts and settings will be reset.',
        action: 'Log Out');
    if (ok) store.signOut();
  }

  List<List<_Entry>> _groups() {
    void go(Widget page) => push(context, page);
    return [
      [
        _Entry(Icons.bookmark, const Color(0xFF3390EC), 'Saved Messages', 'Notes to yourself', _openSaved),
        _Entry(Icons.call, const Color(0xFF3FAE62), 'Recent Calls', 'Call history', () => go(const CallsScreen())),
        _Entry(Icons.devices, const Color(0xFFE8943A), 'Devices', 'Active sessions', () => go(const DevicesScreen())),
        _Entry(Icons.folder, const Color(0xFF45A9D6), 'Chat Folders', 'Group your chats', () => go(const ChatFoldersScreen())),
      ],
      [
        _Entry(Icons.notifications, const Color(0xFFE5534B), 'Notifications and Sounds', 'Messages, groups, channels', () => go(const NotificationsScreen())),
        _Entry(Icons.lock, const Color(0xFF8A8F98), 'Privacy and Security', 'Blocked users, passcode', () => go(const PrivacyScreen())),
        _Entry(Icons.pie_chart, const Color(0xFF3FAE62), 'Data and Storage', 'Auto-download, usage', () => go(const DataStorageScreen())),
        _Entry(Icons.chat_bubble, const Color(0xFFE8943A), 'Chat Settings', 'Text size, theme', () => go(const ChatSettingsScreen())),
        _Entry(Icons.battery_saver, const Color(0xFFD9A32B), 'Power Saving', 'Animations and effects', () => go(const PowerSavingScreen())),
        _Entry(Icons.language, const Color(0xFF9B6BDF), 'Language', 'English', () => go(const LanguageScreen())),
      ],
      [
        _Entry(Icons.theater_comedy, const Color(0xFF6C61DF), 'Simulator', 'Backup, sample data, how-to', () => go(const SimulatorScreen())),
      ],
      [
        _Entry(Icons.help, const Color(0xFF45A9D6), 'Help', 'FAQ, privacy, about', () => go(const HelpScreen())),
      ],
    ];
  }

  Widget _row(_Entry e) => InkWell(
        onTap: e.open,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
          child: Row(children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(color: e.color, borderRadius: BorderRadius.circular(9)),
              child: Icon(e.icon, size: 20, color: Colors.white),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.title, style: TextStyle(fontSize: 16, color: context.tg.text)),
                Text(e.subtitle, style: TextStyle(fontSize: 13, color: context.tg.secondaryText)),
              ]),
            ),
          ]),
        ),
      );

  Widget _header() {
    final me = context.store.me;
    return InkWell(
      onTap: () => push(context, const MyProfileScreen()),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(children: [
          Avatar(id: me.id, name: me.name, size: 90),
          const SizedBox(height: 10),
          Text(me.name,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: context.tg.text)),
          const SizedBox(height: 2),
          Text([me.phone, if (me.username.isNotEmpty) '@${me.username}'].join('  •  '),
              textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: context.tg.secondaryText)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _query?.trim().toLowerCase();
    final groups = _groups();
    final matches = q == null
        ? const <_Entry>[]
        : [for (final e in groups.expand((g) => g)) if ('${e.title} ${e.subtitle}'.toLowerCase().contains(q)) e];
    return Scaffold(
      appBar: AppBar(
        // A tab root: only search mode has a back button.
        automaticallyImplyLeading: false,
        leading: q != null ? BackButton(onPressed: () => setState(() => _query = null)) : null,
        title: q == null
            ? const Text('Settings')
            : TextField(
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Search settings', border: InputBorder.none),
                onChanged: (v) => setState(() => _query = v),
              ),
        actions: [
          if (q == null) ...[
            IconButton(
                tooltip: 'Search settings',
                icon: const Icon(Icons.search),
                onPressed: () => setState(() => _query = '')),
            IconButton(
                tooltip: 'Edit profile',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => push(context, const EditProfileScreen())),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: q != null
            ? [
                for (final e in matches) _row(e),
                if (matches.isEmpty) const Padding(padding: EdgeInsets.only(top: 80), child: EmptyState(icon: Icons.search, title: 'No results')),
              ]
            : [
                _header(),
                const SectionGap(),
                for (final g in groups) ...[for (final e in g) _row(e), const SectionGap()],
                SettingsRow(icon: Icons.logout, color: context.tg.destructive, title: 'Log Out', onTap: _logOut),
                const SectionGap(note: 'TG 1.0.0 — a local demo. Nothing is sent to any server.'),
              ],
      ),
    );
  }
}
