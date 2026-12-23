import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';

/// Plain settings sub-screen: action bar plus a scrolling list.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.title, required this.children, this.actions});
  final String title;
  final List<Widget> children;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title), actions: actions),
        body: ListView(
          padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 24),
          children: children,
        ),
      );
}

/// The store only persists booleans, so a single choice is kept as one
/// `key=option` flag.
String choiceOf(AppStore store, String key, List<String> options, [String? fallback]) =>
    options.firstWhere((o) => store.toggle('$key=$o', fallback: false),
        orElse: () => fallback ?? options.first);

void setChoice(AppStore store, String key, String value) {
  store.toggles.removeWhere((k, _) => k.startsWith('$key='));
  store.setToggle('$key=$value', true);
}

/// Radio dialog for a persisted single choice.
Future<void> pickChoice(BuildContext context, String title, String key, List<String> options,
    [String? fallback]) async {
  final store = context.store;
  final current = choiceOf(store, key, options, fallback);
  final picked = await showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(title: Text(title), children: [
      for (final o in options)
        ListTile(
          leading: Icon(o == current ? Icons.radio_button_checked : Icons.radio_button_off,
              color: o == current ? ctx.tg.accent : ctx.tg.secondaryText),
          title: Text(o),
          onTap: () => Navigator.pop(ctx, o),
        ),
    ]),
  );
  if (picked != null) setChoice(store, key, picked);
}

/// Dialog for things this demo cannot do, so no button silently does nothing.
Future<void> explain(BuildContext context, String title, String message) => showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
