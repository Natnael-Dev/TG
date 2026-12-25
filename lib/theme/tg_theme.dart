import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    required this.button,
    required this.listName,
    required this.listMessage,
    required this.listSender,
    required this.listAttachment,
    required this.pinnedIcon,
    required this.muteIcon,
    required this.archive,
    required this.bubbleCheck,
    required this.linkIn,
    required this.linkOut,
  });

  final Color background, surface, sectionGap, actionBar, actionBarText;
  final Color actionBarSubtitle, accent, text, secondaryText, divider;
  final Color unread, unreadMuted, check, online, chatBackground;
  final Color bubbleIn, bubbleOut, bubbleOutText, bubbleOutTime, bubbleInTime;
  final Color destructive, tabInactive;

  /// Compose, send and microphone buttons.
  final Color button;

  // Chat list rows.
  final Color listName, listMessage, listSender, listAttachment, pinnedIcon, muteIcon, archive;

  /// Delivery ticks and links inside bubbles.
  final Color bubbleCheck, linkIn, linkOut;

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
    button: Color(0xFF229AF0),
    listName: Color(0xFF1A1D21),
    listMessage: Color(0xFF75787A),
    listSender: Color(0xFF1D80C2),
    listAttachment: Color(0xFF1D80C2),
    pinnedIcon: Color(0xFF919294),
    muteIcon: Color(0xFFBDC1C4),
    archive: Color(0xFF9FAAB3),
    bubbleCheck: Color(0xFF1B9BE6),
    linkIn: Color(0xFF0A79BD),
    linkOut: Color(0xFF097BC3),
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
    button: Color(0xFF229AF0),
    listName: Color(0xFFE9EEF4),
    listMessage: Color(0xFF7D8B99),
    listSender: Color(0xFFE9EEF4),
    listAttachment: Color(0xFF7D8E98),
    pinnedIcon: Color(0xFF586D80),
    muteIcon: Color(0xFF4E5F6A),
    archive: Color(0xFF2E3E4B),
    bubbleCheck: Color(0xFF87C7FF),
    linkIn: Color(0xFF79C4FC),
    linkOut: Color(0xFF9ACDFF),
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

/// Paints the system navigation bar in [color], so that it reads as part of the
/// screen. Ignored where Android draws the app behind the bar (15 and later).
SystemUiOverlayStyle navigationBarStyle(Color color, {required bool dark}) => SystemUiOverlayStyle(
      systemNavigationBarColor: color,
      systemNavigationBarDividerColor: color,
      systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    );

ThemeData tgTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? TgColors.light : TgColors.dark;
  return ThemeData(
    brightness: brightness,
    fontFamily: 'Roboto',
    fontFamilyFallback: const ['TgEmoji'],
    useMaterial3: true,
    // Telegram sets text without Material's extra letter spacing.
    typography: Typography.material2021(
      englishLike: Typography.englishLike2021.apply(letterSpacingFactor: 0),
      dense: Typography.dense2021.apply(letterSpacingFactor: 0),
      tall: Typography.tall2021.apply(letterSpacingFactor: 0),
    ),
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
