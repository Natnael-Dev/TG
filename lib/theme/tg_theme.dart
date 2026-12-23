import 'package:flutter/material.dart';

/// Telegram colour tokens. Values are tracked in DESIGN_SYSTEM.md.
@immutable
class TgColors extends ThemeExtension<TgColors> {
  const TgColors({
    required this.background,
    required this.surface,
    required this.sectionGap,
    required this.actionBar,
    required this.actionBarText,
    required this.actionBarSubtitle,
    required this.accent,
    required this.text,
    required this.secondaryText,
    required this.divider,
    required this.unread,
    required this.unreadMuted,
    required this.check,
    required this.online,
    required this.chatBackground,
    required this.bubbleIn,
    required this.bubbleOut,
    required this.bubbleOutText,
    required this.bubbleOutTime,
    required this.bubbleInTime,
    required this.destructive,
    required this.tabInactive,
  });

  final Color background, surface, sectionGap, actionBar, actionBarText;
  final Color actionBarSubtitle, accent, text, secondaryText, divider;
  final Color unread, unreadMuted, check, online, chatBackground;
  final Color bubbleIn, bubbleOut, bubbleOutText, bubbleOutTime, bubbleInTime;
  final Color destructive, tabInactive;

  static const light = TgColors(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    sectionGap: Color(0xFFF0F0F0),
    actionBar: Color(0xFFFFFFFF),
    actionBarText: Color(0xFF000000),
    actionBarSubtitle: Color(0xFF7C8286),
    accent: Color(0xFF3390EC),
    text: Color(0xFF000000),
    secondaryText: Color(0xFF8A8E91),
    divider: Color(0xFFE4E4E4),
    unread: Color(0xFF3FAE62),
    unreadMuted: Color(0xFFC4C9CC),
    check: Color(0xFF46AA36),
    online: Color(0xFF4BCB1C),
    chatBackground: Color(0xFFC8D9A8),
    bubbleIn: Color(0xFFFFFFFF),
    bubbleOut: Color(0xFFEFFDDE),
    bubbleOutText: Color(0xFF000000),
    bubbleOutTime: Color(0xFF55AB4F),
    bubbleInTime: Color(0xFFA1AAB3),
    destructive: Color(0xFFE14B4B),
    tabInactive: Color(0xFF6E777E),
  );

  static const dark = TgColors(
    background: Color(0xFF1C242F),
    surface: Color(0xFF1C242F),
    sectionGap: Color(0xFF131B24),
    actionBar: Color(0xFF242F3D),
    actionBarText: Color(0xFFFFFFFF),
    actionBarSubtitle: Color(0xFF8B9BAA),
    accent: Color(0xFF64B5EF),
    text: Color(0xFFFFFFFF),
    secondaryText: Color(0xFF7D8E9E),
    divider: Color(0xFF111922),
    unread: Color(0xFF5CA3D8),
    unreadMuted: Color(0xFF475665),
    check: Color(0xFF6EC4FF),
    online: Color(0xFF64B5EF),
    chatBackground: Color(0xFF0E1621),
    bubbleIn: Color(0xFF212D3B),
    bubbleOut: Color(0xFF3D6A97),
    bubbleOutText: Color(0xFFFFFFFF),
    bubbleOutTime: Color(0xFFB0D3F4),
    bubbleInTime: Color(0xFF7D8E9E),
    destructive: Color(0xFFEC6F6F),
    tabInactive: Color(0xFF7D8E9E),
  );

  @override
  TgColors copyWith() => this;

  @override
  TgColors lerp(TgColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension TgContext on BuildContext {
  TgColors get tg => Theme.of(this).extension<TgColors>()!;
}

ThemeData tgTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? TgColors.light : TgColors.dark;
  return ThemeData(
    brightness: brightness,
    fontFamily: 'Roboto',
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: c.accent,
      brightness: brightness,
    ).copyWith(primary: c.accent, surface: c.surface, onSurface: c.text),
    scaffoldBackgroundColor: c.background,
    dividerColor: c.divider,
    extensions: [c],
    appBarTheme: AppBarTheme(
      backgroundColor: c.actionBar,
      foregroundColor: c.actionBarText,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 20,
        fontWeight: FontWeight.w500,
        color: c.actionBarText,
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}
