import 'package:flutter/material.dart';

import 'data/store.dart';
import 'screens/auth/auth_flow.dart';
import 'screens/home/home_screen.dart';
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
            home: store.signedIn ? const HomeScreen() : const AuthFlow(),
          ),
        ),
      );
}
