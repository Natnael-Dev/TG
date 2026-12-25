import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/format.dart';
import '../../widgets/tab_icons.dart';
import '../chat/attach_sheet.dart' show recoverLostPicks;
import '../contacts/contacts_screen.dart';
import '../profile/my_profile_screen.dart';
import '../settings/settings_screen.dart';
import 'chat_list.dart';

/// Root of the signed-in app: four tabs under a floating pill bar.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _barHeight = 54.0, _barMargin = 8.0, _barSide = 26.0;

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
        2 => const SettingsScreen(),
        _ => const MyProfileScreen(),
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
              // Every tab's Scaffold shows the same snack bar; only the visible
              // one may take part in route transitions.
              children: [
                for (var i = 0; i < 4; i++)
                  HeroMode(enabled: i == _index, child: _built.contains(i) ? _tab(i) : const SizedBox()),
              ],
            ),
          ),
          // The list fades out behind the bar.
          if (!keyboard)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: mq.padding.bottom + 60,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        context.tg.background.withValues(alpha: 0),
                        context.tg.background.withValues(alpha: 0.95),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (!keyboard)
            Positioned(
              left: _barSide,
              right: _barSide,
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

  static const _labels = ['Chats', 'Contacts', 'Settings', 'Profile'];

  Widget _icon(BuildContext context, int i, Color color) {
    final selected = i == index;
    final me = context.store.me;
    return switch (i) {
      0 => TabGlyph.chats(color: color, filled: selected),
      1 => Icon(selected ? Icons.account_circle : Icons.account_circle_outlined, size: 24, color: color),
      2 => TabGlyph.settings(color: color, filled: selected),
      _ => Avatar(id: me.id, name: me.name, size: 22),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tg;
    final store = context.store;
    final unread = store.chats.where((c) => !c.archived && !c.muted && c.unread > 0).length;
    return Container(
      key: const ValueKey('tab-bar'),
      height: _HomeScreenState._barHeight,
      constraints: const BoxConstraints(maxWidth: 328),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.actionBar,
        borderRadius: BorderRadius.circular(27),
        border: Border.all(color: c.text.withValues(alpha: 0.06)),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 2))],
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < _labels.length; i++)
          Expanded(
            child: Semantics(
              selected: i == index,
              button: true,
              child: InkWell(
                key: ValueKey('tab-${_labels[i]}'),
                borderRadius: BorderRadius.circular(24),
                onTap: () => onSelect(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: c.accent.withValues(alpha: i == index ? 0.13 : 0),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
                    Positioned(
                      top: 3,
                      child: SizedBox(
                          height: 24,
                          child: Center(child: _icon(context, i, i == index ? c.accent : c.text))),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 4,
                      child: Text(_labels[i],
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                              fontSize: 11.5,
                              height: 1.2,
                              fontWeight: FontWeight.w500,
                              color: i == index ? c.accent : c.text)),
                    ),
                    if (i == 0 && unread > 0 && store.toggle('notify.badge'))
                      // Starts just left of the icon's centre and grows rightwards.
                      Positioned.fill(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: FractionalTranslation(
                            translation: const Offset(0.5, 0),
                            child: Container(
                              key: const ValueKey('tab-badge'),
                              constraints: const BoxConstraints(minWidth: 18),
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                color: c.accent,
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: c.actionBar, width: 1.5),
                              ),
                              child: Text(compactCount(unread),
                                  textAlign: TextAlign.center,
                                  textScaler: TextScaler.noScaling,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      height: 1.25,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
