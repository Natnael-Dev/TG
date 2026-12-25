import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/media.dart';
import '../data/store.dart';

import '../theme/tg_theme.dart';

const _avatarGradients = [
  [Color(0xFFFF845E), Color(0xFFD45246)],
  [Color(0xFFFEBB5B), Color(0xFFF68136)],
  [Color(0xFFB694F9), Color(0xFF6C61DF)],
  [Color(0xFF9AD164), Color(0xFF46BA43)],
  [Color(0xFF5BCBE3), Color(0xFF359AD4)],
  [Color(0xFF5CAFFA), Color(0xFF408ACF)],
  [Color(0xFFFF8AAC), Color(0xFFD95574)],
];

List<Color> avatarColors(String id) => id == 'saved'
    ? const [Color(0xFF69BDF9), Color(0xFF409FE1)]
    : _avatarGradients[id.codeUnits.fold<int>(0, (a, b) => a + b) % _avatarGradients.length];

String initials(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '';
  final first = String.fromCharCode(words.first.runes.first);
  if (words.length == 1) return first.toUpperCase();
  return (first + String.fromCharCode(words.last.runes.first)).toUpperCase();
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.id, required this.name, this.size = 54, this.icon, this.online = false});
  final String id, name;
  final double size;
  final IconData? icon;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
            colors: avatarColors(id), begin: Alignment.topCenter, end: Alignment.bottomCenter),
      ),
      child: icon != null
          ? Icon(icon, color: Colors.white, size: size * 0.52)
          : Text(initials(name),
              textScaler: TextScaler.noScaling,
              style: TextStyle(color: Colors.white, fontSize: size * 0.38, fontWeight: FontWeight.w700)),
    );
    // Looked up by id so every list shows a chosen picture without extra wiring.
    final store = context.dependOnInheritedWidgetOfExactType<StoreScope>()?.notifier;
    final file = Media.resolve(store?.photoOf(id));
    final face = file == null
        ? circle
        : ClipOval(
            child: Image.file(file,
                width: size,
                height: size,
                fit: BoxFit.cover,
                cacheWidth: (size * 3).round(),
                errorBuilder: (_, _, _) => circle));
    if (!online) return face;
    return Stack(children: [
      face,
      Positioned(
        right: 1,
        bottom: 1,
        child: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
              color: context.tg.online,
              shape: BoxShape.circle,
              border: Border.all(color: context.tg.background, width: 2)),
        ),
      ),
    ]);
  }
}

/// Black system bars with light icons, for full-screen media and calls.
class DarkSystemBars extends StatelessWidget {
  const DarkSystemBars({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.light, child: child);
}

/// Blue section title used on settings-style screens.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(21, 15, 21, 6),
        child: Text(title,
            style: TextStyle(color: context.tg.accent, fontSize: 15, fontWeight: FontWeight.w500)),
      );
}

/// Grey gap between sections, optionally with explanatory text.
class SectionGap extends StatelessWidget {
  const SectionGap({super.key, this.note});
  final String? note;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: context.tg.sectionGap,
        padding: note == null
            ? const EdgeInsets.only(top: 12)
            : const EdgeInsets.fromLTRB(21, 10, 21, 17),
        child: note == null
            ? null
            : Text(note!, style: TextStyle(color: context.tg.secondaryText, fontSize: 14)),
      );
}

class SettingsRow extends StatelessWidget {
  const SettingsRow({super.key, required this.title, this.subtitle, this.icon, this.value, this.onTap, this.onLongPress, this.trailing, this.color});
  final String title;
  final String? subtitle, value;
  final IconData? icon;
  final VoidCallback? onTap, onLongPress;
  final Widget? trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 8),
            child: Row(children: [
              if (icon != null) ...[
                Icon(icon, color: color ?? context.tg.secondaryText),
                const SizedBox(width: 22),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: TextStyle(fontSize: 16, color: color ?? context.tg.text)),
                  if (subtitle != null)
                    Text(subtitle!, style: TextStyle(fontSize: 13, color: context.tg.secondaryText)),
                ]),
              ),
              if (value != null)
                Text(value!, style: TextStyle(fontSize: 16, color: context.tg.accent)),
              ?trailing,
            ]),
          ),
        ),
      );
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({super.key, required this.title, this.subtitle, required this.value, required this.onChanged});
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SettingsRow(
        title: title,
        subtitle: subtitle,
        onTap: () => onChanged(!value),
        trailing: Switch(value: value, onChanged: onChanged),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message});
  final IconData icon;
  final String title;
  final String? message;

  @override
  // Scrolls when a small screen, large text or the keyboard leaves no room.
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 72, color: context.tg.secondaryText.withValues(alpha: 0.6)),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message!, textAlign: TextAlign.center, style: TextStyle(color: context.tg.secondaryText)),
            ],
          ]),
        ),
      );
}

Future<bool> confirm(BuildContext context, {required String title, required String message, String action = 'Delete'}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action, style: TextStyle(color: ctx.tg.destructive)),
        ),
      ],
    ),
  );
  return result ?? false;
}

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
}

/// Asks before edits are lost by leaving a screen.
class UnsavedGuard extends StatelessWidget {
  const UnsavedGuard({super.key, required this.dirty, required this.onSave, required this.child});
  final bool dirty;
  final VoidCallback onSave;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !dirty,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final navigator = Navigator.of(context);
          final save = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Save changes?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text('Discard', style: TextStyle(color: ctx.tg.destructive))),
                TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
              ],
            ),
          );
          if (save == null) return;
          save ? onSave() : navigator.pop();
        },
        child: child,
      );
}

Future<T?> push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));
