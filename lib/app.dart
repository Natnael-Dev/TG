import 'package:flutter/material.dart';

import 'data/store.dart';
import 'screens/auth/auth_flow.dart';
import 'screens/home/home_screen.dart';
import 'screens/settings/passcode.dart';
import 'theme/tg_theme.dart';

class TgApp extends StatelessWidget {
  const TgApp({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) => StoreScope(
        store: store,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => MaterialApp(
            // A new navigator on sign-in/out drops every pushed screen.
            key: ValueKey(store.signedIn),
            title: 'TG',
            debugShowCheckedModeBanner: false,
            theme: tgTheme(Brightness.light),
            darkTheme: tgTheme(Brightness.dark),
            themeMode: store.themeMode,
            home: store.signedIn ? const _Lockable(child: HomeScreen()) : const AuthFlow(),
          ),
        ),
      );
}

/// Shows the passcode screen at launch and after returning from background.
class _Lockable extends StatefulWidget {
  const _Lockable({required this.child});
  final Widget child;

  @override
  State<_Lockable> createState() => _LockableState();
}

class _LockableState extends State<_Lockable> {
  late final AppLifecycleListener _lifecycle;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _lock);
    WidgetsBinding.instance.addPostFrameCallback((_) => _lock());
  }

  Future<void> _lock() async {
    if (!mounted || _locked || !passcodeEnabled(context.store)) return;
    _locked = true;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PasscodeLockScreen()));
    _locked = false;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
