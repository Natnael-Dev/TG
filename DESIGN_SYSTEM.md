# DESIGN_SYSTEM — Telegram mobile look and behaviour (factual values)

Source: DrKLO/Telegram `4a0740d` (13.4.6 / 7421, 2026-12-08). Values were read from source, not measured on a device. Only facts are recorded; no GPL code or assets may be copied.
Paths are relative to `TMessagesProj/src/main/`. `UI/` = `java/org/telegram/ui/`. Colours are **AARRGGBB** (Flutter `Color(0x…)`). Units: dp = logical px; text sizes listed as dp/sp map to Flutter `fontSize`.

## 1. Themes and colour resolution
- Light default = theme "Blue", `assets/bluebubbles.attheme`, default accent id 99 (no recolour). `UI/ActionBar/Theme.java` (`defaultTheme`, `DEFALT_THEME_ACCENT_ID`).
- Default night theme = "Dark Blue", `assets/darkblue.attheme` (`currentNightTheme`). "Night" (neutral black/grey) = `assets/night.attheme`.
- Resolution: .attheme value, else fallback key (`Theme.fallbackKeys`), else `UI/ActionBar/ThemeColors.createDefaultColors` (`defaultColors[key_X]`).
- Unverified: night themes have selectable accents that may recolour values at runtime (`Theme.ThemeAccent.fillAccentColors`); tables show raw file values. `†` = not in the night file, light default applies.

