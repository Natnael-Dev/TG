import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../theme/tg_theme.dart';

/// Extra family consulted for emoji glyphs. Phones use their own emoji font;
/// golden tests register one under this name.
const emojiFallback = ['TgEmoji'];

/// Applies the emoji fallback to all text below (needed again inside dialogs
/// and sheets, which reset the default text style).
class EmojiText extends StatelessWidget {
  const EmojiText({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Through the theme, because every Material resets the default text style.
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
          // Telegram sets text without extra letter spacing.
          textTheme: theme.textTheme
              .apply(fontFamilyFallback: emojiFallback, letterSpacingFactor: 0)),
      child: child,
    );
  }
}

const quickReactions = ['👍', '❤️', '🔥', '🎉', '😂', '😢', '🤯'];

bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Date pill text: "Today", "Yesterday", "October 29" or "October 29, 2025".
/// Days in the future are always written out.
String separatorLabel(DateTime t, DateTime now) {
  final days = daysBetween(t, now);
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  final base = '${_months[t.month - 1]} ${t.day}';
  return t.year == now.year ? base : '$base, ${t.year}';
}

/// Fill of the floating header, bars and composer.
Color pillColor(BuildContext context) =>
    isDark(context) ? const Color(0xF2212C38) : const Color(0xF7FFFFFF);

/// A floating rounded surface over the wallpaper.
class FloatingPill extends StatelessWidget {
  const FloatingPill({super.key, required this.child, this.radius = 22});
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: isDark(context) ? const Color(0x14FFFFFF) : const Color(0x0F000000)),
    );
    return DecoratedBox(
      decoration: ShapeDecoration(shape: shape, shadows: const [
        BoxShadow(color: Color(0x1F000000), blurRadius: 3, offset: Offset(0, 1)),
      ]),
      child: Material(
        color: pillColor(context),
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

/// Toast that sits above the composer.
void chatToast(BuildContext context, IconData icon, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(8, 0, 8, 66),
      duration: const Duration(seconds: 2),
      backgroundColor: const Color(0xE6262A2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: Row(children: [
        Icon(icon, color: Colors.white, size: 22),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(color: Colors.white))),
      ]),
    ));
}

/// Name colour for group senders, stable per name.
Color senderColor(BuildContext context, String name) {
  const light = [0xFFCC5049, 0xFFD67722, 0xFF955CDB, 0xFF40A920, 0xFF309EBA, 0xFF368AD1, 0xFFC7508B];
  const dark = [0xFFFF8E86, 0xFFFFA357, 0xFFB18FFF, 0xFF4DD6BF, 0xFF45E8D1, 0xFF7AC9FF, 0xFFFF7FD5];
  final i = name.codeUnits.fold<int>(0, (a, b) => a + b) % light.length;
  return Color((isDark(context) ? dark : light)[i]);
}

/// Accent used inside a bubble (reply bar, file icon, waveform, links).
Color bubbleAccent(BuildContext context, bool outgoing) {
  if (!outgoing) return context.tg.accent;
  return isDark(context) ? const Color(0xFFB9DDFF) : context.tg.check;
}

/// The other party of a message, for quotes and forwards.
String authorName(Chat chat, Message m) => m.outgoing ? 'You' : (m.senderName ?? chat.title);

/// Channels are read-only unless the local user administers them.
bool canPost(Chat c) => c.kind != ChatKind.channel || c.isAdmin;
