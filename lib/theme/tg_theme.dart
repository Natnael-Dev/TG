import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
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
    sectionGap: Color(0xFFF1F1F3),
    actionBar: Color(0xFFFFFFFF),
    actionBarText: Color(0xFF1A1D21),
    actionBarSubtitle: Color(0xFF838C96),
    accent: Color(0xFF229AF0),
    text: Color(0xFF1A1D21),
    secondaryText: Color(0xFF848688),
    divider: Color(0xFFD9D9D9),
    unread: Color(0xFF229AF0),
    unreadMuted: Color(0xFFBEC3C7),
    check: Color(0xFF0F9DE6),
    online: Color(0xFF36B0F4),
    chatBackground: Color(0xFFB7D3EA),
    bubbleIn: Color(0xFFFFFFFF),
    bubbleOut: Color(0xFFE6F2FC),
    bubbleOutText: Color(0xFF000000),
    bubbleOutTime: Color(0xFF8CAABD),
    bubbleInTime: Color(0xFFA1AAB3),
    destructive: Color(0xFFDD4B39),
    tabInactive: Color(0xFF1A1D21),
  );

  static const dark = TgColors(
    background: Color(0xFF1D2733),
    surface: Color(0xFF1D2733),
    sectionGap: Color(0xFF151E27),
    actionBar: Color(0xFF242D39),
    actionBarText: Color(0xFFFFFFFF),
    actionBarSubtitle: Color(0xFF8B97A2),
    accent: Color(0xFF64B5EF),
    text: Color(0xFFFFFFFF),
    secondaryText: Color(0xFF7D8B99),
    divider: Color(0xFF121921),
    unread: Color(0xFF64B5EF),
    unreadMuted: Color(0xFF3E5263),
    check: Color(0xFF64B5EF),
    online: Color(0xFF64B5EF),
    chatBackground: Color(0xFF151E27),
    bubbleIn: Color(0xFF232E3B),
    bubbleOut: Color(0xFF3E618A),
    bubbleOutText: Color(0xFFFFFFFF),
    bubbleOutTime: Color(0xFF8FBCDF),
    bubbleInTime: Color(0xFF8091A0),
    destructive: Color(0xFFEC6F6F),
    tabInactive: Color(0xFFAEB6BF),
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
    fontFamilyFallback: const ['TgEmoji'],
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