## 2. Colours (theme key without `key_`)
| Key | Light | Dark Blue | Night |
|---|---|---|---|
| **Action bar** | | | |
| actionBarDefault | FFFFFFFF | FF242D39 | FF232326 |
| actionBarDefaultIcon | FF1A1D21 | FFFFFFFF | FFFFFFFF |
| actionBarDefaultTitle | FF1A1D21 | FFFFFFFF | FFFFFFFF |
| actionBarDefaultSubtitle | FF838C96 | 7DDBF2FF | 73F2F2F2 |
| actionBarDefaultSelector | FFF2F2F2 | 1ECFE8FF | 16FFFFFF |
| actionBarDefaultSubmenuBackground | FFFFFFFF | FF283848 | FF282829 |
| actionBarDefaultSubmenuItem | FF1A1D21 | FFFFFFFF | FFFFFFFF |
| actionBarTabActiveText | FF298ACF | FF6ABFFF | FF5CC1FF |
| actionBarTabUnactiveText | FF838C96 | FF8B97A2 | FF8E8E8F |
| actionBarTabLine | FF298ACF | FF64ADFF | FF43B7FF |
| **Surfaces / text** | | | |
| windowBackgroundWhite | FFFFFFFF | FF1D2733 | FF181819 |
| windowBackgroundGray | FFF1F1F3 | FF151E27 | FF000000 |
| windowBackgroundWhiteBlackText | FF1A1D21 | FFFFFFFF | FFFFFFFF |
| windowBackgroundWhiteGrayText | FF8C8F91 | FF7D8B99 | 6EFFFFFF |
| windowBackgroundWhiteGrayText2 | FF8C8F91 | 6FF1FDFF | 6EFDFDFF |
| windowBackgroundWhiteGrayIcon | FF1A1D21 | FF7D8B99 | FF7D7D7D |
| windowBackgroundWhiteBlueHeader | FF2492D6 | FF79C4FC | FF6CB6F8 |
| windowBackgroundWhiteValueText | FF3994D3 | E079C4FC | E069B6FD |
| windowBackgroundWhiteBlueText | FF077FC8 | FF64B5EF | FF64B5EF |
| windowBackgroundWhiteLinkText | FF298ACF | FF5EABE1 | FF57A7E0 |
| windowBackgroundWhiteInputFieldActivated | FF229AF0 | FF6EB2EF | FF6EB2EF |
| divider | FFD9D9D9 | 95000000 | FF000000 |
| listSelector | 0F000000 | 0F000000† | 0F000000† |
| dialogBackground | FFFFFFFF | FF212D3B | FF1E1E1E |
| dialogTextBlack | FF1A1D21 | FFF6F6F6 | FFF6F6F6 |
| dialogButton | FF3691D9 | FF64B5EF | FF64B5EF |
| progressCircle | FF24A6EC | FF64B5FD | FF64B5FD |
| emptyListPlaceholder | FF8C8F91 | FF7D8B99 | FF7D7D7D |
| telegram_color | FF229AF0 | FF229AF0† | FF229AF0† |
| **Chat list** | | | |
| chats_name | FF1A1D21 | FFE9EEF4 | FFF1F1F1 |
| chats_message | FF75787A | FF7D8B99 | FF828282 |
| chats_nameMessage | FF1D80C2 | FFE9EEF4 | FFEBEBEB |
| chats_date | FF848688 | FF737F8B | FF787878 |
| chats_draft | FFDD4B39 | D9FC474A | D9FC474A |
| chats_actionMessage | FF1D7FBF | FF64AFE9 | FF64AFE9 |
| chats_attachMessage | FF1D80C2 | FF7D8E98 | FF828282 |
| chats_sentCheck | FF0F9DE6 | FF64B5EF | FF46ADF3 |
| chats_sentReadCheck | FF0F9CE6 | FF64B5EF | FF46ADF3 |
| chats_sentClock | FFB8BCBF | FF4C5F6A | FF6E6E6E |
| chats_verifiedBackground | FF32A1E5 | FF64B5EF | FF46AAF7 |
| chats_muteIcon | FFBDC1C4 | FF4E5F6A | FF555555 |
| chats_pinnedIcon | FF919294 | FF586D80 | FF646464 |
| chats_pinnedOverlay | 08000000 | 08FFFFFF | 0BFFFFFF |
| chats_onlineCircle | FF36B0F4 | FF64B5EF | FF37A4F9 |
| chats_secretName | FF00A60E | FF71D756 | FF71D756 |
| chats_archiveBackground | FF61AADF | FF5796CC | FF458AD2 |
| chats_archivePinBackground | FF9FAAB3 | FF2E3E4B | FF303030 |
| chats_menuBackground | FFFFFFFF | FF1B242F | FF242426 |
| **Unread badges** | | | |
| chats_unreadCounter | FF229AF0 | FF64B5EF | FF399EF3 |
| chats_unreadCounterMuted | FFBEC3C7 | FF3E5263 | FF454545 |
| chats_unreadCounterText | FFFFFFFF | FFFFFFFF† | FFFFFFFF† |
| **Chat / bubbles / ticks** | | | |
| chat_wallpaper | FF5390D1 | FF151E27 | FF0F0F10 |
| chat_inBubble | FFFFFFFF | FF232E3B | FF1F2123 |
| chat_outBubble | FFE6F2FC | FF3E618A | FF366CAF |
| chat_inBubbleSelected | FFE8F5FC | FF314A61 | FF314A61 |
| chat_outBubbleSelected | FFD6F2FF | FF4B7DAF | FF4B7DAF |
| chat_inBubbleShadow | FF1D3753 | 32000000 | 32000000 |
| chat_outBubbleShadow | FF01304A | 32000000 | 32000000 |
| chat_messageTextIn | FF000000 | FFFAFAFA | FFFAFAFA |
| chat_messageTextOut | FF000000 | FFFAFAFA | FFFAFAFA |
| chat_messageLinkIn | FF0A79BD | FF79C4FC | FF79C4FC |
| chat_messageLinkOut | FF097BC3 | FF9ACDFF | FFAEDFFF |
| chat_inTimeText | FFA1AAB3 | D98091A0 | FF7D7F81 |
| chat_outTimeText | F78CAABD | FF8FBCDF | FF94D3F6 |
| chat_outSentCheck | FF1B9BE6 | FF87C7FF | E1C9F0FF |
| chat_outSentCheckRead | FF1B9BE6 | FF87C7FF | E1C9F0FF |
| chat_outSentClock | DC8CAABD | FF82ABCB | FF99C9EF |
| chat_mediaTimeBackground | 66000000 | 66000000† | 66000000† |
| chat_mediaTimeText | FFFFFFFF | FFFFFFFF† | FFFFFFFF† |
| chat_mediaSentCheck | FFFFFFFF | FFFFFFFF† | FFFFFFFF† |
| chat_serviceBackground | - | 82354251 | 96373737 |
| chat_serviceText | FFFFFFFF | FFFFFFFF† | FFFFFFFF† |
| chat_inReplyLine | EB359DE6 | FF79C4FC | FF79C4FC |
| chat_outReplyLine | FF379AE3 | FF9ACDFF | FF7ECEFF |
| chat_inReplyNameText | FF208DD6 | FF79C4FC | FF79C4FC |
| chat_outReplyNameText | FF2489CE | FF9ACDFF | FF9FD9FF |
| chat_goDownButton | FFFFFFFF | FF212D3B | FF212122 |
| chat_goDownButtonCounterBackground | FF229AF0 | FF51AAEE | FF51AAEE |
| chat_topPanelBackground | FFFFFFFF | FF212D3B | FF1A1A1B |
| **Input bar** | | | |
| chat_messagePanelBackground | FFFFFFFF | FF212D3B | FF1E1E1F |
| chat_messagePanelText | FF000000 | FFFFFFFF | FFFFFFFF |
| chat_messagePanelHint | FF858A84 | 6EDBEFFF | 64FFFFFF |
| chat_messagePanelIcons | FF8E959B | 6EE0F0FF | 64FFFFFF |
| chat_messagePanelSend | FF229AF0 | FF229AF0 | FF229AF0 |
| chat_messagePanelCursor | FF54A1DB | FF54A1DB† | FF54A1DB† |
| chat_messagePanelVoiceBackground | FF61B0EA | FF229AF0† | FF448BCC |
| chat_emojiPanelBackground | FFF0F2F5 | FF1D2733 | FF1E1E1F |
| **Settings / switches / checks** | | | |
| switchTrack | FFA6ADB3 | FF5D7484 | FF606060 |
| switchTrackChecked | FF229AF0 | FF61A3D7 | FF459CE3 |
| radioBackground | FFB3B3B3 | 9E7D8B99 | FF606060 |
| radioBackgroundChecked | FF229AF0 | FF64B5EF | FF48A6EF |
| checkbox | FF5EC245 | FF5EC245† | FF5EC245† |
| checkboxCheck | FFFFFFFF | FFFFFFFF† | FFFFFFFF† |
| **FAB (solid style) and glass nav** | | | |
| chats_actionBackground | FF61AADF | FF5FA3DE | FF5EA0DB |
| chats_actionIcon | FFFFFFFF | FFFFFFFF† | FFFFFFFF† |
| featuredStickers_addButton | FF229AF0 | FF229AF0† | FF229AF0† |
| featuredStickers_addButtonPressed | FF4299DB | FF2288D1† | FF2288D1† |
| glass_tabSelected | FF1A91E6 | FF1A91E6† | FF1A91E6† |
| glass_tabSelectedText | FF0D7FCF | FF0D7FCF† | FF0D7FCF† |
| glass_tabUnselected | FF1A1D21 | FF1A1D21† | FF1A1D21† |
| glass_defaultIcon | 991B2227 | A0FFFFFF | A0FFFFFF |
| glass_defaultText | 991B2227 | A0FFFFFF | A0FFFFFF |
| glass_targetMainTabs | FFFFFFFF | FF202E3E | FF232324 |
| glass_targetMainTopPanel | FFFFFFFF | FF233141 | FF232324 |
- `chat_serviceBackground` light is derived from the wallpaper at runtime (no file value). `chat_wallpaper` light is only a base colour; the real default wallpaper/pattern is **unverified**.
- Icons behind settings rows use fixed vertical gradients (top→bottom), `UI/Components/IconBackgroundColors`: BLUE 1CA5ED→1488E1, BLUE_DEEP 4F85F6→3568E8, ORANGE F09F1B→E18A11, ORANGE_DEEP F28B31→E26314, GREEN 55CA47→27B434, RED F45255→DF3955, CYAN 32C0CE→1D9CC6, PURPLE C46EF4→9F55DF, GRAY 8699AA→6E8397 (all FF alpha).

