import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../calls/calls_screen.dart';
import '../chat/chat_screen.dart';
import '../compose/new_message_screen.dart';
import '../compose/new_person_screen.dart';

/// Switches between light and dark, starting from what is on screen now.
void toggleNightMode(BuildContext context) => context.store.setThemeMode(
    Theme.of(context).brightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark);

/// Slides the side menu in above the whole home screen, tab bar included.
/// [onTab] is called for entries that are tabs.
Future<void> showHomeDrawer(BuildContext context, ValueChanged<int> onTab) => showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close menu',
      barrierColor: const Color(0x730A141C),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => Align(alignment: Alignment.centerLeft, child: _HomeDrawer(onTab)),
      transitionBuilder: (_, animation, _, child) => SlideTransition(
        position: Tween(begin: const Offset(-1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
        child: child,
      ),
    );

class _HomeDrawer extends StatelessWidget {
  const _HomeDrawer(this.onTab);
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final me = store.me;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final saved = store.chats.where((c) => c.kind == ChatKind.saved).firstOrNull;

    Widget item(IconData icon, String title, VoidCallback onTap, {Widget? trailing}) =>
        SettingsRow(icon: icon, title: title, onTap: onTap, trailing: trailing);
    // Closes the menu first so that back returns to the home screen.
    void go(Widget page) {
      final navigator = Navigator.of(context)..pop();
      navigator.push(MaterialPageRoute<void>(builder: (_) => page));
    }

    void tab(int i) {
      Navigator.pop(context);
      onTab(i);
    }

    final width = MediaQuery.sizeOf(context).width * 0.86;
    return Drawer(
      width: width < 300 ? width : 300,
      backgroundColor: context.tg.background,
      shape: const RoundedRectangleBorder(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        GestureDetector(
          onTap: () => tab(3),
          child: Container(
          padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 26, 20, 18),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2AABEE), Color(0xFF1B7FB8)]),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Avatar(id: me.id, name: me.name, size: 64),
            const SizedBox(height: 12),
            Text(me.name,
                style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
            Text(me.username.isEmpty ? me.phone : '@${me.username}',
                style: const TextStyle(color: Color(0xE0FFFFFF), fontSize: 14)),
          ]),
        )),
        Expanded(
          child: ListView(padding: const EdgeInsets.symmetric(vertical: 8), children: [
            if (saved != null)
              item(Icons.bookmark_border, 'Saved Messages', () => go(ChatScreen(chatId: saved.id))),
            item(Icons.add_comment_outlined, 'New Chat', () => go(const NewPersonScreen())),
            item(Icons.group_outlined, 'New Group', () => go(const NewGroupScreen())),
            item(Icons.campaign_outlined, 'New Channel', () => go(const NewChannelScreen())),
            item(Icons.person_outline, 'Contacts', () => tab(1)),
            item(Icons.call_outlined, 'Calls', () => go(const CallsScreen())),
            item(Icons.settings_outlined, 'Settings', () => tab(2)),
            item(Icons.nightlight_outlined, 'Night Mode', () => toggleNightMode(context),
                trailing: Switch(value: dark, onChanged: (_) => toggleNightMode(context))),
          ]),
        ),
      ]),
    );
  }
}
