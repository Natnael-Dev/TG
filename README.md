# TG

A native conversation simulator (Flutter, Android and iOS targets) with a Telegram-style mobile UI. You write both sides of every chat and control everything that appears.

## Using the simulator

| To | Do this |
|---|---|
| Switch who is writing | Tap the **Sending as** pill above the message box (in groups it lists the members) |
| Change any message: text, sender, time, ticks, reactions | Long-press it, then **Customize** |
| Set the time of new messages, add notices, show "typing" or "recording", auto-reply, replay the chat, hide the controls for screenshots | Chat menu, then **Simulator** |
| Change names, pictures, bios, online or last seen | Open the profile and edit |
| Create people, groups and channels | New Message, or the drawer |
| Change dates | Tap a date pill (that day, or the whole chat) or a message's time |
| Quickly change someone's name, photo or status | Tap their picture in the chat header, or hold it in the chat list |
| Add, edit or simulate calls | Menu (drawer or ⋮), then Calls |
| Clear the sample data, export or import a backup | Settings, then **Simulator** |

Backups contain conversations and profiles but **not** attached photos, videos, recordings or files.

Realistic screenshots can be mistaken for real conversations. Do not use them to impersonate or mislead anyone.

**It is a local simulation.** Nothing connects to Telegram or any server. Accounts, contacts, messages, replies, delivery ticks, calls and stories are made up and stay on the device. Sign-in accepts any phone number of the right length and any 5-digit code.

Not affiliated with Telegram. It uses original artwork and is for private use.

## Run

Requires Flutter 3.50.4.

```sh
flutter pub get
flutter run                 # on a connected Android device or emulator
flutter build apk --release # needs the Android SDK
```

Every push to `main` builds `TG.apk` in GitHub Actions and publishes it under **Releases**. It is signed with a debug key kept in the Actions cache, so it is for testing only. If that cache expires the key changes, and the app must be uninstalled (which erases its data) before a newer build installs.

The iOS project is generated but has not been built (needs macOS and Xcode).

## Test

```sh
flutter analyze
flutter test                    # behaviour tests and screen renders
flutter test --update-goldens   # regenerate screenshots/
```

Screen renders are compared pixel by pixel and were produced on Linux; other platforms may differ slightly. Emoji need `fonts-noto-color-emoji`.

## Documents

SPEC.md · ARCHITECTURE.md · DESIGN_SYSTEM.md · FEATURE_MATRIX.md · ROADMAP.md · QA_REPORT.md · DECISIONS.md