## 3. Avatars
Vertical linear gradient, top `avatar_background{C}` → bottom `avatar_background2{C}`; initials `avatar_text` FFFFFFFF, bold. Index = `abs(id % 7)`. `UI/Components/AvatarDrawable` (`getColorIndex`, `draw`), `Theme.keys_avatar_background[2]`.

| Idx / colour | Light | Dark Blue | Night |
|---|---|---|---|
| 0 Red | FF845E→D45246 | E86C6A→E14747 | DC805B→D9614F |
| 1 Orange | FEBB5B→F68136 | F2BC64→E58943 | F2BC64→E58943 |
| 2 Violet | B694F9→6C61DF | same | same |
| 3 Green | 9AD164→46BA43 | same | same |
| 4 Cyan | 5BCBE3→359AD4 | same | same |
| 5 Blue | 5CAFFA→408ACF | same | same |
| 6 Pink | FF8AAC→D95574 | same | same |
| Saved Messages | 69BDF9→409FE1 (file gives top only; bottom unverified) | 69BDF9→409FE1 | 4FA1E8→1A88E7 |

## 4. Typography
`AndroidUtilities.bold()` marks titles/names (Roboto Medium-class weight; exact typeface/weight per platform **unverified**). Default message font 16 (tablet 18): `messenger/SharedConfig.fontSize`.

