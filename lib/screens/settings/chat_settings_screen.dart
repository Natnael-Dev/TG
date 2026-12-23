import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';

class ChatSettingsScreen extends StatelessWidget {
  const ChatSettingsScreen({super.key});

  static const minText = 12.0, maxText = 30.0;

  /// Null follows the theme.
  static const wallpapers = <String, int?>{
    'Default': null,
    'Mint': 0xFFDFE8DD,
    'Sky': 0xFFDCEBF5,
    'Lavender': 0xFFE9E2F4,
    'Sand': 0xFFF5E6DA,
  };

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final size = store.textSize.clamp(minText, maxText);
    const modes = {ThemeMode.system: 'System default', ThemeMode.light: 'Day', ThemeMode.dark: 'Night'};
    return Scaffold(
      appBar: AppBar(title: const Text('Chat Settings')),
      body: ListView(children: [
        const SectionHeader('Message text size'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(children: [
            Expanded(
              child: Slider(
                min: minText,
                max: maxText,
                divisions: (maxText - minText).toInt(),
                value: size,
                onChanged: store.setTextSize,
              ),
            ),
            SizedBox(
              width: 36,
              child: Text('${size.round()}', style: TextStyle(color: context.tg.accent, fontSize: 16)),
            ),
          ]),
        ),
        _Preview(size: size),
        const SectionGap(),
        const SectionHeader('Chat background'),
        Padding(
          padding: const EdgeInsets.fromLTRB(21, 4, 21, 14),
          child: Wrap(alignment: WrapAlignment.spaceBetween, runSpacing: 10, children: [
            for (final w in wallpapers.entries)
              _Swatch(
                label: w.key,
                color: w.value == null ? context.tg.chatBackground : Color(w.value!),
                selected: store.wallpaper == w.value,
                onTap: () => store.setWallpaper(w.value),
              ),
          ]),
        ),
        const SectionGap(),
        const SectionHeader('Color theme'),
        for (final m in modes.entries)
          SettingsRow(
            title: m.value,
            onTap: () => store.setThemeMode(m.key),
            trailing: Icon(
              store.themeMode == m.key ? Icons.radio_button_checked : Icons.radio_button_off,
              color: store.themeMode == m.key ? context.tg.accent : context.tg.secondaryText,
            ),
          ),
        const SectionGap(note: 'System default follows your device appearance.'),
      ]),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.tg;
    final wallpaper = context.store.wallpaper;
    final background = wallpaper == null ? c.chatBackground : Color(wallpaper);
    Widget bubble(String text, {required bool out}) => Align(
          alignment: out ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 290),
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
                color: out ? c.bubbleOut : c.bubbleIn, borderRadius: BorderRadius.circular(17)),
            child: Text(text, style: TextStyle(fontSize: size, color: out ? c.bubbleOutText : c.text)),
          ),
        );
    return Container(
      color: background,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(children: [
        bubble('Good morning! 👋', out: false),
        bubble('Do you know what time it is?', out: false),
        bubble('It is half past nine.', out: true),
      ]),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.label, required this.color, required this.selected, required this.onTap});
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: '$label background',
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                    color: selected ? context.tg.accent : context.tg.unreadMuted, width: selected ? 3 : 1),
              ),
              child: selected ? Icon(Icons.check, color: context.tg.accent) : null,
            ),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, color: context.tg.secondaryText)),
          ]),
        ),
      );
}
