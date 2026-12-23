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
