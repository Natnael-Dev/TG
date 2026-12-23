import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../calls/calls_screen.dart';
import '../chat/attach_sheet.dart' show recoverLostPicks;
import '../contacts/contacts_screen.dart';
import '../settings/settings_screen.dart';
import 'chat_list.dart';

/// Root of the signed-in app: four tabs under a floating pill bar.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _barHeight = 56.0, _barMargin = 8.0;

  int _index = 0;
  final Set<int> _built = {0};
  final _chatsScroll = ScrollController();
  final _contactsScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) recoverLostPicks(context.store);
    });
  }

  @override
  void dispose() {
    _chatsScroll.dispose();
    _contactsScroll.dispose();
    super.dispose();
  }

  void _select(int i) {
    if (i == _index) {
      final c = i == 0 ? _chatsScroll : (i == 1 ? _contactsScroll : null);
      if (c != null && c.hasClients) {
        c.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _index = i;
      _built.add(i);
    });
  }

  Widget _tab(int i) => switch (i) {
        0 => ChatsTab(controller: _chatsScroll, onTab: _select),
        1 => ContactsScreen(controller: _contactsScroll),
        2 => const CallsScreen(),
        _ => const SettingsScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final inset = _barHeight + _barMargin * 2;
    final keyboard = mq.viewInsets.bottom > 0;
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Material(
        color: context.tg.background,
        child: Stack(children: [
          // Tabs see the bar as part of the bottom safe area.
          MediaQuery(
            data: keyboard
                ? mq
                : mq.copyWith(
                    padding: mq.padding.copyWith(bottom: mq.padding.bottom + inset),
                    viewPadding: mq.viewPadding.copyWith(bottom: mq.viewPadding.bottom + inset)),
            child: IndexedStack(
              index: _index,
              children: [for (var i = 0; i < 4; i++) _built.contains(i) ? _tab(i) : const SizedBox()],
            ),
          ),
          if (!keyboard)
            Positioned(
              left: _barMargin,
              right: _barMargin,
              bottom: mq.padding.bottom + _barMargin,
              child: Center(child: _TabBar(index: _index, onSelect: _select)),
            ),
        ]),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.index, required this.onSelect});
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final unread = store.chats.where((c) => !c.archived && !c.muted && c.unread > 0).length;
    const labels = ['Chats', 'Contacts', 'Calls', 'Settings'];
    const icons = [
      Icons.chat_bubble_rounded,
      Icons.people_alt_rounded,
      Icons.call_rounded,
      Icons.settings_rounded,
    ];
    return Container(
      height: _HomeScreenState._barHeight,
      constraints: const BoxConstraints(maxWidth: 328),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.tg.actionBar,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 2))],
      ),
      child: Row(children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: Semantics(
              selected: i == index,
              button: true,
              child: InkWell(
                key: ValueKey('tab-${labels[i]}'),
                borderRadius: BorderRadius.circular(24),
                onTap: () => onSelect(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: context.tg.accent.withValues(alpha: i == index ? 0.12 : 0),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    SizedBox(
                      height: 27,
                      child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                        Icon(icons[i], size: 25, color: i == index ? context.tg.accent : context.tg.text),
                        if (i == 0 && unread > 0 && store.toggle('notify.badge'))
                          Positioned(
                            left: 16,
                            top: -1,
                            child: Container(
                              key: const ValueKey('tab-badge'),
                              constraints: const BoxConstraints(minWidth: 17),
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: context.tg.accent,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text('$unread',
                                  textAlign: TextAlign.center,
                                  textScaler: TextScaler.noScaling,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                            ),
                          ),
                      ]),
                    ),
                    Text(labels[i],
                        maxLines: 1,
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                            fontSize: 12,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: i == index ? context.tg.accent : context.tg.text)),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