## 5. Action bar — `UI/ActionBar/ActionBar.java`
- Height 56 portrait, 48 landscape, 58 tablet, plus status bar (`getCurrentActionBarHeight`).
- Back button 54×54 (`createBackButtonImage`, `backButtonImageView`).
- Title: 20 phone portrait, 18 with subtitle/landscape, 17 in "glass" mode (`setTextSize` calls in `onMeasure`). Subtitle 14 (16 in some layouts).
- Newest source has a "glass" mode: blurred floating capsules for back, title and menu, radius 23 (`setupGlass…`, `glassDrawable`). Exact insets and which screens use it: **unverified**.
- Chat header (`UI/Components/ChatAvatarContainer`): avatar 42 dia (radius 21; forum 16), title 18 (17.5 glass), subtitle 14 (13.5 glass).

## 6. Chat list cell — `UI/Cells/DialogCell.java` (default two-line; `SharedConfig.useThreeLinesLayout` = false)
| Item | Two-line (default) | Three-line | Symbol |
|---|---|---|---|
| Height (+1px divider) | 70 | 76 | `heightDefault`, `heightThreeLines` |
| Avatar size | 52 | 56 | `originalAvatarRect` |
| Avatar left / top | 11 / 9 | 11 / 11 | `avatarStart`, `avatarTop` |
| Name left | 76 | 78 | `messagePaddingStart` 72 + 4/6 |
| Name top / message top | 14 / 39 | 10 / 32 | `nameTop`, `messageTop` |
| Time top / check top | 16 / 17 | 13 / 13 | `timeTop`, `checkDrawTop` |
| Badge top | 38 | 42.33 | `countTop` |
- Text: name 17 medium, message 16, time 12, sender name 14 (`updateMessagePaint`/`buildLayout`; `Theme.dialogs_*Paint`). Name is one line, fading at the edge (24).
- Badge: height 20.67, pill, horizontal text padding 6.33, min text width 8, right margin 15.67; text 13 (`BADGE_*`, `dialogs_countTextPaint2`).
- Divider starts at x = 72 (`dialogs` `onDraw`, `useSeparator`). Pin icon 14 from right.
- Online dot: outer r7 in `windowBackgroundWhite`, inner r5; centre at avatar right−6, bottom−8.
- RTL mirrors all offsets.

