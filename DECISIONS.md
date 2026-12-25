# Decisions

| # | Decision | Reason |
|---|---|---|
| 1 | Flutter | Compiles to native ARM code for Android and iOS, gives pixel-level control, and renders screens headlessly for visual checks. Kotlin/Compose was rejected: Android only, and the build environment cannot reach Google's Android SDK host. |
| 2 | Android client source (DrKLO/Telegram) as the design reference | It is official and gives exact dimensions and colours. It is GPL, so only facts are recorded; no code or assets are copied. |
| 3 | No Telegram logo or artwork | All artwork is original. The app is named TG and is not for distribution as Telegram. |
| 4 | Local simulation only | Real connectivity needs a Telegram API id/hash and TDLib; not provided. |
| 5 | `ChangeNotifier`, no state-management package | The state is small and local. |
| 6 | Keep `package:flutter/material.dart` | Flutter 3.50 deprecates it in favour of `material_ui`; migrating is deferred and the lint is ignored. Flutter is pinned to 3.50.4 in CI. |
| 7 | Tabs are Chats, Contacts, Calls, Settings | The owner's HTML reference uses them. Current Telegram Android shows Profile instead of Calls by default; the floating-pill style follows Telegram. |
| 8 | Stories row, drawer, folder pills, chat background choices | Taken from the owner's HTML reference. |
| 9 | Motion references: recordings in `21ar/open-ui` | Real Telegram interaction recordings. Viewed for reference only; no media is copied into this repo. |
| 10 | The supplied APK is treated as reference only | It is a WebView wrapper around the supplied HTML (identical `assets/index.html`), which the brief rules out as a deliverable. |
| 11 | Two-sided simulator on the existing screens | The owner asked for Telefun-style control with the UI kept. Controls are added as a sender pill, menu entries and editors. |
| 12 | Media plugins: image_picker, file_picker, path_provider, record, audioplayers, video_player | Real attachments and voice notes need device access. |
| 13 | Automatic replies are off unless enabled per chat | The user writes both sides. |
| 14 | Tabs are Chats, Contacts, Settings, Profile (replaces 7) | The owner's screenshots of real Telegram show this bar. Calls moved to the menus and Settings. |
| 15 | Header, composer and tab bar follow the owner's Telegram screenshots; colours stay as they were | Keeps the app's identity. |
| 16 | The chat list is titled "Telegram"; the installed app, its icon and its sign-in stay "TG" (amends 3) | The owner asked for the real title on that screen. The public download must not pass for the official app. |
| 17 | The writer switcher is hidden by default (amends 11) | The owner wants chats to look like the real ones. Hold Send, or use the chat menu, to switch. |
| 18 | No typing bubble in the history; activity shows in the header with moving dots | Telegram does it this way. |