## 7. Message bubble — `UI/ActionBar/MessageDrawable.java`, `UI/Cells/ChatMessageCell.java`
- Corner radius 17 (user setting, `SharedConfig.bubbleRadius`); grouped adjacent corners `min(6, radius)` (`nearRad`).
- Draw inset 2 top/bottom; tail side inset 8; tail drawn with 6 radius arc (`smallRad`), tip about 2.6 from the outer edge. Tail only on the last bubble of a group; media bubbles have none. Reproduce with an original path.
- Cell offsets: incoming bubble left = 3 (9 media), +48 when avatars shown; outgoing right-aligned (`backgroundDrawableLeft`).
- Group spacing: 1 top/bottom gap inside a group, 2 below the last (`offsetBottom`, `backgroundDrawableTop`).
- Text x: outgoing bubbleLeft+11; incoming +17 (+11 when no tail) (`layoutTextXY`). Text y = 10 + name/reply offset.
- Text-only height = textHeight + 19.5 + namesOffset. Bubble width = content + 31 (`backgroundWidth`).
- Max text width = chat width − 80 (−52 more for incoming with avatar) (`MessageObject.getMaxMessageTextWidth`). Photo width basis 0.7 × short side.
- Group sender avatar 42 at x=6 (`avatarImage.setImageCoords`). Reply thumbnail radius 4.
- Name/reply text size = (2×font+10)/3 = 14 at 16 (`Theme.createChatResources`, `smallerDp`).
- Time: 12 (`chat_timePaint`); baseline box bottom at cell bottom −6.5 (−7.5 when grouped); extra line of 14 if it does not fit after the last text line (spacing `timeWidth + 6`). Time x: outgoing = width − timeWidth − 38.5; incoming = bubbleWidth − 9 − timeWidth. Ticks: right edge 18.5 from the right, bottom 8 (9 grouped).
- Time over media: pill `chat_mediaTimeBackground`, white text.

## 8. Input panel — `UI/Components/ChatActivityEnterView`, `UI/Components/chat/ChatInputViewsContainer`
- Floating rounded "island": radius 22 (`INPUT_BUBBLE_RADIUS`), min height 44, 9 from bottom (`INPUT_BUBBLE_BOTTOM`), drawable padding 7; under-keyboard panel radius 29 (`INPUT_KEYBOARD_RADIUS`).
- Buttons 44×44 (`DEFAULT_HEIGHT`): emoji left (margin 2), attach right, send/mic/camera in a separate 44 slot right of the field.
- Text 18, max 6 lines, padding top 9 / bottom 10; field margins left 52, right 50, bottom 1.5 (`messageEditText`).
- Island blur, fill alpha and exact screen-edge gaps of the separate send button: **unverified**.

## 9. Bottom tabs — `UI/MainTabsActivity`, `UI/MainTabsLayout`, `UI/Components/glass/GlassTabView`
- Floating glass pill: height 56, outer margin 8 (`DialogsActivity.MAIN_TABS_HEIGHT`, `_MARGIN`; 72 total + system inset), radius 28, max width 328, min tabs width 320 (or available), inner padding 4.
- Default order: Chats, Contacts, Settings (or Calls, optional), Profile (avatar). A News tab exists in this version, ordered first when enabled (`TABS_ORDER`, `TABS_COUNT`=4); its enablement is **unverified**.
- Tab: icon box 44×44 at top −6 (animated Lottie glyph); avatar 24 (radius ~11.33); label 12 bold at top 28.33, shrinking to 10 if needed; horizontal padding 16/8/4 (`PASS_*`).
- Selected: `glass_tabSelected` icon, `glass_tabSelectedText` label, capsule fill = selected colour at 9% alpha. Unselected: `glass_tabUnselected`. Note these three keys have one value in all themes per file resolution; dark appearance **unverified** (may be overridden at runtime).
- Counter badge: text 10 bold, `telegram_color` (error: red). Long-press: tab menus (popup radius 28). Press/drag uses springs (stiffness 250, damping 0.25; `MainTabsLayout`).
- Bottom content fade 60 high behind the pill. Background: blur + tint solved toward `glass_targetMainTabs` (`BlurredBackgroundProviderImpl.mainTabs`).
- Chat folder tabs row 36 (`FILTER_TABS_HEIGHT`); search tabs 50.

## 10. FAB — `UI/Components/FragmentFloatingButton`
48×48 (big variant 56), margins right 20, bottom 14 (+ tab bar 64 when tabs shown, `DialogsActivity.additionFloatingButtonOffset`). Solid style: circle `featuredStickers_addButton`, icon `chats_actionIcon`. Glass style: radius 18, icon `actionBarDefaultIcon`. Story sub-button stacked above. Hides on scroll down.

## 11. Settings and rows — `UI/Cells/*`, `UI/SettingsActivity.java`
| Row | Size / layout | Class |
|---|---|---|
| Text / value | 50 high, text 16, side padding 20; value 16 blue | `TextSettingsCell`, `TextCell` |
| Icon + text | 50 high, text starts 71 | `TextCell.offsetFromImage` |
| Switch row | 50 (64 with subtitle), title 16, sub 13 | `TextCheckCell` |
| Two-line detail | 64; padding 21, title top 10, sub top 35 | `TextDetailSettingsCell` |
| Section header | min 40, text 14 bold blue, top margin 7 | `HeaderCell` |
| Section gap | 12 | `ShadowSectionCell` |
| Footer note | 14 grey | `TextInfoPrivacyCell` |
| Main settings row | icon tile 28 (radius 10, glyph 24), left margin 18, gap 18, title 16, sub 13 | `SettingsActivity.SettingCell` |
- Profile header: avatar 90, name 22, subtitle 13 (`SettingsActivity.createView`). Sections appear as rounded cards in the newest UI; card radius **unverified**.
- Switch (`UI/Components/Switch`): view 37×20; track 31×14 pill; thumb radius 10 outer (track colour) with radius 8 inner (`windowBackgroundWhite`); travel 17; 200 ms; use `switchTrack` / `switchTrackChecked`.

## 12. Motion
Curves (`UI/Components/CubicBezierInterpolator`, Flutter `Cubic`):
| Name | Points |
|---|---|
| DEFAULT | 0.25, 0.1, 0.25, 1 |
| EASE_OUT | 0, 0, 0.58, 1 |
| EASE_OUT_QUINT | 0.23, 1, 0.32, 1 |
| EASE_IN | 0.42, 0, 1, 1 |
| EASE_BOTH | 0.42, 0, 0.58, 1 |
| EASE_OUT_BACK | 0.34, 1.56, 0.64, 1 |
| Chat list items | 0.1992, 0.0106, 0.2792, 0.9103 |

| Motion | Duration / curve | Source |
|---|---|---|
| Page push/pop | 150 ms, decelerate (factor 1.5), slide 48 + fade | `ActionBarLayout.startLayoutAnimation` |
| Peek preview open | 190 ms, overshoot 1.02, scale 0.7→1 | same |
| Swipe-back release | scaled by distance: close ≥50, restore ≥120 ms | `ActionBarLayout` touch handling |
| Message insert/move | 250 ms, chat list curve | `recyclerview/ChatListItemAnimator` |
| Bottom sheet open / close | 400 ms EASE_OUT_QUINT / 250 ms DEFAULT | `BottomSheet.openDuration`, `dismiss` |
| Popup menu open | 150 + 16×items ms | `ActionBarPopupWindow` |
| Switch | 200 ms | `Switch.animateToCheckedState` |
| Badge / tab counter / FAB visibility | 380 ms EASE_OUT_QUINT | `GlassTabView`, `FragmentFloatingButton` |
| Folder tab pager | manual scroll EASE_OUT_QUINT; settle 220 ms | `Components/ViewPagerFixed` |

## 13. Not verified
Rendered appearance on device; blur/liquid-glass parameters; icons and Lottie animations (need original artwork); default wallpaper; accent recolouring in night themes; iOS client differences (this is Android only).
